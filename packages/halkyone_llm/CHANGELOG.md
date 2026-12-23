## 0.1.0

* One interface (`LlmClient`) over Anthropic's Messages API, OpenAI's chat completions
  (with each known host's fields, and the local servers') and OpenAI's Responses API,
  streamed over plain HTTP; failures by kind; `FakeLlmClient` for tests; the recording
  tool; `LlmEndpoint.onThisMachine`.
