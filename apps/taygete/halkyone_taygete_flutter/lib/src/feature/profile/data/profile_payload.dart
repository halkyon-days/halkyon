import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';

/// The schema of a profile's payload this app writes and reads.
const profileSchemaVersion = 1;

/// [content] as its row's payload, before sealing: UTF-8 JSON, the birth
/// date as `YYYY-MM-DD`, the sleep goal in minutes, a figure not given left
/// out.
ByteData encodeProfile(ProfileContent content) => ByteData.sublistView(
  Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'schemaVersion': profileSchemaVersion,
        'sex': ?content.sex?.name,
        if (content.birthDate case final born?)
          'birthDate': born.toIso8601String().substring(0, 10),
        'heightCm': ?content.heightCm,
        'weightKg': ?content.weightKg,
        'restingHeartRate': ?content.restingHeartRate,
        'maxHeartRate': ?content.maxHeartRate,
        'vo2Max': ?content.vo2Max,
        'trainingBackground': ?content.trainingBackground?.name,
        'typicalDay': ?content.typicalDay?.name,
        'sleepGoalMinutes': ?content.sleepGoal?.inMinutes,
        'weightUnit': ?content.weightUnit?.name,
      }),
    ),
  ),
);

/// The profile [payload] holds, opened; null for one of a newer schema or
/// one it can't read. A value it doesn't know is no value.
ProfileContent? decodeProfile(ByteData payload) {
  try {
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(payload)),
    ) as Map<String, Object?>;
    final version = json['schemaVersion']! as int;
    if (version > profileSchemaVersion) {
      log('A profile of schema $version skipped', name: 'Profile');
      return null;
    }
    final sleep = json['sleepGoalMinutes'] as int?;
    return ProfileContent(
      sex: Sex.values.asNameMap()[json['sex']],
      birthDate: switch (json['birthDate']) {
        final String date => DateTime.parse('${date}T00:00:00Z'),
        _ => null,
      },
      heightCm: json['heightCm'] as int?,
      weightKg: (json['weightKg'] as num?)?.toDouble(),
      restingHeartRate: json['restingHeartRate'] as int?,
      maxHeartRate: json['maxHeartRate'] as int?,
      vo2Max: json['vo2Max'] as int?,
      trainingBackground: TrainingBackground.values
          .asNameMap()[json['trainingBackground']],
      typicalDay: TypicalDay.values.asNameMap()[json['typicalDay']],
      sleepGoal: sleep == null ? null : Duration(minutes: sleep),
      weightUnit: WeightUnit.values.asNameMap()[json['weightUnit']],
    );
  } on Object catch (error) {
    log('A profile not read: ${error.runtimeType}', name: 'Profile');
    return null;
  }
}
