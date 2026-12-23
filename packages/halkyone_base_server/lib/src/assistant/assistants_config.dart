import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:serverpod/serverpod.dart';

/// The shortest key of the providers' opaque IDs taken (`ASSISTANT_ID_KEY`):
/// shorter, it could be guessed, and every person's ID with it.
const assistantIdKeyMinLength = 32;

/// The assistants an instance's operator sets in `deploy/assistants.env`
/// (Halkyon's ADR 0021, point 4 and D37), whom they grant to people.
final class Assistants {
  Assistants._({
    required this.all,
    required this.currency,
    required this.ownKeys,
    required this.idKey,
  });

  /// None: the instance offers no assistant (no `ASSISTANTS`).
  static final none = Assistants._(
    all: const [],
    currency: 'USD',
    ownKeys: false,
    idKey: null,
  );

  /// Each assistant, in the order the operator lists them.
  final List<AssistantSetting> all;

  /// The currency the prices are in (`ASSISTANT_CURRENCY`, ISO 4217), USD
  /// unless set, as the providers bill.
  final String currency;

  /// Whether people may add their own keys (`ASSISTANT_OWN_KEYS`, D5 and
  /// D6), which the instance then never sees.
  final bool ownKeys;

  /// The key the providers' opaque IDs of people are made with
  /// (`ASSISTANT_ID_KEY`, D30); null where no assistant is set.
  final List<int>? idKey;

  /// The assistant [id] names; null for one not set (any more).
  AssistantSetting? named(String id) {
    for (final assistant in all) {
      if (assistant.id == id) {
        return assistant;
      }
    }
    return null;
  }

  /// How strong [assistant] is, 1 to 3, shown as bars beside its name
  /// (D71, the developer's, 27 Nov 2026, so that a simple question needn't
  /// go to the strongest model): the operator's `_TIER` where set, else its
  /// place among the prices of every assistant priced (input and output
  /// per million together), the cheapest 1 and the dearest 3; null where it
  /// has neither, or no other price differs to compare it with.
  int? strengthOf(AssistantSetting assistant) {
    if (assistant.tier case final tier?) {
      return tier;
    }
    double? priceOf(AssistantSetting each) => switch (each.prices) {
      final prices? => prices.input + prices.output,
      null => null,
    };
    final price = priceOf(assistant);
    if (price == null) {
      return null;
    }
    final prices = {for (final each in all) ?priceOf(each)}.toList()..sort();
    if (prices.length < 2) {
      return null;
    }
    return 1 + (2 * prices.indexOf(price) / (prices.length - 1)).round();
  }

  /// The opaque ID the providers learn of [authUserId] (D30): HMAC-SHA256 of
  /// the account under [idKey], in unpadded base64url, 43 characters, which
  /// every provider's field takes. Changing the key gives everyone another.
  String personIdOf(UuidValue authUserId) {
    final key = idKey;
    if (key == null) {
      throw StateError('No assistant is set, so no ID is made');
    }
    final mac = Hmac(sha256, key).convert(utf8.encode(authUserId.uuid));
    return base64Url.encode(mac.bytes).replaceAll('=', '');
  }
}

/// One assistant the operator sets.
final class AssistantSetting {
  AssistantSetting._({
    required this.id,
    required this.name,
    required this.endpoint,
    required this.images,
    required this.prices,
    required this.effort,
    required this.maxEffort,
    required this.tier,
  });

  /// Its ID (`claude`), in lower case: in `ASSISTANTS`, and in upper case
  /// in its variables' names (`ASSISTANT_CLAUDE_…`). Grants name it.
  final String id;

  /// The name people see (`Claude Sonnet`); the ID unless set.
  final String name;

  /// Where it is reached, with the operator's key.
  final LlmEndpoint endpoint;

  /// Whether it reads images (D12).
  final bool images;

  /// Its prices; null where the operator set none, so it counts against
  /// budgets' tokens alone (D59).
  final AssistantPrices? prices;

  /// The effort a question takes unless it names one (`_EFFORT`, D63);
  /// null: the model's own.
  final LlmEffort? effort;

  /// The highest effort a question may name (`_MAX_EFFORT`, else
  /// [effort]); null: none.
  final LlmEffort? maxEffort;

  /// How strong the operator says it is (`_TIER`, 1 to 3, D71); null:
  /// told by its price ([Assistants.strengthOf]).
  final int? tier;

  /// The efforts a question may name, from the least to [maxEffort], each
  /// one its provider takes; empty: none.
  List<LlmEffort> get efforts => [
    if (maxEffort case final highest?)
      for (final effort in LlmEffort.values)
        if (effort.index <= highest.index && endpoint.efforts.contains(effort))
          effort,
  ];

  /// The ceiling on output tokens of a question at [asked], or at [effort]
  /// where it names none: the effort's, as its thinking counts towards it,
  /// which also bounds what the last request within a budget may cost
  /// (D38).
  int outputCeilingAt(LlmEffort? asked) =>
      (asked ?? effort)?.outputCeiling ?? LlmEffort.defaultOutputCeiling;
}

/// What a model costs, per million tokens, in [Assistants.currency] (D38).
final class AssistantPrices {
  AssistantPrices._(this.input, this.output);

  /// Per million input tokens.
  final double input;

  /// Per million output tokens.
  final double output;

  /// What [inputTokens] and [outputTokens] cost, in millionths of the
  /// currency: a token at a price per million costs that price in
  /// millionths.
  int costMicros({required int inputTokens, required int outputTokens}) =>
      (inputTokens * input + outputTokens * output).round();
}

/// [pod]'s assistants: those the tests put in place ([useAssistants]), or
/// those of the operator's environment. Throws a [StateError] for settings
/// it can't use ([assistantsFrom]), which hosts check as they start
/// (`addInstanceRoutes`).
Assistants assistantsOf(Serverpod pod) => switch (_assistantsOf[pod]) {
  (:final assistants?) => assistants,
  _ => _fromEnvironment ??= assistantsFrom(
    (name) => Platform.environment[name],
  ),
};

Assistants? _fromEnvironment;

/// Puts [assistants] in place of the operator's on [pod], null meaning what
/// the environment says: tests do.
void useAssistants(Serverpod pod, Assistants? assistants) =>
    _assistantsOf[pod] = (assistants: assistants);

final _assistantsOf = Expando<({Assistants? assistants})>('Assistants');

/// The assistants [variable] (the environment, by name) sets, empty
/// counting as unset, as Compose passes an unset variable on: `ASSISTANTS`
/// lists their IDs, by commas or spaces, and each has `ASSISTANT_<ID>_NAME`,
/// `_PROTOCOL`, `_BASE_URL`, `_MODEL`, `_KEY`, `_IMAGES`, `_PRICE_INPUT`,
/// `_PRICE_OUTPUT`, `_EFFORT`, `_MAX_EFFORT` and `_TIER`; then `ASSISTANT_CURRENCY`, `ASSISTANT_OWN_KEYS` and
/// `ASSISTANT_ID_KEY`. Throws a [StateError] naming the variable for
/// anything it can't use, so the server stops rather than fail later.
Assistants assistantsFrom(String? Function(String name) variable) {
  String? read(String name) => switch (variable(name)?.trim()) {
    final value? when value.isNotEmpty => value,
    _ => null,
  };
  final ids = <String>[];
  for (final id in (read('ASSISTANTS') ?? '').toLowerCase().split(
    RegExp(r'[\s,]+'),
  )) {
    if (id.isEmpty) {
      continue;
    }
    if (!RegExp(r'^[a-z][a-z0-9_]{0,31}$').hasMatch(id)) {
      throw StateError(
        'ASSISTANTS names "$id": an ID is a letter, then letters, digits or _, '
        'as it is part of the names of its variables.',
      );
    }
    if (ids.contains(id)) {
      throw StateError('ASSISTANTS names "$id" twice.');
    }
    ids.add(id);
  }
  final all = [for (final id in ids) _assistantFrom(id, read)];
  final currency = (read('ASSISTANT_CURRENCY') ?? 'USD').toUpperCase();
  if (!RegExp(r'^[A-Z]{3}$').hasMatch(currency)) {
    throw StateError(
      'ASSISTANT_CURRENCY is "$currency": it is a currency\'s code of three '
      'letters (ISO 4217), such as USD or EUR.',
    );
  }
  final idKey = read('ASSISTANT_ID_KEY');
  if (all.isNotEmpty &&
      (idKey == null || idKey.length < assistantIdKeyMinLength)) {
    throw StateError(
      'ASSISTANT_ID_KEY is ${idKey == null ? 'unset' : '${idKey.length} characters long'}: '
      'with assistants set, it must be at least $assistantIdKeyMinLength '
      '(e.g. `openssl rand -hex 32`).',
    );
  }
  return Assistants._(
    all: List.unmodifiable(all),
    currency: currency,
    ownKeys: _switch(read, 'ASSISTANT_OWN_KEYS'),
    idKey: all.isEmpty ? null : utf8.encode(idKey!),
  );
}

AssistantSetting _assistantFrom(String id, String? Function(String) read) {
  final prefix = 'ASSISTANT_${id.toUpperCase()}_';
  String need(String name) =>
      read('$prefix$name') ??
      (throw StateError('$prefix$name is unset: ASSISTANTS names $id.'));
  final protocolKey = need('PROTOCOL');
  final protocol =
      LlmProtocol.named(protocolKey.toLowerCase()) ??
      (throw StateError(
        '${prefix}PROTOCOL is "$protocolKey": it is '
        '${LlmProtocol.values.map((protocol) => protocol.key).join(', ')}.',
      ));
  final baseUrl = read('${prefix}BASE_URL');
  final LlmEndpoint endpoint;
  try {
    endpoint = LlmEndpoint(
      protocol: protocol,
      model: need('MODEL'),
      // A server of the operator's own may want no key; the providers'
      // addresses always do.
      apiKey: baseUrl == null ? need('KEY') : read('${prefix}KEY') ?? '',
      baseUrl: baseUrl,
    );
  } on FormatException catch (error) {
    throw StateError('${prefix}BASE_URL is "$baseUrl": ${error.message}.');
  }
  final input = read('${prefix}PRICE_INPUT');
  final output = read('${prefix}PRICE_OUTPUT');
  if ((input == null) != (output == null)) {
    throw StateError(
      '${input == null ? '${prefix}PRICE_INPUT' : '${prefix}PRICE_OUTPUT'} is '
      'unset: an assistant has both prices or none.',
    );
  }
  final effort = _effort(read, '${prefix}EFFORT', endpoint);
  final maxEffort = _effort(read, '${prefix}MAX_EFFORT', endpoint);
  if (maxEffort != null && effort == null) {
    throw StateError(
      '${prefix}EFFORT is unset: with ${prefix}MAX_EFFORT, it says the effort '
      'a question takes unless the person picks one.',
    );
  }
  if (maxEffort != null && maxEffort.index < effort!.index) {
    throw StateError(
      '${prefix}MAX_EFFORT is "${maxEffort.key}": the highest effort, it is '
      '${prefix}EFFORT ("${effort.key}") or above.',
    );
  }
  return AssistantSetting._(
    id: id,
    name: read('${prefix}NAME') ?? id,
    endpoint: endpoint,
    images: _switch(read, '${prefix}IMAGES'),
    prices: input == null
        ? null
        : AssistantPrices._(
            _price(input, '${prefix}PRICE_INPUT'),
            _price(output!, '${prefix}PRICE_OUTPUT'),
          ),
    effort: effort,
    maxEffort: maxEffort ?? effort,
    tier: switch (read('${prefix}TIER')) {
      null => null,
      final tier when RegExp(r'^[123]$').hasMatch(tier) => int.parse(tier),
      final tier => throw StateError(
        '${prefix}TIER is "$tier": it is 1, 2 or 3, how strong the model '
        'is beside the others, shown as bars.',
      ),
    },
  );
}

/// The effort [name] sets, whatever its case, one [endpoint] takes.
LlmEffort? _effort(
  String? Function(String) read,
  String name,
  LlmEndpoint endpoint,
) {
  final text = read(name);
  if (text == null) {
    return null;
  }
  final effort =
      LlmEffort.named(text.toLowerCase()) ??
      (throw StateError(
        '$name is "$text": it is '
        '${LlmEffort.values.map((effort) => effort.key).join(', ')}.',
      ));
  if (!endpoint.efforts.contains(effort)) {
    throw StateError(
      endpoint.efforts.isEmpty
          ? '$name is "$text": ${endpoint.host} takes no effort.'
          : '$name is "$text": ${endpoint.host} takes '
                '${endpoint.efforts.map((effort) => effort.key).join(', ')}.',
    );
  }
  return effort;
}

double _price(String text, String name) {
  final price = RegExp(r'^\d+(\.\d+)?$').hasMatch(text)
      ? double.parse(text)
      : null;
  return price ??
      (throw StateError(
        '$name is "$text": it is a price per million tokens, with a point '
        'for decimals (3 or 0.25).',
      ));
}

bool _switch(String? Function(String) read, String name) =>
    switch (read(name)?.toLowerCase()) {
      null || 'off' => false,
      'on' => true,
      final other => throw StateError('$name is "$other": it is on or off.'),
    };
