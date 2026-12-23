import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';

/// What a level of the server holds, [parentId]'s or at the top ([top]),
/// and the id of what holds it: a level holding one library or folder alone
/// is skipped for what is [within] that (the developer's, 24 Nov 2026), and
/// so on, at most [_deepest] levels.
Future<({String? parentId, List<JellyfinItem> items})> withoutSingles({
  required String? parentId,
  required Future<List<JellyfinItem>> Function() top,
  required Future<List<JellyfinItem>> Function(String parentId) within,
}) async {
  var parent = parentId;
  var items = parent == null ? await top() : await within(parent);
  for (var depth = 0; depth < _deepest; depth++) {
    switch (items) {
      case [
        JellyfinItem(
          :final id,
          kind: JellyfinItemKind.library || JellyfinItemKind.folder,
        ),
      ]:
        parent = id;
        items = await within(id);
      default:
        return (parentId: parent, items: items);
    }
  }
  return (parentId: parent, items: items);
}

/// A server whose folders hold each other never ends the walk otherwise.
const _deepest = 10;
