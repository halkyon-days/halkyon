import 'package:halkyone_base_server/src/files/file_store.dart';
import 'package:halkyone_base_server/src/register/accounts_mode.dart';
import 'package:halkyone_base_server/src/shared_space/space_grants.dart';
import 'package:serverpod/serverpod.dart';

/// What a host deletes of a person who goes, besides what halkyone_base
/// deletes itself (`deletePerson`): their data in the host's own tables, such
/// as their spaces, files and what they published. It runs inside the
/// deletion's [transaction], after the person's sessions ended and before
/// their identities and the person go, so a failure leaves everything as it
/// was. What has to wait until the deletion holds (files outside the
/// database, say) it returns, to run once the transaction is committed.
typedef PersonDataDeletion = Future<AfterDeletion?> Function(
  Session session,
  UuidValue authUserId,
  Transaction transaction,
);

/// What a [PersonDataDeletion] does once the deletion is committed.
typedef AfterDeletion = Future<void> Function();

/// What a person's profile page says of the app at its foot (`english`,
/// `german`), and where it links (`link`): whole sentences, since a language
/// may want another case of the app's description ("Auf Halkyon Learn, einer
/// Lern-App …").
typedef ProfilePageNote = ({String english, String german, Uri link});

/// A point the instance's privacy page makes of the app's own data (Halkyon
/// Halkyon's ADR 0021, D39), in English and German: a few sentences, plain
/// text.
typedef PrivacyPagePoint = ({String english, String german});

/// The app's Android releases: their application ID, the SHA-256 of the
/// certificate they are signed with, as keytool prints it (each
/// `release.dart`'s `certificateFile`), and whether the app opens links of
/// its instance (`android:autoVerify`). They may use the instance's passkeys
/// (ADR 0077, D10).
typedef AndroidApp = ({
  String package,
  String certificateSha256,
  bool opensLinks,
});

/// How a host, the server of a Halkyon app, sets halkyone_base up: once, on its
/// pod, before the pod starts ([configure]).
final class HalkyonBase {
  HalkyonBase({
    required this.app,
    required this.appName,
    required this.upstreamSourceCodeUrl,
    required this.minimumAppBuild,
    this.deletePersonData = const [],
    this.profilePageNote,
    this.privacyPagePoints = const [],
    this.accounts = const HoldsRegister(),
    this.files,
    this.spaces,
    this.androidApp,
  });

  /// Which app this server serves, as its apps know it (`learn` for Halkyon
  /// Learn): an instance names it in its basics, so an app recognises its own
  /// instances and refuses another app's. Never change it once apps use it.
  final String app;

  /// The app's name as people know it, such as "Halkyon Learn": sign-in
  /// mails name it in their subject and text, and as their sender.
  final String appName;

  /// Where the project publishes the source of what the host runs, which the
  /// instance names unless its operator sets `SOURCE_URL` (`sourceCodeUrl`).
  final String upstreamSourceCodeUrl;

  /// The oldest build of the app this server still works with: the number
  /// after `+` in the app's version. Older apps stop and ask to be updated.
  /// Published apps can't be made to update, so raise it in the commit that
  /// breaks older ones, to the build of the first app that works again.
  final int minimumAppBuild;

  /// What the host deletes of a person who goes, in this order (see
  /// [PersonDataDeletion]); pruning goes through the same deletion.
  final List<PersonDataDeletion> deletePersonData;

  /// What people's profile pages say of the app at their foot; null for
  /// nothing.
  final ProfilePageNote? profilePageNote;

  /// What the instance's privacy page says of the app's own data, after
  /// what the module keeps.
  final List<PrivacyPagePoint> privacyPagePoints;

  /// How this server takes part in the instance's accounts (ADR 0016): the
  /// register (the default, also for an instance of one service) or one of
  /// its members; a host reads it from the operator's environment
  /// (`AccountsMode.fromEnvironment`).
  final AccountsMode accounts;

  /// People's files, where the host keeps them (ADR 0043): which of its
  /// rows name them and what it takes; none where null, and the `files`
  /// endpoint refuses.
  final FileStore? files;

  /// The host's sync engine, for the spaces people share (ADR 0044, D15);
  /// none where null, and the `sharedSpace` endpoint refuses.
  final SpaceGrants? spaces;

  /// The app's Android releases; null for an app without any, whose passkeys
  /// then answer in browsers alone.
  final AndroidApp? androidApp;

  /// Sets [pod] up with [base]. Call it before the pod starts; calling it
  /// again replaces the configuration (tests do).
  static void configure(Serverpod pod, HalkyonBase base) => _ofPod[pod] = base;

  /// How [pod] was set up; null when [configure] wasn't called for it.
  static HalkyonBase? maybeOf(Serverpod pod) => _ofPod[pod];

  /// How [pod] was set up; throws when [configure] wasn't called for it.
  static HalkyonBase of(Serverpod pod) =>
      _ofPod[pod] ??
      (throw StateError(
        'halkyone_base is not configured: call HalkyonBase.configure(pod, …) '
        'before the pod starts.',
      ));

  static final _ofPod = Expando<HalkyonBase>('halkyone_base');
}
