import 'package:halkyone_vscode/halkyone_vscode.dart';

/// An editor's window, its answers given beforehand.
class FakeHost({@override final String? vm}) implements EditorHost {
  @override
  String get name => 'VSCodium';

  @override
  bool opensRemotes = true;

  /// Whether dialogs are agreed to.
  bool agrees = true;

  /// What is typed or pasted next.
  String? types;

  /// What is chosen from the next lists.
  final picks = <int?>[];

  final asked = <String>[];
  final said = <String>[];
  final opened = <String>[];
  final listed = <List<({String label, String detail})>>[];
  int left = 0;
  int reloads = 0;
  String? code;

  @override
  Future<void> openVm(String vm) async => opened.add(vm);

  @override
  Future<void> reload() async => reloads++;

  @override
  Future<void> leaveVm() async => left++;

  @override
  Future<void> showPanel() async {}

  @override
  Future<bool> confirm(String title, String says, String button) async {
    asked.add(title);
    return agrees;
  }

  @override
  Future<String?> ask(String prompt) async => types;

  @override
  Future<int?> pick(
    String title,
    List<({String label, String detail})> items,
  ) async {
    listed.add(items);
    return picks.removeAt(0);
  }

  @override
  void say(String text) => said.add(text);

  @override
  Future<void> openWeb(String url) async => opened.add(url);

  @override
  Future<void> showRemoteExtension() async => opened.add('remote');

  @override
  Future<String?> readCode() async => code;

  @override
  Future<void> keepCode(String? code) async => this.code = code;
}
