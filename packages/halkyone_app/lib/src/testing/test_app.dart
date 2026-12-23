import 'package:flutter/foundation.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/agent/data/agent_repository.dart';
import 'package:halkyone_app/src/app/app_frame.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/assistant/data/assistant_repository.dart';
import 'package:halkyone_app/src/auth/data/auth_gateway.dart';
import 'package:halkyone_app/src/auth/data/auth_repository.dart';
import 'package:halkyone_app/src/auth/model/auth_status.dart';
import 'package:halkyone_app/src/keeping/sign_in_keeping.dart';
import 'package:halkyone_app/src/operator/data/instance_operator_repository.dart';
import 'package:halkyone_app/src/password/data/password_repository.dart';
import 'package:halkyone_app/src/profile/data/public_profile_repository.dart';
import 'package:halkyone_app/src/testing/fake_account_crypto.dart';
import 'package:halkyone_app/src/testing/fake_agent_gateway.dart';
import 'package:halkyone_app/src/testing/fake_assistant_gateway.dart';
import 'package:halkyone_app/src/testing/fake_auth_gateway.dart';
import 'package:halkyone_app/src/testing/fake_file_picker.dart';
import 'package:halkyone_app/src/testing/fake_instance_operator_gateway.dart';
import 'package:halkyone_app/src/testing/fake_passkeys.dart';
import 'package:halkyone_app/src/testing/fake_password_gateway.dart';
import 'package:halkyone_app/src/testing/fake_public_profile_gateway.dart';
import 'package:halkyone_app/src/testing/memory_account_key_store.dart';
import 'package:halkyone_app/src/testing/memory_file_saver.dart';
import 'package:halkyone_app/src/testing/memory_sign_in_addresses.dart';
import 'package:halkyone_llm/testing.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A transparent pixel, as an app's icon in tests.
final testIcon = MemoryImage(
  Uint8List.fromList(const [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]),
);

/// The texts a test app speaks: this package's, halkyone_ui's and
/// Material's (from material_ui).
const testLocalizationsDelegates = <LocalizationsDelegate<Object?>>[
  HalkyonAppLocalizations.delegate,
  HalkyonUiLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

/// An app's frame as a test gives it: Halkyon Test, whose people keep
/// notes.
AppFrame testFrame() => AppFrame(
  name: (context) => 'Halkyon Test',
  product: (context) => 'Test',
  icon: testIcon,
  exampleAddress: 'test.example.org',
  firstStartSubtitle: (context) => 'Choose the instance to keep your notes on.',
  theme: appTheme,
  localizationsDelegates: testLocalizationsDelegates,
  supportedLocales: HalkyonAppLocalizations.supportedLocales,
  launchScreen: LaunchScreen(
    emblem: testIcon,
    product: 'Test',
    name: 'Halkyon Test',
  ),
);

/// [home] in an app as a Halkyon app builds one, in [locale], under
/// [frame] ([testFrame] unless given) and, where given, [dependencies].
Widget testApp(
  Widget home, {
  AppFrame? frame,
  AppDependencies<Disposable>? dependencies,
  Locale locale = const Locale('en'),
}) {
  final appFrame = frame ?? testFrame();
  final app = MaterialApp(
    theme: appTheme(Brightness.light),
    locale: locale,
    localizationsDelegates: appFrame.localizationsDelegates,
    supportedLocales: appFrame.supportedLocales,
    home: home,
  );
  return AppFrameScope(
    frame: appFrame,
    child: switch (dependencies) {
      final dependencies? => AppScope(dependencies: dependencies, child: app),
      null => app,
    },
  );
}

/// An app's dependencies on an instance as a test gives them: signing in
/// through [gateway] ([FakeAuthGateway] unless given), the device's
/// addresses in memory, and each person's dependencies a [TestPerson].
class TestAppDependencies({
  /// The instance's name.
  @override final String serverName = 'test.example.org',
  final AuthGateway? gateway,
}) implements AppDependencies<TestPerson> {
  /// The gateway signing in goes through.
  late final AuthGateway authGateway = gateway ?? FakeAuthGateway();

  /// The email addresses remembered.
  final addresses = MemorySignInAddresses();

  @override
  late final AuthRepository auth = AuthRepository(authGateway, addresses);

  /// The instance's password sign-in, without a server.
  late final FakePasswordGateway passwordGateway = FakePasswordGateway(
    authGateway,
  );

  /// The account's cryptography, without libsodium.
  final crypto = FakeAccountCrypto();

  /// The keys kept in the keyring.
  final keys = MemoryAccountKeyStore();

  @override
  late final PasswordRepository passwords = PasswordRepository(
    passwordGateway,
    crypto,
    keys,
    authGateway,
    addresses,
    passkeys: passkeys,
  );

  /// The device's passkeys; none can be made here until a test says so.
  final passkeys = FakePasskeys()..isSupported = false;

  /// What an operator sees of the instance, without a server: the device's
  /// person operates it only where a test says so (`operates`).
  final operatorGateway = FakeInstanceOperatorGateway();

  @override
  late final InstanceOperatorRepository instanceOperators =
      InstanceOperatorRepository(operatorGateway);

  /// The person's agents, without a server: offered, none made yet.
  final agentGateway = FakeAgentGateway();

  @override
  late final AgentRepository agents = AgentRepository(agentGateway);

  /// The assistants the instance offers the device's person, without a
  /// server: none until a test offers some (`offer`).
  final assistantGateway = FakeAssistantGateway();

  /// What a person's own key's provider answers, without the network.
  final llm = FakeLlmClient();

  @override
  late final AssistantRepository assistants = AssistantRepository(
    assistantGateway,
    llm: llm,
  );

  /// The assistants the operator set and granted, without a server.
  final assistantOperatorGateway = FakeAssistantOperatorGateway();

  @override
  late final AssistantOperatorRepository assistantOperators =
      AssistantOperatorRepository(assistantOperatorGateway, operatorGateway);

  @override
  final MemoryFileSaver fileSaver = MemoryFileSaver();

  /// A device's keeping, unless a test offers the browser's choice.
  @override
  SignInKeeping keeping = const DeviceSignInKeeping();

  @override
  final FakeFilePicker files = FakeFilePicker();

  /// The instance's profiles, without a server.
  final FakePublicProfileGateway profileGateway = FakePublicProfileGateway();

  @override
  late final PublicProfileRepository profiles = PublicProfileRepository(
    profileGateway,
    // Drawn as it came: the tests' pictures needn't be images.
    drawAvatar: (picture) async => picture,
  );

  /// Where the instance says its source is.
  String sourceCode = 'https://code.example.org/halkyon';

  /// Thrown by asking where the source is while set.
  Exception? sourceCodeError;

  @override
  Future<String> sourceCodeUrl() async {
    if (sourceCodeError case final error?) {
      throw error;
    }
    return sourceCode;
  }

  /// The people whose dependencies were opened, in order.
  final opened = <TestPerson>[];

  /// Thrown by opening a person's dependencies while set.
  Exception? openingError;

  /// Whether these were disposed.
  bool disposed = false;

  @override
  Future<TestPerson> openPerson(SignedIn person) async {
    if (openingError case final error?) {
      throw error;
    }
    final opening = TestPerson(person);
    opened.add(opening);
    return opening;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await passwords.dispose();
    await instanceOperators.dispose();
    await assistants.dispose();
    await assistantOperators.dispose();
  }
}

/// A person's dependencies as a test gives them: who they are, and whether
/// they were disposed.
class TestPerson(
  /// Whose they are.
  final SignedIn person,
) implements Disposable {
  /// Whether they were disposed.
  bool disposed = false;

  @override
  Future<void> dispose() async => disposed = true;
}
