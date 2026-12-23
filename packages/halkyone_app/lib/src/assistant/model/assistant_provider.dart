import 'package:equatable/equatable.dart';

/// Who provides an assistant, as people know them by its host (Halkyon
/// Halkyon's ADR 0021, D60): Anthropic, OpenAI, Google, Mistral and
/// OpenRouter by their APIs' hosts, any other host by itself (a model of
/// the operator's own, a proxy).
final class const AssistantProvider(
  /// What names it: a known provider's own word (`anthropic`), else the
  /// host.
  final String key,

  /// Its name as people know it (`Anthropic`), else the host.
  final String name,
) with Equatable {
  /// The provider at [host].
  factory of(String host) => switch (host.toLowerCase()) {
    'api.anthropic.com' => anthropic,
    'api.openai.com' => openai,
    'generativelanguage.googleapis.com' => google,
    'api.mistral.ai' => mistral,
    'openrouter.ai' => openrouter,
    final other => AssistantProvider(other, other),
  };

  static const anthropic = AssistantProvider('anthropic', 'Anthropic');
  static const openai = AssistantProvider('openai', 'OpenAI');
  static const google = AssistantProvider('google', 'Google');
  static const mistral = AssistantProvider('mistral', 'Mistral');
  static const openrouter = AssistantProvider('openrouter', 'OpenRouter');

  /// The model's own name in an assistant's [name], where its provider
  /// shows beside it already (Halkyon's ADR 0021, D69: the field's
  /// button, in the provider's colour): Anthropic's without the family
  /// every one of its models shares ('Claude Haiku 4.5' as 'Haiku 4.5');
  /// any other provider's as it is, as OpenAI's names say which model
  /// ('GPT-5', 'GPT-5 mini'). As it is too where nothing would be left.
  String modelName(String name) {
    final family = switch (this) {
      anthropic => 'Claude',
      _ => null,
    };
    if (family == null) {
      return name;
    }
    final trimmed = name.trim();
    final rest = trimmed.length > family.length
        ? trimmed.substring(family.length)
        : '';
    if (!trimmed.toLowerCase().startsWith(family.toLowerCase()) ||
        !rest.startsWith(' ') ||
        rest.trim().isEmpty) {
      return name;
    }
    return rest.trim();
  }

  @override
  List<Object?> get props => [key, name];
}

/// [items] by their provider, the host of each as [hostOf] gives it: the
/// providers in the order their first item comes, each one's items in
/// theirs.
List<(AssistantProvider, List<T>)> byProvider<T>(
  Iterable<T> items,
  String Function(T item) hostOf,
) {
  final groups = <AssistantProvider, List<T>>{};
  for (final item in items) {
    (groups[AssistantProvider.of(hostOf(item))] ??= []).add(item);
  }
  return [
    for (final MapEntry(key: provider, value: each) in groups.entries)
      (provider, each),
  ];
}
