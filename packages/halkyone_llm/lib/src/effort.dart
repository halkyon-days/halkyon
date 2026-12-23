/// How much a model thinks before it answers (ADR 0021, D63), from the least
/// to the most: Anthropic's levels, which OpenAI's fields and those
/// compatible with them take by the same names. More effort spends more
/// tokens, each at the same price.
enum LlmEffort(
  /// Its name in settings and in the providers' fields.
  final String key,

  /// The ceiling on output tokens a request at it is meant to ask for: room
  /// for the thinking it allows, which counts towards the ceiling, and for
  /// the answer after it.
  final int outputCeiling,
) {
  low('low', 8192),
  medium('medium', 12288),
  high('high', 16384),
  xhigh('xhigh', 32768),
  max('max', 65536);

  /// The ceiling a request without an effort is meant to ask for, as the
  /// model's own default then thinks: high's, the default of most.
  static const defaultOutputCeiling = 16384;

  /// The level of this [key], or null.
  static LlmEffort? named(String key) {
    for (final effort in values) {
      if (effort.key == key) {
        return effort;
      }
    }
    return null;
  }
}
