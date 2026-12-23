import 'package:halkyone_app/src/keeping/sign_in_keeping.dart';

/// The browser's *Keep me signed in* as a test sees it (Halkyon's ADR 0046,
/// D14, D15): offered, and noting each choice.
final class FakeSignInKeeping() implements SignInKeeping {
  /// Whether the session is kept now.
  bool isKept = false;

  /// Each choice made with Settings' switch, in order.
  final choices = <bool>[];

  /// What each sign-in sheet's box handed over, in order (null: taken
  /// back).
  final chosen = <bool?>[];

  /// Where set, what keeping throws, as a browser refusing its storage.
  Exception? failure;

  @override
  bool get offered => true;

  @override
  Future<bool> kept() async => isKept;

  @override
  Future<void> keep({required bool kept}) async {
    choices.add(kept);
    if (failure case final failure?) {
      throw failure;
    }
    isKept = kept;
  }

  @override
  void choose({required bool? kept}) => chosen.add(kept);
}
