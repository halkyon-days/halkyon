import 'dart:async';
import 'dart:convert';

import 'package:halkyone_llm/src/anthropic.dart';
import 'package:halkyone_llm/src/conversation.dart';
import 'package:halkyone_llm/src/effort.dart';
import 'package:halkyone_llm/src/endpoint.dart';
import 'package:halkyone_llm/src/failure.dart';
import 'package:halkyone_llm/src/openai.dart';
import 'package:halkyone_llm/src/openai_responses.dart';
import 'package:halkyone_llm/src/sse.dart';
import 'package:http/http.dart' as http;

/// Sends requests to assistants, each in its endpoint's protocol, the answer
/// streamed.
abstract interface class LlmClient {
  /// A client over HTTP, on [httpClient] or one of its own.
  factory({http.Client? httpClient}) = HttpLlmClient;

  /// Sends [request] to [endpoint]: [LlmTextDelta]s as the model writes,
  /// then [LlmFinished], or an [LlmFailure] as the stream's error. Cancelling
  /// the subscription aborts the request. Throws an [ArgumentError] for an
  /// effort the endpoint takes not ([EndpointEfforts.efforts]), before
  /// anything goes.
  Stream<LlmEvent> send(LlmEndpoint endpoint, LlmRequest request);

  /// Closes the HTTP client, where it is the client's own.
  void close();
}

/// [LlmClient] over HTTP: the protocols' adapters, no SDKs.
final class HttpLlmClient({
  http.Client? httpClient,

  /// How long a reply may take to begin (a local model may first have to
  /// load).
  final Duration headersTimeout = const Duration(minutes: 2),

  /// How long a reply may stay silent (a model may think for minutes before
  /// it writes).
  final Duration idleTimeout = const Duration(minutes: 5),
}) implements LlmClient {
  final http.Client _http = httpClient ?? http.Client();
  final bool _ownsHttp = httpClient == null;

  @override
  Stream<LlmEvent> send(LlmEndpoint endpoint, LlmRequest request) {
    checkEffort(endpoint, request);
    final ProtocolAdapter adapter = switch (endpoint.protocol) {
      LlmProtocol.anthropic => AnthropicAdapter(endpoint),
      LlmProtocol.openai => OpenAiAdapter(endpoint),
      LlmProtocol.openaiResponses => OpenAiResponsesAdapter(endpoint),
    };
    final abort = Completer<void>();
    late final StreamController<LlmEvent> events;
    events = StreamController<LlmEvent>(
      onListen: () => unawaited(_run(adapter, request, abort, events)),
      onCancel: () {
        if (!abort.isCompleted) {
          abort.complete();
        }
      },
    );
    return events.stream;
  }

  Future<void> _run(
    ProtocolAdapter adapter,
    LlmRequest request,
    Completer<void> abort,
    StreamController<LlmEvent> events,
  ) async {
    final reader = adapter.reader();
    try {
      final httpRequest =
          http.AbortableRequest(
              'POST',
              adapter.url,
              abortTrigger: abort.future,
            )
            ..headers.addAll(adapter.headers)
            ..headers['content-type'] = 'application/json'
            ..headers['accept'] = 'text/event-stream'
            ..bodyBytes = utf8.encode(jsonEncode(adapter.body(request)));
      final response = await _http
          .send(httpRequest)
          .timeout(
            headersTimeout,
            onTimeout: () => throw _silent(headersTimeout),
          );
      if (response.statusCode != 200) {
        final body = await http.ByteStream(
          response.stream.timeout(
            idleTimeout,
            onTimeout: (sink) => sink.close(),
          ),
        ).toBytes();
        throw adapter.failureOf(response.statusCode, response.headers, body);
      }
      // Silence is timed on the bytes, before they are read: a reader
      // cancelled while it waits for them would never finish cancelling.
      final bytes = response.stream.timeout(
        idleTimeout,
        onTimeout: (sink) => sink
          ..addError(_silent(idleTimeout))
          ..close(),
      );
      await for (final event in parseSse(bytes)) {
        for (final out in reader.read(event)) {
          if (abort.isCompleted) {
            return;
          }
          events.add(out);
        }
        if (reader.finished) {
          break;
        }
      }
      final finished = reader.end();
      if (!abort.isCompleted) {
        events.add(finished);
      }
    } on LlmFailure catch (failure) {
      if (!abort.isCompleted) {
        events.addError(failure.withUsage(reader.usage));
      }
    } on http.RequestAbortedException {
      // The listener cancelled: nobody is left to tell.
    } on http.ClientException catch (error) {
      if (!abort.isCompleted) {
        events.addError(
          LlmFailure(
            kind: LlmFailureKind.network,
            detail: error.message,
            usage: reader.usage,
          ),
        );
      }
    } on FormatException catch (error) {
      if (!abort.isCompleted) {
        events.addError(
          LlmFailure(
            kind: LlmFailureKind.malformed,
            detail: 'Unreadable reply: ${error.message}',
            usage: reader.usage,
          ),
        );
      }
    } on Object catch (error) {
      // A reply of another shape than its protocol's: a field missing or of
      // another type. Only the error's type is kept, as its text may quote
      // the reply.
      if (!abort.isCompleted) {
        events.addError(
          LlmFailure(
            kind: LlmFailureKind.malformed,
            detail: 'Unreadable reply: ${error.runtimeType}',
            usage: reader.usage,
          ),
        );
      }
    } finally {
      if (!events.isClosed) {
        await events.close();
      }
    }
  }

  LlmFailure _silent(Duration after) => LlmFailure(
    kind: LlmFailureKind.network,
    detail: 'No reply for ${after.inSeconds} s',
  );

  @override
  void close() {
    if (_ownsHttp) {
      _http.close();
    }
  }
}

/// What an [LlmEndpoint] takes, by its protocol and host.
extension EndpointEfforts on LlmEndpoint {
  /// The levels of effort a request to it may carry ([LlmRequest.effort],
  /// ADR 0021, D63): every one but at Gemini (low to high) and Mistral
  /// (none). Which a model has is the model's: a level it lacks is refused
  /// by its provider.
  Set<LlmEffort> get efforts => switch (protocol) {
    LlmProtocol.anthropic => AnthropicAdapter.efforts,
    LlmProtocol.openai => OpenAiAdapter.effortsAt(host),
    LlmProtocol.openaiResponses => OpenAiResponsesAdapter.efforts,
  };
}

/// Throws an [ArgumentError] where [request]'s effort is one [endpoint]
/// takes not ([EndpointEfforts.efforts]): [LlmClient.send]'s first check.
void checkEffort(LlmEndpoint endpoint, LlmRequest request) {
  if (request.effort case final effort?
      when !endpoint.efforts.contains(effort)) {
    throw ArgumentError.value(
      effort.key,
      'effort',
      'Not taken at ${endpoint.host}',
    );
  }
}

/// What a protocol's adapter provides [HttpLlmClient] with.
abstract interface class ProtocolAdapter() {
  /// Where requests go.
  Uri get url;

  /// The request's headers but its content's type: the key, the version.
  Map<String, String> get headers;

  /// The request's JSON body, to stream the answer.
  Map<String, Object?> body(LlmRequest request);

  /// A reader of one reply's events.
  ReplyReader reader();

  /// The failure a reply other than `200 OK` stands for.
  LlmFailure failureOf(int status, Map<String, String> headers, List<int> body);
}

/// Reads one reply's server-sent events into [LlmEvent]s.
abstract interface class ReplyReader() {
  /// The events [event] stands for; throws [LlmFailure] for an error the
  /// provider streams.
  Iterable<LlmEvent> read(SseEvent event);

  /// Whether the reply said it is over, so nothing after counts.
  bool get finished;

  /// The answer, once the stream is over; throws [LlmFailure] if it ended
  /// before the answer did.
  LlmFinished end();

  /// What the provider counted so far.
  LlmUsage get usage;
}

/// [LlmFailure] with what was counted before it, for a failure thrown before
/// the reader knew.
extension on LlmFailure {
  LlmFailure withUsage(LlmUsage counted) => usage != LlmUsage.none
      ? this
      : LlmFailure(
          kind: kind,
          detail: detail,
          status: status,
          retryAfter: retryAfter,
          usage: counted,
        );
}

/// The failure a reply's [status] stands for, with the provider's [detail]
/// and its `retry-after` header.
LlmFailure failureOfStatus(
  int status,
  Map<String, String> headers,
  String detail,
) => LlmFailure(
  kind: switch (status) {
    401 || 402 || 403 => LlmFailureKind.key,
    429 => LlmFailureKind.rateLimited,
    503 || 529 => LlmFailureKind.unavailable,
    >= 500 => LlmFailureKind.provider,
    _ => LlmFailureKind.request,
  },
  detail: redacted(detail),
  status: status,
  retryAfter: _retryAfter(headers['retry-after']),
);

Duration? _retryAfter(String? header) {
  final seconds = int.tryParse(header?.trim() ?? '');
  return seconds == null || seconds < 0 ? null : Duration(seconds: seconds);
}

/// A provider's words fit for the logs: at most 300 characters, and what
/// looks like a key (OpenAI quotes part of a wrong one) cut.
String redacted(String detail) {
  final cut = detail.replaceAllMapped(
    RegExp(r'\b(sk|key)-[A-Za-z0-9_*\-]{4,}'),
    (match) => '${match[1]}-…',
  );
  return cut.length <= 300 ? cut : '${cut.substring(0, 300)}…';
}

/// The JSON object [text] holds, or a [FormatException].
Map<String, Object?> jsonObject(String text) {
  final value = jsonDecode(text);
  if (value is! Map<String, Object?>) {
    throw const FormatException('Not a JSON object');
  }
  return value;
}
