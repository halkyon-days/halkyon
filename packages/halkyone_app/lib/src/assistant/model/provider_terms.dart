/// The terms a provider's API is used under, by the host an assistant's
/// requests go to, for the warning before a private studyset's content
/// goes there (Halkyon's ADR 0021, D9); null for a host not listed,
/// which the warning names alone. Only addresses checked to lead to the
/// terms themselves (25 Oct 2026): Mistral's lead to an index of its
/// documents, so it is named alone too.
Uri? providerTermsOf(String host) => switch (host.toLowerCase()) {
  'api.anthropic.com' => Uri.https(
    'www.anthropic.com',
    '/legal/commercial-terms',
  ),
  'api.openai.com' => Uri.https('openai.com', '/policies/services-agreement/'),
  'generativelanguage.googleapis.com' => Uri.https(
    'ai.google.dev',
    '/gemini-api/terms',
  ),
  'openrouter.ai' => Uri.https('openrouter.ai', '/terms'),
  _ => null,
};
