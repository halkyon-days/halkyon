import 'dart:convert';

import 'package:halkyone_llm/src/client.dart';
import 'package:halkyone_llm/src/conversation.dart';
import 'package:halkyone_llm/src/effort.dart';
import 'package:halkyone_llm/src/endpoint.dart';
import 'package:halkyone_llm/src/failure.dart';
import 'package:halkyone_llm/src/sse.dart';

/// OpenAI's chat completions, streamed, as OpenAI and the services
/// compatible with it speak them
/// (https://developers.openai.com/api/reference/resources/chat/subresources/completions/streaming-events).
///
/// They differ in what a request may hold, and OpenAI, Mistral and Gemini
/// refuse a field they don't know, so each known host gets only the fields
/// it takes ([_Dialect]), and every other host a body that the local servers
/// (Ollama, vLLM, llama.cpp) all take (ADR 0021, D45). Replies are read
/// leniently, as each of them streams usage, tool calls and errors in its
/// own way.
final class OpenAiAdapter(
  /// Where it sends.
  final LlmEndpoint endpoint,
) implements ProtocolAdapter {
  late final _dialect = _Dialect.of(endpoint.host);

  /// The levels of effort a request to [host] may carry (ADR 0021, D63).
  static Set<LlmEffort> effortsAt(String host) => _Dialect.of(host).efforts;

  @override
  Uri get url => endpoint.baseUrl.replace(
    path: '${endpoint.baseUrl.path}/chat/completions',
  );

  @override
  Map<String, String> get headers => {
    if (endpoint.apiKey.isNotEmpty)
      'authorization': 'Bearer ${endpoint.apiKey}',
  };

  @override
  Map<String, Object?> body(LlmRequest request) => {
    'model': endpoint.model,
    'messages': [
      if (request.system.isNotEmpty)
        {'role': 'system', 'content': request.system},
      for (final message in request.messages) ..._messages(message),
    ],
    if (request.tools.isNotEmpty)
      'tools': [
        for (final tool in request.tools)
          {
            'type': 'function',
            'function': {
              'name': tool.name,
              'description': tool.description,
              'parameters': tool.inputSchema,
            },
          },
      ],
    _dialect.ceiling: request.maxOutputTokens,
    'stream': true,
    if (_dialect.asksForUsage) 'stream_options': {'include_usage': true},
    if (_dialect.storesUnlessTold) 'store': false,
    if ((_dialect.personField, request.personId) case (final field?, final id?))
      field: id,
    if (request.effort case final effort?)
      if (_dialect.effortNested)
        'reasoning': {'effort': effort.key}
      else
        'reasoning_effort': effort.key,
  };

  /// A turn as chat completions hold it: the tools' results as messages of
  /// their own, right after the model's turn that called them, then the
  /// person's text and images; the model's text and calls in one message.
  List<Map<String, Object?>> _messages(LlmMessage message) {
    switch (message.role) {
      case LlmRole.user:
        final results = message.parts.whereType<LlmToolResult>();
        final rest = message.parts
            .where((part) => part is LlmText || part is LlmImage)
            .toList();
        return [
          for (final result in results)
            {
              'role': 'tool',
              'tool_call_id': result.callId,
              'content': result.isError
                  ? 'Error: ${result.content}'
                  : result.content,
            },
          if (rest.isNotEmpty)
            {
              'role': 'user',
              'content': rest.every((part) => part is LlmText)
                  ? rest.cast<LlmText>().map((part) => part.text).join()
                  : [
                      for (final part in rest)
                        switch (part) {
                          LlmText(:final text) => {
                            'type': 'text',
                            'text': text,
                          },
                          LlmImage(:final mediaType, :final bytes) => {
                            'type': 'image_url',
                            'image_url': {
                              'url':
                                  'data:$mediaType;base64,${base64Encode(bytes)}',
                            },
                          },
                          _ => throw StateError('Filtered above'),
                        },
                    ],
            },
        ];
      case LlmRole.assistant:
        final text = message.text;
        final calls = message.toolCalls;
        if (text.isEmpty && calls.isEmpty) {
          return const [];
        }
        return [
          {
            'role': 'assistant',
            // Left out rather than null where the model only called tools:
            // Gemini refuses a null where it reads a string.
            if (text.isNotEmpty) 'content': text,
            if (calls.isNotEmpty)
              'tool_calls': [
                for (final call in calls)
                  {
                    'id': call.id,
                    'type': 'function',
                    'function': {
                      'name': call.name,
                      'arguments': jsonEncode(call.input),
                    },
                    if (_dialect == _Dialect.gemini) ...call.extra,
                  },
              ],
          },
        ];
    }
  }

  @override
  ReplyReader reader() => _ChatReader();

  @override
  LlmFailure failureOf(
    int status,
    Map<String, String> headers,
    List<int> body,
  ) => openAiFailureOf(status, headers, body);
}

/// The failure a reply other than `200 OK` stands for, in OpenAI's shape and
/// the compatible services' ([openAiErrorOf]): by its status, but a quota
/// used up (`insufficient_quota`, a 429 at OpenAI), which is the key's.
LlmFailure openAiFailureOf(
  int status,
  Map<String, String> headers,
  List<int> body,
) {
  final text = utf8.decode(body, allowMalformed: true);
  final error = openAiErrorOf(_json(text));
  final failure = failureOfStatus(status, headers, error?.message ?? text);
  return error?.code == 'insufficient_quota'
      ? LlmFailure(
          kind: LlmFailureKind.key,
          detail: failure.detail,
          status: status,
          retryAfter: failure.retryAfter,
        )
      : failure;
}

Object? _json(String text) {
  try {
    return jsonDecode(text);
  } on FormatException {
    return null;
  }
}

/// What each host takes, of the fields that differ.
enum _Dialect(
  /// The field of the ceiling on output tokens: OpenAI's reasoning models
  /// refuse `max_tokens`, Mistral refuses `max_completion_tokens`, and
  /// Ollama ignores it.
  final String ceiling,

  /// Whether usage is streamed only when asked (`stream_options`), which
  /// Mistral refuses as it always streams it.
  final bool asksForUsage,

  /// Whether conversations are kept unless the request says `store: false`,
  /// which Mistral and Gemini refuse.
  final bool storesUnlessTold,

  /// The field of the person's opaque ID (ADR 0021, D30), where the host
  /// takes one: OpenAI's `safety_identifier` (`user` is deprecated there),
  /// OpenRouter's `user`.
  final String? personField,

  /// The levels of effort it takes (D63): Gemini's `reasoning_effort` low
  /// to high (its `minimal` and `none` lie below Anthropic's levels),
  /// Mistral's none (its schema has no such field, and refuses one).
  final Set<LlmEffort> efforts,

  /// Whether the effort goes as `reasoning: {effort}`, OpenRouter's field,
  /// rather than as `reasoning_effort`, OpenAI's, which Gemini, Ollama and
  /// vLLM take too.
  final bool effortNested,
) {
  openai(
    'max_completion_tokens',
    true,
    true,
    'safety_identifier',
    _everyEffort,
    false,
  ),
  mistral('max_tokens', false, false, null, {}, false),
  gemini('max_completion_tokens', true, false, null, {
    LlmEffort.low,
    LlmEffort.medium,
    LlmEffort.high,
  }, false),
  openrouter('max_completion_tokens', false, false, 'user', _everyEffort, true),

  /// Any other host: what Ollama, vLLM and llama.cpp all take, each ignoring
  /// what it doesn't know.
  generic('max_tokens', true, false, null, _everyEffort, false);

  static const _everyEffort = {
    LlmEffort.low,
    LlmEffort.medium,
    LlmEffort.high,
    LlmEffort.xhigh,
    LlmEffort.max,
  };

  static _Dialect of(String host) => switch (host.toLowerCase()) {
    'api.openai.com' => openai,
    'api.mistral.ai' => mistral,
    'generativelanguage.googleapis.com' => gemini,
    'openrouter.ai' => openrouter,
    _ => generic,
  };
}

/// An error a reply holds, in the shapes the services send it: `{"error":
/// {...}}` or `{"error": "..."}`, Gemini's list of those, Mistral's flat
/// `{"object": "error", ...}`; null for none.
({String message, String? code})? openAiErrorOf(Object? json) {
  switch (json) {
    case [final first, ...]:
      return openAiErrorOf(first);
    case {'error': final String message}:
      return (message: message, code: null);
    case {'error': final Map<String, Object?> error}:
      return (
        message: _messageOf(error['message']),
        code: _codeOf(error['code']),
      );
    case {'object': 'error'} && final Map<String, Object?> error:
      return (
        message: _messageOf(error['message']),
        code: _codeOf(error['code']),
      );
  }
  return null;
}

/// An error's words: its text, or for Mistral's list of what failed each
/// field's place and reason, never the value it quotes, which may be the
/// person's words.
String _messageOf(Object? message) => switch (message) {
  final String text => text,
  {'detail': final List<Object?> details} => [
    for (final detail in details)
      if (detail case {'msg': final String msg, 'loc': final List<Object?> loc})
        '${loc.join('.')}: $msg',
  ].join('; '),
  _ => 'An error',
};

String? _codeOf(Object? code) => code?.toString();

final class _ChatReader() implements ReplyReader {
  final _text = StringBuffer();
  final _calls = <_Call>[];
  String? _finishReason;
  var _inputTokens = 0;
  var _outputTokens = 0;

  @override
  bool finished = false;

  @override
  LlmUsage get usage =>
      LlmUsage(inputTokens: _inputTokens, outputTokens: _outputTokens);

  @override
  Iterable<LlmEvent> read(SseEvent event) sync* {
    if (event.data.trim() == '[DONE]') {
      finished = true;
      return;
    }
    final Object? chunk = jsonDecode(event.data);
    if (openAiErrorOf(chunk) case final error?) {
      throw LlmFailure(
        kind: LlmFailureKind.provider,
        detail: redacted(error.message),
        usage: usage,
      );
    }
    if (chunk is! Map<String, Object?>) {
      throw const FormatException('A chunk that is no object');
    }
    // Usage comes once at the end (OpenAI, Ollama, llama.cpp, vLLM,
    // OpenRouter), with the last choice (Mistral), or as a running total on
    // every chunk (Gemini): the last one stands, never a sum.
    if (chunk['usage'] case final Map<String, Object?> usage) {
      _count(usage);
    }
    if (chunk['choices'] case [final Map<String, Object?> choice, ...]) {
      if (choice['delta'] case final Map<String, Object?> delta) {
        if (_textOf(delta['content']) case final text? when text.isNotEmpty) {
          _text.write(text);
          yield LlmTextDelta(text);
        }
        if (delta['refusal'] case final String refusal
            when refusal.isNotEmpty) {
          _text.write(refusal);
          yield LlmTextDelta(refusal);
        }
        if (delta['tool_calls'] case final List<Object?> calls) {
          calls.indexed.forEach(_merge);
        }
      }
      if (choice['finish_reason'] case final String reason) {
        if (reason == 'error') {
          throw LlmFailure(
            kind: LlmFailureKind.provider,
            detail: 'The provider ended the answer with an error',
            usage: usage,
          );
        }
        _finishReason = reason;
      }
    }
  }

  /// The text of a delta's content: a string, or Mistral's parts, of which
  /// only the text counts (not its thinking).
  static String? _textOf(Object? content) => switch (content) {
    final String text => text,
    final List<Object?> parts => [
      for (final part in parts)
        if (part case {'type': 'text', 'text': final String text}) text,
    ].join(),
    _ => null,
  };

  /// Puts a piece of a tool call where it belongs: by its index; failing
  /// that, its ID; failing that, its place in the list. A new ID at an index
  /// already held is a new call. Whole calls (Mistral, Gemini, Ollama) are
  /// pieces of one.
  void _merge((int, Object?) indexed) {
    final (position, piece) = indexed;
    if (piece is! Map<String, Object?>) {
      throw const FormatException('A tool call that is no object');
    }
    final id = switch (piece['id']) {
      final String id when id.isNotEmpty && id != 'null' => id,
      _ => null,
    };
    final index = switch (piece['index']) {
      final int index when index >= 0 => index,
      _ => null,
    };
    var call = index == null
        ? _calls.where((call) => id != null && call.id == id).firstOrNull ??
              (id == null && _calls.isNotEmpty ? _calls.last : null)
        : _calls.where((call) => call.index == index).lastOrNull;
    if (call == null || (id != null && call.id != null && call.id != id)) {
      call = _Call(index ?? position);
      _calls.add(call);
    }
    call.id ??= id;
    if (piece['function'] case final Map<String, Object?> function) {
      if (function['name'] case final String name when name.isNotEmpty) {
        call.name ??= name;
      }
      switch (function['arguments']) {
        case final String arguments:
          call.arguments.write(arguments);
        case final Map<String, Object?> arguments:
          call.arguments
            ..clear()
            ..write(jsonEncode(arguments));
      }
    }
    for (final MapEntry(:key, :value) in piece.entries) {
      if (!_knownCallFields.contains(key)) {
        call.extra[key] = value;
      }
    }
  }

  static const _knownCallFields = {'id', 'index', 'type', 'function'};

  void _count(Map<String, Object?> usage) {
    final input = usage['prompt_tokens'];
    final output = usage['completion_tokens'];
    final total = usage['total_tokens'];
    if (input is int) {
      _inputTokens = input;
    }
    if (output is int) {
      // Gemini leaves its thinking out of completion_tokens, but not out of
      // the total, and bills it as output.
      _outputTokens = total is int && input is int && total - input > output
          ? total - input
          : output;
    }
  }

  @override
  LlmFinished end() {
    if (!finished && _finishReason == null) {
      throw LlmFailure(
        kind: LlmFailureKind.malformed,
        detail: 'The reply ended before the answer did',
        usage: usage,
      );
    }
    final calls = [
      for (final (number, call) in _calls.indexed)
        LlmToolCall(
          id: call.id ?? 'call_$number',
          name:
              call.name ??
              (throw const FormatException('A tool call without its name')),
          input: call.arguments.isEmpty
              ? const {}
              : jsonObject(call.arguments.toString()),
          extra: Map.unmodifiable(call.extra),
        ),
    ];
    return LlmFinished(
      message: LlmMessage.assistant([
        if (_text.isNotEmpty || calls.isEmpty) LlmText(_text.toString()),
        ...calls,
      ]),
      // Gemini ends with `stop` after calling tools.
      stop: calls.isNotEmpty && _finishReason == 'stop'
          ? LlmStop.toolCalls
          : switch (_finishReason) {
              'stop' => LlmStop.end,
              'length' => LlmStop.maxTokens,
              'tool_calls' || 'function_call' => LlmStop.toolCalls,
              'content_filter' => LlmStop.refused,
              _ => LlmStop.other,
            },
      usage: usage,
    );
  }
}

/// A tool call being streamed.
final class _Call(
  /// Its index in the stream.
  final int index,
) {
  String? id;
  String? name;
  final arguments = StringBuffer();

  /// Fields the provider gave with the call, besides OpenAI's: Gemini's
  /// `extra_content` with its thought signature.
  final extra = <String, Object?>{};
}
