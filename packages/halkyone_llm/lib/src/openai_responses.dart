import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'package:halkyone_llm/src/client.dart';
import 'package:halkyone_llm/src/conversation.dart';
import 'package:halkyone_llm/src/effort.dart';
import 'package:halkyone_llm/src/endpoint.dart';
import 'package:halkyone_llm/src/failure.dart';
import 'package:halkyone_llm/src/openai.dart';
import 'package:halkyone_llm/src/sse.dart';

/// OpenAI's Responses API, streamed
/// (https://developers.openai.com/api/reference/resources/responses/streaming-events),
/// on which alone OpenAI's newest models call tools, as Ollama, vLLM and
/// OpenRouter speak it too (ADR 0021, D46).
///
/// Nothing is kept at the provider (`store: false`): every request carries
/// the whole conversation, the model's reasoning with it as the encrypted
/// items it streamed, which come back as [LlmProviderBlock]s and go back in
/// their place. Each item is read once it is done, as the encrypted
/// reasoning may be incomplete before. How much the model reasons is the
/// request's effort (`reasoning.effort`), every level taken: which a model
/// has is the model's (OpenAI's newest have `xhigh` and `max`), and a level
/// it lacks is refused by its provider.
final class OpenAiResponsesAdapter(
  /// Where it sends.
  final LlmEndpoint endpoint,
) implements ProtocolAdapter {
  /// The least ceiling on output tokens the API takes.
  static const _leastOutput = 16;

  /// The levels of effort it takes: every one.
  static final efforts = Set<LlmEffort>.unmodifiable(LlmEffort.values);

  @override
  Uri get url =>
      endpoint.baseUrl.replace(path: '${endpoint.baseUrl.path}/responses');

  @override
  Map<String, String> get headers => {
    if (endpoint.apiKey.isNotEmpty)
      'authorization': 'Bearer ${endpoint.apiKey}',
  };

  @override
  Map<String, Object?> body(LlmRequest request) => {
    'model': endpoint.model,
    if (request.system.isNotEmpty) 'instructions': request.system,
    'input': [for (final message in request.messages) ..._items(message)],
    if (request.tools.isNotEmpty)
      'tools': [
        for (final tool in request.tools)
          {
            'type': 'function',
            'name': tool.name,
            'description': tool.description,
            'parameters': tool.inputSchema,
            // Left out, the API would make the schema strict where it can,
            // which then refuses calls the schema allows.
            'strict': false,
          },
      ],
    'max_output_tokens': max(request.maxOutputTokens, _leastOutput),
    if (request.effort case final effort?) 'reasoning': {'effort': effort.key},
    'stream': true,
    'store': false,
    // What a stateless request has by default now; asked for still, as
    // servers that followed the API earlier may not.
    'include': ['reasoning.encrypted_content'],
    // OpenAI's field (D30); the other servers know none.
    if ((endpoint.host, request.personId) case ('api.openai.com', final id?))
      'safety_identifier': id,
  };

  /// A turn as the Responses API's input items: the tools' results first,
  /// right after the model's calls, then the person's text and images; the
  /// model's reasoning, text and calls in the order written.
  List<Map<String, Object?>> _items(LlmMessage message) {
    switch (message.role) {
      case LlmRole.user:
        final rest = message.parts
            .where((part) => part is LlmText || part is LlmImage)
            .toList();
        return [
          for (final result in message.parts.whereType<LlmToolResult>())
            {
              'type': 'function_call_output',
              'call_id': result.callId,
              'output': result.isError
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
                            'type': 'input_text',
                            'text': text,
                          },
                          LlmImage(:final mediaType, :final bytes) => {
                            'type': 'input_image',
                            'image_url':
                                'data:$mediaType;base64,${base64Encode(bytes)}',
                            'detail': 'auto',
                          },
                          _ => throw StateError('Filtered above'),
                        },
                    ],
            },
        ];
      case LlmRole.assistant:
        return [
          for (final part in message.parts)
            ...switch (part) {
              LlmText(:final text, :final extra) when text.isNotEmpty => [
                {
                  'role': 'assistant',
                  'content': text,
                  if (extra['phase'] case final String phase) 'phase': phase,
                },
              ],
              // Without the item's own ID, which a stateless request needs
              // not, and which would tie the call to reasoning another
              // provider's turn never had.
              LlmToolCall(:final id, :final name, :final input) => [
                {
                  'type': 'function_call',
                  'call_id': id,
                  'name': name,
                  'arguments': jsonEncode(input),
                },
              ],
              LlmProviderBlock(
                protocol: LlmProtocol.openaiResponses,
                :final block,
              ) =>
                [block],
              _ => const <Map<String, Object?>>[],
            },
        ];
    }
  }

  @override
  ReplyReader reader() => _ResponsesReader();

  @override
  LlmFailure failureOf(
    int status,
    Map<String, String> headers,
    List<int> body,
  ) => openAiFailureOf(status, headers, body);
}

final class _ResponsesReader() implements ReplyReader {
  /// The items done, by their place in the answer.
  final _items = SplayTreeMap<int, Map<String, Object?>>();
  String? _status;
  String? _incompleteReason;
  var _inputTokens = 0;
  var _outputTokens = 0;

  @override
  bool finished = false;

  @override
  LlmUsage get usage =>
      LlmUsage(inputTokens: _inputTokens, outputTokens: _outputTokens);

  @override
  Iterable<LlmEvent> read(SseEvent event) sync* {
    // The API ends with its last event; its SDKs stop at a [DONE] too.
    if (event.data.trim() == '[DONE]') {
      finished = true;
      return;
    }
    // By the data's type, as OpenAI's SDKs read it, not the event's name.
    final data = jsonObject(event.data);
    switch (data) {
      case {
        'type': 'response.output_text.delta' || 'response.refusal.delta',
        'delta': final String delta,
      }:
        if (delta.isNotEmpty) {
          yield LlmTextDelta(delta);
        }
      case {
        'type': 'response.output_item.done',
        'output_index': final int index,
        'item': final Map<String, Object?> item,
      }:
        _items[index] = item;
      case {
        'type': 'response.completed' || 'response.incomplete',
        'response': final Map<String, Object?> response,
      }:
        _finish(response);
      case {
        'type': 'response.failed',
        'response': final Map<String, Object?> response,
      }:
        _count(response['usage']);
        throw _failure(response['error']);
      case {'type': 'error'}:
        // As documented, the error's fields are the event's own; as OpenAI
        // has been seen to send it, they are under `error`.
        throw _failure(switch (data['error']) {
          final Map<String, Object?> error => error,
          _ => data,
        });
    }
  }

  void _finish(Map<String, Object?> response) {
    if (response['status'] case final String status) {
      _status = status;
    }
    if (response['incomplete_details'] case {
      'reason': final String reason,
    }) {
      _incompleteReason = reason;
    }
    _count(response['usage']);
    // A server that streams no items still gives them with the response.
    if (_items.isEmpty) {
      if (response['output'] case final List<Object?> output) {
        for (final (index, item) in output.indexed) {
          if (item case final Map<String, Object?> item) {
            _items[index] = item;
          }
        }
      }
    }
    finished = true;
  }

  /// Usage as the response gives it: input with what was read from the
  /// cache, output with the reasoning.
  void _count(Object? usage) {
    if (usage case {
      'input_tokens': final int input,
      'output_tokens': final int output,
    }) {
      _inputTokens = input;
      _outputTokens = output;
    }
  }

  LlmFailure _failure(Object? error) {
    final (code, message) = switch (error) {
      {'message': final String message} => (
        (error['code'] ?? error['type'])?.toString(),
        message,
      ),
      _ => (null, 'The provider failed the answer'),
    };
    return LlmFailure(
      kind: switch (code) {
        'insufficient_quota' => LlmFailureKind.key,
        'rate_limit_exceeded' => LlmFailureKind.rateLimited,
        'server_is_overloaded' || 'slow_down' => LlmFailureKind.unavailable,
        'context_length_exceeded' || 'invalid_prompt' => LlmFailureKind.request,
        _ => LlmFailureKind.provider,
      },
      detail: redacted(message),
      usage: usage,
    );
  }

  @override
  LlmFinished end() {
    if (!finished) {
      throw LlmFailure(
        kind: LlmFailureKind.malformed,
        detail: 'The reply ended before the answer did',
        usage: usage,
      );
    }
    final parts = <LlmPart>[];
    var refused = false;
    for (final item in _items.values) {
      switch (item) {
        case {'type': 'message', 'content': final List<Object?> content}:
          final text = StringBuffer();
          for (final part in content) {
            switch (part) {
              case {'type': 'output_text', 'text': final String written}:
                text.write(written);
              case {'type': 'refusal', 'refusal': final String refusal}:
                text.write(refusal);
                refused = true;
            }
          }
          if (text.isNotEmpty) {
            parts.add(
              LlmText(
                text.toString(),
                extra: {
                  if (item['phase'] case final String phase) 'phase': phase,
                },
              ),
            );
          }
        case {
          'type': 'function_call',
          'call_id': final String id,
          'name': final String name,
        }:
          parts.add(
            LlmToolCall(
              id: id,
              name: name,
              input: switch (item['arguments']) {
                final String arguments when arguments.isNotEmpty => jsonObject(
                  arguments,
                ),
                _ => const {},
              },
            ),
          );
        case {'type': 'reasoning'}:
          parts.add(
            LlmProviderBlock(
              protocol: LlmProtocol.openaiResponses,
              block: item,
            ),
          );
      }
    }
    final calls = parts.whereType<LlmToolCall>().isNotEmpty;
    return LlmFinished(
      message: LlmMessage.assistant([
        ...parts,
        if (!calls && parts.whereType<LlmText>().isEmpty) const LlmText(''),
      ]),
      stop: switch ((_status, _incompleteReason)) {
        ('incomplete', 'max_output_tokens') => LlmStop.maxTokens,
        ('incomplete', 'content_filter') => LlmStop.refused,
        ('completed', _) when calls => LlmStop.toolCalls,
        ('completed', _) when refused => LlmStop.refused,
        ('completed', _) => LlmStop.end,
        _ => LlmStop.other,
      },
      usage: usage,
    );
  }
}
