import 'dart:collection';
import 'dart:convert';

import 'package:halkyone_llm/src/client.dart';
import 'package:halkyone_llm/src/conversation.dart';
import 'package:halkyone_llm/src/effort.dart';
import 'package:halkyone_llm/src/endpoint.dart';
import 'package:halkyone_llm/src/failure.dart';
import 'package:halkyone_llm/src/sse.dart';

/// Anthropic's Messages API, streamed
/// (https://platform.claude.com/docs/en/build-with-claude/streaming).
///
/// The request leaves `thinking` unset: Claude v5's models then think as
/// they see fit and stream each thinking block empty but for its signature
/// (`display` defaults to `omitted` there), and older ones don't think. The
/// blocks come back as [LlmProviderBlock]s, which must be sent back
/// unchanged with the tools' results. How much they think is the request's
/// effort (`output_config.effort`,
/// https://platform.claude.com/docs/en/build-with-claude/effort), every
/// level taken.
final class AnthropicAdapter(
  /// Where it sends.
  final LlmEndpoint endpoint,
) implements ProtocolAdapter {
  /// The API's version this adapter speaks, the only one there is
  /// (https://platform.claude.com/docs/en/api/versioning).
  static const apiVersion = '2023-06-01';

  /// Whether this runs in a browser, where Anthropic answers a request
  /// straight from the page only with the header saying it is meant
  /// (a person's own key, which is theirs to expose).
  static const _inBrowser = bool.fromEnvironment('dart.library.js_interop');

  /// The levels of effort it takes: every one, Anthropic's being the names.
  static final efforts = Set<LlmEffort>.unmodifiable(LlmEffort.values);

  @override
  Uri get url =>
      endpoint.baseUrl.replace(path: '${endpoint.baseUrl.path}/v1/messages');

  @override
  Map<String, String> get headers => {
    if (endpoint.apiKey.isNotEmpty) 'x-api-key': endpoint.apiKey,
    'anthropic-version': apiVersion,
    if (_inBrowser) 'anthropic-dangerous-direct-browser-access': 'true',
  };

  @override
  Map<String, Object?> body(LlmRequest request) => {
    'model': endpoint.model,
    'max_tokens': request.maxOutputTokens,
    'stream': true,
    if (request.system.isNotEmpty) 'system': request.system,
    'messages': [
      for (final message in request.messages)
        if (_content(message) case final content when content.isNotEmpty)
          {'role': message.role.name, 'content': content},
    ],
    if (request.tools.isNotEmpty)
      'tools': [
        for (final tool in request.tools)
          {
            'name': tool.name,
            'description': tool.description,
            'input_schema': tool.inputSchema,
          },
      ],
    if (request.personId case final personId?)
      'metadata': {'user_id': personId},
    if (request.effort case final effort?)
      'output_config': {'effort': effort.key},
  };

  /// A message's blocks: tools' results first, as Anthropic requires them
  /// before any text of the same turn; empty text left out, as it refuses
  /// empty text blocks; other protocols' blocks dropped.
  static List<Map<String, Object?>> _content(LlmMessage message) => [
    for (final part in message.parts.whereType<LlmToolResult>())
      {
        'type': 'tool_result',
        'tool_use_id': part.callId,
        'content': part.content,
        if (part.isError) 'is_error': true,
      },
    for (final part in message.parts)
      ...switch (part) {
        LlmText(:final text) when text.isNotEmpty => [
          {'type': 'text', 'text': text},
        ],
        LlmImage(:final mediaType, :final bytes) => [
          {
            'type': 'image',
            'source': {
              'type': 'base64',
              'media_type': mediaType,
              'data': base64Encode(bytes),
            },
          },
        ],
        LlmToolCall(:final id, :final name, :final input) => [
          {'type': 'tool_use', 'id': id, 'name': name, 'input': input},
        ],
        LlmProviderBlock(protocol: LlmProtocol.anthropic, :final block) => [
          block,
        ],
        _ => const <Map<String, Object?>>[],
      },
  ];

  @override
  ReplyReader reader() => _AnthropicReader();

  @override
  LlmFailure failureOf(
    int status,
    Map<String, String> headers,
    List<int> body,
  ) {
    final text = utf8.decode(body, allowMalformed: true);
    final error = _errorOf(text);
    final failure = failureOfStatus(
      status,
      headers,
      error?['message'] as String? ?? text,
    );
    final kind = _kindOf(error?['type']);
    return kind == null
        ? failure
        : LlmFailure(
            kind: kind,
            detail: failure.detail,
            status: status,
            retryAfter: failure.retryAfter,
          );
  }

  static Map<String, Object?>? _errorOf(String text) {
    try {
      return jsonObject(text)['error'] as Map<String, Object?>?;
    } on Object {
      return null;
    }
  }
}

/// The kind of failure Anthropic's error type stands for
/// (https://platform.claude.com/docs/en/api/errors); null for a type it
/// may add later, which its HTTP status then decides.
LlmFailureKind? _kindOf(Object? type) => switch (type) {
  'authentication_error' ||
  'permission_error' ||
  'billing_error' => LlmFailureKind.key,
  'rate_limit_error' => LlmFailureKind.rateLimited,
  'overloaded_error' => LlmFailureKind.unavailable,
  'api_error' || 'timeout_error' => LlmFailureKind.provider,
  'invalid_request_error' ||
  'not_found_error' ||
  'request_too_large' => LlmFailureKind.request,
  _ => null,
};

final class _AnthropicReader() implements ReplyReader {
  /// The blocks begun, by their index, which is their place in the answer.
  final _open = <int, _Block>{};

  /// The blocks ended, by their index.
  final _parts = SplayTreeMap<int, LlmPart>();

  var _inputTokens = 0;
  var _outputTokens = 0;
  String? _stopReason;

  @override
  bool finished = false;

  @override
  LlmUsage get usage =>
      LlmUsage(inputTokens: _inputTokens, outputTokens: _outputTokens);

  @override
  Iterable<LlmEvent> read(SseEvent event) sync* {
    final data = jsonObject(event.data);
    switch (data) {
      case {
        'type': 'message_start',
        'message': final Map<String, Object?> message,
      }:
        _count(message['usage']);
      case {
        'type': 'content_block_start',
        'index': final int index,
        'content_block': final Map<String, Object?> block,
      }:
        _open[index] = _Block(Map.of(block));
        if (block case {'type': 'text', 'text': final String text}
            when text.isNotEmpty) {
          yield LlmTextDelta(text);
        }
      case {
        'type': 'content_block_delta',
        'index': final int index,
        'delta': final Map<String, Object?> delta,
      }:
        final block = _open[index];
        if (block == null) {
          throw const FormatException('A delta of no block');
        }
        switch (delta) {
          case {'type': 'text_delta', 'text': final String text}:
            block.text.write(text);
            yield LlmTextDelta(text);
          case {'type': 'input_json_delta', 'partial_json': final String json}:
            block.json.write(json);
          case {'type': 'thinking_delta', 'thinking': final String thinking}:
            block.text.write(thinking);
          case {'type': 'signature_delta', 'signature': final String signature}:
            block.signature = signature;
        }
      case {'type': 'content_block_stop', 'index': final int index}:
        final block = _open.remove(index);
        if (block == null) {
          throw const FormatException('The end of no block');
        }
        if (block.part() case final part?) {
          _parts[index] = part;
        }
      case {'type': 'message_delta'}:
        if (data['delta'] case {'stop_reason': final String reason}) {
          _stopReason = reason;
        }
        _count(data['usage']);
      case {'type': 'message_stop'}:
        finished = true;
      case {'type': 'error'}:
        final error = data['error'];
        throw LlmFailure(
          kind:
              _kindOf(error is Map ? error['type'] : null) ??
              LlmFailureKind.provider,
          detail: redacted(switch (error) {
            {'message': final String message} => message,
            _ => 'An error',
          }),
          usage: usage,
        );
      case {
        'type':
            'message_start' ||
            'content_block_start' ||
            'content_block_delta' ||
            'content_block_stop',
      }:
        throw FormatException('A ${event.type} of another shape');
    }
  }

  /// Counts a `usage` object: the input with what was written to and read
  /// from the cache; the output's tokens as they stand, which
  /// `message_delta` gives as a running total.
  void _count(Object? usage) {
    if (usage case {'input_tokens': final int input}) {
      _inputTokens =
          input +
          _tokens(usage['cache_creation_input_tokens']) +
          _tokens(usage['cache_read_input_tokens']);
    }
    if (usage case {'output_tokens': final int output}) {
      _outputTokens = output;
    }
  }

  static int _tokens(Object? count) => count is int ? count : 0;

  @override
  LlmFinished end() {
    if (!finished) {
      throw LlmFailure(
        kind: LlmFailureKind.malformed,
        detail: 'The reply ended before the answer did',
        usage: usage,
      );
    }
    return LlmFinished(
      message: LlmMessage.assistant(
        _parts.isEmpty ? const [LlmText('')] : _parts.values.toList(),
      ),
      stop: switch (_stopReason) {
        'end_turn' || 'stop_sequence' => LlmStop.end,
        'max_tokens' || 'model_context_window_exceeded' => LlmStop.maxTokens,
        'tool_use' => LlmStop.toolCalls,
        'refusal' => LlmStop.refused,
        _ => LlmStop.other,
      },
      usage: usage,
    );
  }
}

/// A block being streamed.
final class _Block(
  /// The block as `content_block_start` gave it.
  final Map<String, Object?> start,
) {
  /// A text block's text, or a thinking block's thinking.
  final text = StringBuffer();

  /// A tool call's input, in pieces of JSON.
  final json = StringBuffer();

  /// A thinking block's signature.
  String? signature;

  /// The part the block is, once it ended; null for a kind this adapter
  /// neither shows nor sends back.
  LlmPart? part() => switch (start) {
    {'type': 'text'} => LlmText('${start['text'] ?? ''}$text'),
    {'type': 'tool_use', 'id': final String id, 'name': final String name} =>
      LlmToolCall(
        id: id,
        name: name,
        input: json.isEmpty
            ? switch (start['input']) {
                final Map<String, Object?> input => Map.of(input),
                _ => const {},
              }
            : jsonObject(json.toString()),
      ),
    {'type': 'tool_use'} => throw const FormatException(
      'A tool call without its name',
    ),
    {'type': 'thinking'} => LlmProviderBlock(
      protocol: LlmProtocol.anthropic,
      block: {
        'type': 'thinking',
        'thinking': '${start['thinking'] ?? ''}$text',
        'signature': signature ?? start['signature'] ?? '',
      },
    ),
    {'type': 'redacted_thinking'} => LlmProviderBlock(
      protocol: LlmProtocol.anthropic,
      block: start,
    ),
    _ => null,
  };
}
