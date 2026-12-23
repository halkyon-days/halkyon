import 'dart:typed_data';

import 'package:halkyone_myrmex_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// The schema of a label's payload this app writes and reads.
const labelSchemaVersion = 1;

/// [content] as its row's payload, before sealing.
ByteData encodeLabel(LabelContent content) => encodeJson(labelSchemaVersion, {
  'name': content.name,
  'color': ?content.color?.name,
  'position': content.position,
  if (content.favorite) 'favorite': true,
});

/// The label [payload] holds, opened; null for one it can't read.
LabelContent? decodeLabel(ByteData payload) => decodeJson(
  payload,
  version: labelSchemaVersion,
  name: 'Label',
  read: (json) => LabelContent(
    name: json['name']! as String,
    color: PaletteColor.byName(json['color'] as String?),
    position: (json['position'] as num?)?.toDouble() ?? 0,
    favorite: json['favorite'] as bool? ?? false,
  ),
);
