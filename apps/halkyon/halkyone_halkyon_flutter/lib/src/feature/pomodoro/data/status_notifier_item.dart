import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dbus/dbus.dart';

/// An entry of the indicator's menu: an action's `key` and `label`, or a
/// line of text that does nothing (not `enabled`).
typedef IndicatorEntry = ({String key, String label, bool enabled});

/// An icon in the desktop's top bar with a short text beside it and a menu,
/// as a StatusNotifierItem (the protocol GNOME's AppIndicator extension,
/// Ubuntu's built in, and KDE show), menu through `com.canonical.dbusmenu`.
///
/// Written over package:dbus rather than libayatana-appindicator, which a
/// build would need besides. Laid out as libayatana lays itself out, within
/// what the snap's rules allow (snapd v2.77's `desktop-legacy` plug, checked
/// 2026-10-07): the item at `/org/ayatana/NotificationItem/<id>`, the only
/// path the label's signal (`XAyatanaNewLabel`) may come from, registered
/// with the watcher by that path under the connection's own name, since the
/// item may bind no name of its own; the menu at `/MenuBar`. [id] names the
/// path, in letters, digits and underscores. A desktop without a watcher
/// (stock GNOME without the extension) shows nothing, and [show] says so.
class StatusNotifierItem(final DBusClient _bus, {required final String id}) {
  static const _watcher = 'org.kde.StatusNotifierWatcher';

  late final _item = _Item(id);
  late final _menu = _Menu();

  /// Whether the item and its menu are on the bus.
  var _exported = false;

  /// Whether the top bar's watcher knows the item.
  var _registered = false;
  StreamSubscription<DBusNameOwnerChangedEvent>? _watcherChanges;

  /// The keys of the menu entries chosen.
  Stream<String> get chosen => _menu.chosen.stream;

  /// Shows the icon with [label] beside it, [title] as its name, and
  /// [entries] as its menu; whether a top bar shows it. Asks the top bar's
  /// watcher again each time until one knows the item, and again when the
  /// watcher restarts (the shell, or its extension, turned off and on).
  Future<bool> show({
    required String title,
    required String label,
    required List<IndicatorEntry> entries,
  }) async {
    await _menu.update(entries);
    await _item.update(title: title, label: label, active: true);
    if (!_exported) {
      await _bus.registerObject(_item);
      await _bus.registerObject(_menu);
      _exported = true;
      _watcherChanges = _bus.nameOwnerChanged
          .where((change) => change.name == _watcher)
          .listen((change) {
            _registered = false;
            if (change.newOwner != null && _item.active) {
              unawaited(_register());
            }
          });
    }
    if (!_registered) {
      await _register();
    }
    return _registered;
  }

  Future<void> _register() async {
    try {
      await DBusRemoteObject(
        _bus,
        name: _watcher,
        path: DBusObjectPath('/StatusNotifierWatcher'),
      ).callMethod(
        _watcher,
        'RegisterStatusNotifierItem',
        [DBusString(_item.path.value)],
        replySignature: DBusSignature(''),
      );
      _registered = true;
    } on DBusMethodResponseException {
      // No watcher: no top bar shows such icons here, for now.
      _registered = false;
    }
  }

  /// Only the text beside the icon changes, as a countdown does.
  Future<void> label(String label) => _item.update(label: label);

  /// Hides the icon.
  Future<void> hide() => _item.update(active: false);

  /// Stops following the watcher.
  Future<void> dispose() async => await _watcherChanges?.cancel();
}

const _itemInterface = 'org.kde.StatusNotifierItem';
const _menuInterface = 'com.canonical.dbusmenu';
final _menuPath = DBusObjectPath('/MenuBar');

class _Item(final String _id) extends DBusObject {
  this : super(DBusObjectPath('/org/ayatana/NotificationItem/$_id'));

  var _title = '';
  var _label = '';
  var _active = false;

  /// Whether the icon shows.
  bool get active => _active;

  Future<void> update({String? title, String? label, bool? active}) async {
    if (title != null && title != _title) {
      _title = title;
      await emitSignal(_itemInterface, 'NewTitle');
      await emitSignal(_itemInterface, 'NewToolTip');
    }
    if (label != null && label != _label) {
      _label = label;
      await emitSignal(_itemInterface, 'XAyatanaNewLabel', [
        DBusString(label),
        const DBusString('00:00'),
      ]);
    }
    if (active != null && active != _active) {
      _active = active;
      await emitSignal(_itemInterface, 'NewStatus', [DBusString(_status)]);
    }
  }

  String get _status => _active ? 'Active' : 'Passive';

  Map<String, DBusValue> get _properties => {
    'Category': const DBusString('ApplicationStatus'),
    'Id': DBusString(_id),
    'Title': DBusString(_title),
    'Status': DBusString(_status),
    'WindowId': const DBusInt32(0),
    'IconName': const DBusString(''),
    'IconPixmap': _pixmaps,
    'OverlayIconName': const DBusString(''),
    'OverlayIconPixmap': _noPixmaps,
    'AttentionIconName': const DBusString(''),
    'AttentionIconPixmap': _noPixmaps,
    'AttentionMovieName': const DBusString(''),
    'ToolTip': DBusStruct([
      const DBusString(''),
      _noPixmaps,
      DBusString(_title),
      DBusString(_label),
    ]),
    'ItemIsMenu': const DBusBoolean(true),
    'Menu': _menuPath,
    'XAyatanaLabel': DBusString(_label),
    'XAyatanaLabelGuide': const DBusString('00:00'),
    'XAyatanaOrderingIndex': const DBusUint32(0),
  };

  @override
  Future<DBusMethodResponse> getProperty(String interface, String name) async {
    if (interface == _itemInterface) {
      if (_properties[name] case final value?) {
        return DBusGetPropertyResponse(value);
      }
    }
    return DBusMethodErrorResponse.unknownProperty();
  }

  @override
  Future<DBusMethodResponse> getAllProperties(String interface) async =>
      DBusGetAllPropertiesResponse(
        interface == _itemInterface ? _properties : {},
      );

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async =>
      call.interface == _itemInterface
      // Activating the icon opens its menu (ItemIsMenu); nothing else.
      ? DBusMethodSuccessResponse()
      : DBusMethodErrorResponse.unknownInterface();
}

class _Menu() extends DBusObject {
  this : super(_menuPath);

  final chosen = StreamController<String>.broadcast();
  var _entries = <IndicatorEntry>[];
  var _revision = 1;

  Future<void> update(List<IndicatorEntry> entries) async {
    if (_same(entries, _entries)) {
      return;
    }
    _entries = entries;
    _revision++;
    await emitSignal(_menuInterface, 'LayoutUpdated', [
      DBusUint32(_revision),
      const DBusInt32(0),
    ]);
  }

  static bool _same(List<IndicatorEntry> a, List<IndicatorEntry> b) =>
      a.length == b.length &&
      [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((same) => same);

  /// The properties of the entry [id]: the root (0) or an entry (1 on).
  Map<String, DBusValue> _propertiesOf(int id) => id == 0
      ? {'children-display': const DBusString('submenu')}
      : {
          'label': DBusString(_entries[id - 1].label),
          'enabled': DBusBoolean(_entries[id - 1].enabled),
          'visible': const DBusBoolean(true),
        };

  DBusStruct _layout(int id, {required bool withChildren}) => DBusStruct([
    DBusInt32(id),
    DBusDict.stringVariant(_propertiesOf(id)),
    DBusArray.variant([
      if (id == 0 && withChildren)
        for (var child = 1; child <= _entries.length; child++)
          _layout(child, withChildren: false),
    ]),
  ]);

  @override
  Future<DBusMethodResponse> getProperty(String interface, String name) async =>
      switch ((interface, name)) {
        (_menuInterface, 'Version') => DBusGetPropertyResponse(
          const DBusUint32(3),
        ),
        (_menuInterface, 'TextDirection') => DBusGetPropertyResponse(
          const DBusString('ltr'),
        ),
        (_menuInterface, 'Status') => DBusGetPropertyResponse(
          const DBusString('normal'),
        ),
        (_menuInterface, 'IconThemePath') => DBusGetPropertyResponse(
          DBusArray.string(const []),
        ),
        _ => DBusMethodErrorResponse.unknownProperty(),
      };

  @override
  Future<DBusMethodResponse> getAllProperties(String interface) async =>
      DBusGetAllPropertiesResponse(
        interface == _menuInterface
            ? {
                'Version': const DBusUint32(3),
                'TextDirection': const DBusString('ltr'),
                'Status': const DBusString('normal'),
                'IconThemePath': DBusArray.string(const []),
              }
            : {},
      );

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    if (call.interface != _menuInterface) {
      return DBusMethodErrorResponse.unknownInterface();
    }
    switch (call.name) {
      case 'GetLayout':
        final parent = (call.values[0] as DBusInt32).value;
        return DBusMethodSuccessResponse([
          DBusUint32(_revision),
          _layout(parent, withChildren: true),
        ]);
      case 'GetGroupProperties':
        final ids = (call.values[0] as DBusArray).children.map(
          (id) => (id as DBusInt32).value,
        );
        return DBusMethodSuccessResponse([
          DBusArray(DBusSignature('(ia{sv})'), [
            for (final id in ids)
              if (id >= 0 && id <= _entries.length)
                DBusStruct([
                  DBusInt32(id),
                  DBusDict.stringVariant(_propertiesOf(id)),
                ]),
          ]),
        ]);
      case 'GetProperty':
        final id = (call.values[0] as DBusInt32).value;
        final name = (call.values[1] as DBusString).value;
        return switch (id >= 0 && id <= _entries.length
            ? _propertiesOf(id)[name]
            : null) {
          final value? => DBusMethodSuccessResponse([DBusVariant(value)]),
          null => DBusMethodErrorResponse.invalidArgs(),
        };
      case 'Event':
        _choose(
          (call.values[0] as DBusInt32).value,
          (call.values[1] as DBusString).value,
        );
        return DBusMethodSuccessResponse();
      case 'EventGroup':
        for (final event in (call.values[0] as DBusArray).children) {
          if ((event as DBusStruct).children case [
            DBusInt32(value: final id),
            DBusString(value: final kind),
            ...,
          ]) {
            _choose(id, kind);
          }
        }
        return DBusMethodSuccessResponse([DBusArray.int32(const [])]);
      case 'AboutToShow':
        return DBusMethodSuccessResponse([const DBusBoolean(false)]);
      case 'AboutToShowGroup':
        return DBusMethodSuccessResponse([
          DBusArray.int32(const []),
          DBusArray.int32(const []),
        ]);
    }
    return DBusMethodErrorResponse.unknownMethod();
  }

  void _choose(int id, String kind) {
    if (kind == 'clicked' && id >= 1 && id <= _entries.length) {
      final entry = _entries[id - 1];
      if (entry.enabled) {
        chosen.add(entry.key);
      }
    }
  }
}

final _noPixmaps = DBusArray(DBusSignature('(iiay)'));

/// The timer's icon at 24 and 48 pixels: Lucide's timer, white on nothing,
/// for the dark top bar; drawn here, since a snap's icons are out of the
/// shell's reach.
final _pixmaps = DBusArray(DBusSignature('(iiay)'), [
  for (final size in [24, 48])
    DBusStruct([
      DBusInt32(size),
      DBusInt32(size),
      DBusArray.byte(timerIcon(size)),
    ]),
]);

/// Lucide's timer icon at [size] pixels square, as ARGB32 in network byte
/// order: a circle of radius 8 around (12, 14), a hand to (15, 11) and a
/// button from (10, 2) to (14, 2), all 2 wide with round ends, on a 24 grid.
Uint8List timerIcon(int size) {
  final scale = size / 24;
  const samples = 4;
  double segment(
    double x,
    double y,
    double ax,
    double ay,
    double bx,
    double by,
  ) {
    final dx = bx - ax;
    final dy = by - ay;
    final t = (((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)).clamp(
      0.0,
      1.0,
    );
    return math.sqrt(
      math.pow(x - ax - t * dx, 2) + math.pow(y - ay - t * dy, 2),
    );
  }

  bool inked(double x, double y) =>
      (math.sqrt(math.pow(x - 12, 2) + math.pow(y - 14, 2)) - 8).abs() <= 1 ||
      segment(x, y, 12, 14, 15, 11) <= 1 ||
      segment(x, y, 10, 2, 14, 2) <= 1;

  final pixels = Uint8List(size * size * 4);
  for (var row = 0; row < size; row++) {
    for (var column = 0; column < size; column++) {
      var covered = 0;
      for (var sy = 0; sy < samples; sy++) {
        for (var sx = 0; sx < samples; sx++) {
          if (inked(
            (column + (sx + 0.5) / samples) / scale,
            (row + (sy + 0.5) / samples) / scale,
          )) {
            covered++;
          }
        }
      }
      final at = (row * size + column) * 4;
      pixels
        ..[at] = (255 * covered / (samples * samples)).round()
        ..[at + 1] = 255
        ..[at + 2] = 255
        ..[at + 3] = 255;
    }
  }
  return pixels;
}
