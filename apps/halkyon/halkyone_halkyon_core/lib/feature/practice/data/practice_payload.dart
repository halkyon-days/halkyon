import 'dart:typed_data';

import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/environment_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/scenario_content.dart';

// Practice's revisions as their records store them (see core/content/payload;
// ADR 0082, D12). Schema 1: an environment's title, release, size,
// cloud-init and whether scenarios get a fresh VM, read as no where it is
// missing; a scenario's title, task, setup, check, hints and solution, the
// solution left out where there is none.

/// The newest schema of an environment this app writes.
const environmentSchemaVersion = 1;

/// The newest schema of a scenario this app writes.
const scenarioSchemaVersion = 1;

/// Encodes an environment's content into a revision's payload.
ByteData encodeEnvironmentPayload(EnvironmentContent content) =>
    encodePayload(environmentSchemaVersion, {
      'title': content.title,
      'release': content.release,
      'cpus': content.cpus,
      'memoryMb': content.memoryMb,
      'diskGb': content.diskGb,
      'cloudInit': content.cloudInit,
      'freshVm': content.freshVm,
    });

/// Decodes an environment revision's payload; a [FormatException] for
/// anything else, a newer schema's too.
EnvironmentContent decodeEnvironmentPayload(ByteData payload) {
  final json = decodePayload(payload, newestSchema: environmentSchemaVersion);
  if (json case {
    'title': final String title,
    'release': final String release,
    'cpus': final int cpus,
    'memoryMb': final int memoryMb,
    'diskGb': final int diskGb,
    'cloudInit': final String cloudInit,
  }) {
    return EnvironmentContent(
      title: title,
      release: release,
      cpus: cpus,
      memoryMb: memoryMb,
      diskGb: diskGb,
      cloudInit: cloudInit,
      freshVm: json['freshVm'] == true,
    );
  }
  throw const FormatException('Not an environment payload.');
}

/// Encodes a scenario's content into a revision's payload.
ByteData encodeScenarioPayload(ScenarioContent content) =>
    encodePayload(scenarioSchemaVersion, {
      'title': content.title,
      'task': content.task.toJson(),
      'setup': content.setup,
      'check': content.check,
      'hints': [for (final hint in content.hints) hint.toJson()],
      if (content.solution case final solution?) 'solution': solution.toJson(),
    });

/// Decodes a scenario revision's payload; a [FormatException] for anything
/// else, a newer schema's too.
ScenarioContent decodeScenarioPayload(ByteData payload) {
  final json = decodePayload(payload, newestSchema: scenarioSchemaVersion);
  if (json case {
    'title': final String title,
    'task': final Map<String, Object?> task,
    'setup': final String setup,
    'check': final String check,
    'hints': final List<Object?> hints,
  }) {
    return ScenarioContent(
      title: title,
      task: RichContent.fromJson(task),
      setup: setup,
      check: check,
      hints: [
        for (final hint in hints)
          if (hint is Map<String, Object?>) RichContent.fromJson(hint),
      ],
      solution: switch (json['solution']) {
        final Map<String, Object?> solution => RichContent.fromJson(solution),
        _ => null,
      },
    );
  }
  throw const FormatException('Not a scenario payload.');
}
