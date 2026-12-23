/// The protocols the adapters speak (ADR 0021, point 5, and D46).
enum LlmProtocol(
  /// Its name in settings (`ASSISTANT_<ID>_PROTOCOL`).
  final String key,

  /// The provider's own address, where an endpoint names none.
  final String defaultBaseUrl,
) {
  /// Anthropic's Messages API (`POST {base}/v1/messages`). Its base URL is
  /// without `/v1`, as Anthropic's SDKs take it (`https://api.anthropic.com`).
  anthropic('anthropic', 'https://api.anthropic.com'),

  /// OpenAI's chat completions (`POST {base}/chat/completions`), which
  /// OpenAI-compatible services speak too: Mistral, Gemini's compatibility
  /// endpoint, OpenRouter, and local models through Ollama, llama.cpp or
  /// vLLM. Its base URL is with `/v1`, as OpenAI's SDKs take it and as those
  /// services give theirs (`https://api.openai.com/v1`).
  openai('openai', 'https://api.openai.com/v1'),

  /// OpenAI's Responses API (`POST {base}/responses`), its current one, on
  /// which alone its newest models call tools (D46).
  openaiResponses('openai-responses', 'https://api.openai.com/v1');

  /// The protocol of this [key], or null.
  static LlmProtocol? named(String key) {
    for (final protocol in values) {
      if (protocol.key == key) {
        return protocol;
      }
    }
    return null;
  }
}

/// Where one assistant is reached: an operator's (ADR 0021, point 4) or a
/// person's own (point 10).
///
/// A base URL other than `https` is refused (a [FormatException]), but for a
/// model on the same machine or network (`localhost`, a private or
/// link-local address, a container's name), as Ollama and llama.cpp serve.
final class LlmEndpoint({
  /// The protocol it speaks.
  required final LlmProtocol protocol,

  /// The model's name at the provider (`claude-sonnet-5-5`).
  required final String model,

  /// The key it is called with; empty for a local model that asks for none.
  required final String apiKey,
  String? baseUrl,
}) {
  /// Its base URL, without a trailing `/`: the one given, or the protocol's
  /// own.
  final Uri baseUrl = _baseUrl(baseUrl ?? protocol.defaultBaseUrl);

  /// The host requests go to, which the person agrees to (ADR 0021, D40).
  String get host => baseUrl.host;

  /// Whether requests stay on this machine: a loopback address, or
  /// localhost (RFC 6761), where a private studyset's content may go
  /// without a warning (D9). Not the local network, which may be shared.
  bool get onThisMachine {
    final name = host.toLowerCase();
    if (name.contains(':')) {
      return name == '::1';
    }
    final octets = name.split('.').map(int.tryParse).toList();
    if (octets.length == 4 && octets.every((octet) => octet != null)) {
      return octets.first == 127;
    }
    return name == 'localhost' || name.endsWith('.localhost');
  }

  @override
  String toString() => 'LlmEndpoint(${protocol.name}, $baseUrl, $model)';

  static Uri _baseUrl(String text) {
    final url = Uri.tryParse(text.trim());
    if (url == null || !url.hasAuthority || url.host.isEmpty) {
      throw FormatException('Not an address', text);
    }
    if (url.hasQuery || url.hasFragment || url.userInfo.isNotEmpty) {
      throw FormatException('Only a scheme, host, port and path', text);
    }
    if (url.scheme != 'https' &&
        !(url.scheme == 'http' && _isLocal(url.host))) {
      throw FormatException('Only https, or http on this network', text);
    }
    final path = url.path.endsWith('/')
        ? url.path.substring(0, url.path.length - 1)
        : url.path;
    return url.replace(path: path);
  }

  /// Whether [host] can only be on the same machine or network: a name of
  /// one label (a container's, beside the server), a name under a suffix
  /// reserved for local networks, or a loopback, private or link-local
  /// address.
  static bool _isLocal(String host) {
    final name = host.toLowerCase();
    if (name.contains(':')) {
      return name == '::1' ||
          name.startsWith('fe80:') ||
          name.startsWith('fc') ||
          name.startsWith('fd');
    }
    final octets = name.split('.').map(int.tryParse).toList();
    if (octets.length == 4 && octets.every((octet) => octet != null)) {
      final [a!, b!, ...] = octets;
      return a == 127 ||
          a == 10 ||
          (a == 172 && b >= 16 && b < 32) ||
          (a == 192 && b == 168) ||
          (a == 169 && b == 254);
    }
    return !name.contains('.') || _localSuffixes.any(name.endsWith);
  }

  /// localhost (RFC 6761), mDNS (RFC 6762), home networks (RFC 8375) and
  /// `.internal`, which ICANN reserved for private use in 2024.
  static const _localSuffixes = [
    '.localhost',
    '.local',
    '.home.arpa',
    '.internal',
  ];
}
