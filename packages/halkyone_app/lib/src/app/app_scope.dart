import 'package:flutter/widgets.dart';
import 'package:halkyone_app/src/agent/data/agent_repository.dart';
import 'package:halkyone_app/src/assistant/data/assistant_repository.dart';
import 'package:halkyone_app/src/auth/data/auth_repository.dart';
import 'package:halkyone_app/src/auth/model/auth_status.dart';
import 'package:halkyone_app/src/files/file_picker.dart';
import 'package:halkyone_app/src/files/file_saver.dart';
import 'package:halkyone_app/src/keeping/sign_in_keeping.dart';
import 'package:halkyone_app/src/operator/data/instance_operator_repository.dart';
import 'package:halkyone_app/src/password/data/password_repository.dart';
import 'package:halkyone_app/src/profile/data/public_profile_repository.dart';

/// What can be closed once it is no longer needed: an app's dependencies on
/// an instance, or a person's.
abstract interface class Disposable() {
  /// Closes it; nothing of it is used afterwards.
  Future<void> dispose();
}

/// What this package needs of an app's dependencies on one instance (its
/// composition root), which `InstanceGate` opens for the instance in use and
/// [AppScope] hands down. An app's own class implements it beside its
/// features' repositories.
abstract interface class AppDependencies<P extends Disposable>()
    implements Disposable {
  /// The instance's name as people know it (its host), for messages about
  /// it.
  String get serverName;

  /// Who is signed in, and signing in and out.
  AuthRepository get auth;

  /// Signing in with a password and TOTP, signing up, getting back in, and
  /// what keeps an account (ADR 0017).
  PasswordRepository get passwords;

  /// What the instance's operators do there (Halkyon's ADR 0021,
  /// D21 to D24): the accounts that wait, approved or refused, accounts
  /// suspended, and who operates; refused to anyone else.
  InstanceOperatorRepository get instanceOperators;

  /// The assistants the operator granted the signed-in person, agreeing to
  /// them, their use, and asking them or the person's own (Halkyon's
  /// ADR 0021, step 2).
  AssistantRepository get assistants;

  /// The signed-in person's agents (Halkyon's ADR 0044, D6, D45): accounts
  /// of theirs that programs sign in to with a token, made and taken back
  /// in the Profile.
  AgentRepository get agents;

  /// Granting assistants, with their limits and everyone's use, as the
  /// instance's operators do (ADR 0021, points 2, 6 and 8); refused to
  /// anyone else.
  AssistantOperatorRepository get assistantOperators;

  /// Keeps a file the app made where the person chooses (a recovery phrase,
  /// recovery codes, an app's exports).
  FileSaver get fileSaver;

  /// Whether the person stays signed in once the app is closed: on a
  /// device always, in the browser as they choose (Halkyon's ADR 0046,
  /// D12, D14).
  SignInKeeping get keeping;

  /// Lets the person pick a file of the device (a profile's picture, an
  /// app's imports).
  FilePicker get files;

  /// People's public profiles on the instance, the signed-in person's own
  /// among them: one for every Halkyon app, kept by halkyone_base's register
  /// (ADR 0016; one Profile for every app, decided 2026-11-02).
  PublicProfileRepository get profiles;

  /// Where the source of what the instance runs is, as it names it (its
  /// basics, halkyone_base's): both licences require offering it to the
  /// people who use the instance, which About does (`showAppAbout`).
  Future<String> sourceCodeUrl();

  /// Opens the dependencies of [person], once the previous person's have
  /// closed; `PersonScope` disposes them when the person goes.
  Future<P> openPerson(SignedIn person);
}

/// Hands an app's [dependencies] on the instance in use down the widget
/// tree; `InstanceGate` puts it above the app.
class const AppScope({
  /// The app's dependencies.
  required final AppDependencies<Disposable> dependencies,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The dependencies above [context], as the app's own type [D]
  /// (`AppScope.of<Dependencies>(context)`), or as [AppDependencies] where
  /// that is all that is needed.
  ///
  /// Doesn't register [context] for rebuilds: the dependencies of one app run
  /// never change.
  static D of<D extends AppDependencies<Disposable>>(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope above this widget.');
    return scope!.dependencies as D;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      dependencies != oldWidget.dependencies;
}
