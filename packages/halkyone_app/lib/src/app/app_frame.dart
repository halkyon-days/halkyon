import 'package:material_ui/material_ui.dart';

/// The device's choices this package's own screens follow while no person's
/// app shows: the theme mode, and the language (null: the system's).
typedef LookSettings = ({ThemeMode themeMode, Locale? locale});

/// What this package's own screens need to know of the app they are part
/// of: its name and look, and the few sentences only it can say. `InstanceGate`
/// hands it down ([AppFrameScope]) to every screen beneath, the person's
/// app included.
final class const AppFrame({
  /// The app's name in the language of the context it is asked in
  /// ("Myrmex", "Taygete"): the window's title, and where this package's texts name the
  /// app.
  required final String Function(BuildContext context) name,

  /// The app's word in its wordmark, under "Halkyon" ("Taygete"), or its
  /// whole name where it has one of its own ([productAlone]: "Myrmex").
  required final String Function(BuildContext context) product,

  /// Whether the wordmark is [product] alone, in the app's colour, without
  /// "Halkyon" above it (Halkyon Days' ADR 0045: Halkyon, Myrmex).
  final bool productAlone = false,

  /// The app's icon, as the first start shows it on the tile of the
  /// instance the build names.
  required final ImageProvider icon,

  /// An instance's address as the address field's hint shows it
  /// (`myrmex.example.org`).
  required final String exampleAddress,

  /// What the first start says under the wordmark: what the instance chosen
  /// keeps of the person's ("Choose the instance to keep your studysets
  /// on.").
  required final String Function(BuildContext context) firstStartSubtitle,

  /// The app's theme in a [Brightness].
  required final ThemeData Function(Brightness brightness) theme,

  /// The app's localizations, this package's
  /// (`HalkyonAppLocalizations.delegate`) and halkyone_ui's among them.
  required final List<LocalizationsDelegate<Object?>> localizationsDelegates,

  /// The languages the app speaks.
  required final List<Locale> supportedLocales,

  /// Picks the app's language from the device's, as its own `MaterialApp`
  /// does.
  final LocaleListResolutionCallback? localeListResolutionCallback,

  /// What shows while the app opens.
  required final Widget launchScreen,
});

/// Hands the [AppFrame] down to every screen beneath it.
class const AppFrameScope({
  /// The app's frame.
  required final AppFrame frame,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The frame above [context].
  static AppFrame of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppFrameScope>();
    assert(scope != null, 'No AppFrameScope above this widget.');
    return scope!.frame;
  }

  @override
  bool updateShouldNotify(AppFrameScope oldWidget) => frame != oldWidget.frame;
}

/// The app's look around a single screen of this package's, while no
/// person's app shows, as [look] says.
class const PlainApp({
  required final LookSettings look,
  required final Widget home,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final frame = AppFrameScope.of(context);
    return MaterialApp(
      onGenerateTitle: frame.name,
      theme: frame.theme(Brightness.light),
      darkTheme: frame.theme(Brightness.dark),
      themeMode: look.themeMode,
      locale: look.locale,
      localeListResolutionCallback: frame.localeListResolutionCallback,
      localizationsDelegates: frame.localizationsDelegates,
      supportedLocales: frame.supportedLocales,
      home: home,
    );
  }
}
