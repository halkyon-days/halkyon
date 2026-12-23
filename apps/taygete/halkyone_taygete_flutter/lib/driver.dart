// The app with the Flutter driver extension, through which `flutter_driver`
// navigates it (`flutter run -t lib/driver.dart`); never meant for real use, just
// development.
// ignore: depend_on_referenced_packages
import 'package:flutter_driver/driver_extension.dart';
import 'package:halkyone_taygete_flutter/main.dart' as app;

void main() {
  enableFlutterDriverExtension(
    // Off by default, so the app stays usable by hand; agents typing through
    // the app set it to true.
    enableTextEntryEmulation: false,
  );
  app.main(const []);
}
