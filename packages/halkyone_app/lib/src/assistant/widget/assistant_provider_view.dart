import 'package:halkyone_app/src/assistant/model/assistant_provider.dart';
import 'package:material_ui/material_ui.dart';

/// The colour [provider] is known by (Halkyon's ADR 0021, D60), as
/// its own brand shows it: Anthropic's clay, Google's blue, Mistral's
/// orange; null for those whose own is black or white (OpenAI,
/// OpenRouter) and any other host, which take the theme's.
Color? providerColor(AssistantProvider provider) => switch (provider) {
  AssistantProvider.anthropic => const Color(0xFFD97757),
  AssistantProvider.google => const Color(0xFF4285F4),
  AssistantProvider.mistral => const Color(0xFFFA500F),
  _ => null,
};

/// [provider]'s colour, or the theme's for one without.
Color providerColorIn(BuildContext context, AssistantProvider provider) =>
    providerColor(provider) ?? Theme.of(context).colorScheme.onSurfaceVariant;

/// A group of assistants' heading: their provider's name after a dot in
/// its colour, as an app's settings title a group.
class const ProviderLabel(final AssistantProvider provider, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        ProviderDot(provider),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            provider.name,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// A dot in [provider]'s colour.
class const ProviderDot(final AssistantProvider provider, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(
      color: providerColorIn(context, provider),
      shape: BoxShape.circle,
    ),
  );
}
