import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_tabs.dart';

/// Keeps the studysets' tabs in memory.
class MemoryStudysetTabStore([Map<String, String> initial = const {}])
    implements StudysetTabStore {
  var _tabs = initial;

  /// What is kept now.
  Map<String, String> get kept => _tabs;

  @override
  Future<Map<String, String>> read() async => _tabs;

  @override
  Future<void> write(Map<String, String> tabs) async => _tabs = tabs;
}
