import 'package:equatable/equatable.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// An assistant the person added with their own key (Halkyon's ADR
/// 0021, point 10), where the operator allows it: the app asks its
/// provider directly, and the instance sees neither the key nor what is
/// asked. Kept in the person's settings, sealed with their personal key, so
/// it reaches their other devices and the instance can't read it.
final class const OwnAssistant({
  /// Its ID on the person's devices, made as it is added.
  required final String id,

  /// The name the person gave it.
  required final String name,
  required final LlmProtocol protocol,

  /// The provider's address; null for the protocol's own.
  final String? baseUrl,

  /// The model's name at the provider.
  required final String model,

  /// The person's key; empty for a model of their own that takes none.
  required final String apiKey,

  /// Whether it reads images (point 7, D12).
  final bool images = false,
}) with Equatable {
  /// Where it is reached; a [FormatException] for an address that won't do
  /// (`LlmEndpoint`'s rules: https, or http on the same network).
  LlmEndpoint get endpoint => LlmEndpoint(
    protocol: protocol,
    model: model,
    apiKey: apiKey,
    baseUrl: baseUrl,
  );

  /// The host requests go to.
  String get host => endpoint.host;

  /// Whether it runs on this machine, where a private studyset's content
  /// goes without a warning (Halkyon's ADR 0021, D9).
  bool get onThisMachine => endpoint.onThisMachine;

  @override
  List<Object?> get props => [
    id,
    name,
    protocol,
    baseUrl,
    model,
    apiKey,
    images,
  ];

  // Never the key, wherever it is printed.
  @override
  String toString() => 'OwnAssistant($id, ${protocol.key}, $model)';
}
