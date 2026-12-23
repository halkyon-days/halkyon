/// Language models' APIs in pure Dart, streamed, over plain HTTP (ADR 0021,
/// point 5): Anthropic's Messages API, OpenAI's chat completions (and every
/// service compatible with them, each known host's fields, D45) and OpenAI's
/// Responses API (D46), behind one interface of what all three share: a
/// system prompt and messages, text as it is written, images, and tool
/// calls. Nothing here keeps or logs what is asked or answered.
library;

export 'src/client.dart' show EndpointEfforts, HttpLlmClient, LlmClient;
export 'src/conversation.dart';
export 'src/effort.dart';
export 'src/endpoint.dart';
export 'src/failure.dart';
