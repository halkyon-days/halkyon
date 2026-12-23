import 'package:halkyone_app/browser.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/app/start/myrmex_root.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/data/calendar_feeds.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/browser_notifications.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/page_reminders.dart';
import 'package:material_ui/material_ui.dart';

/// The app in a browser (Halkyon's ADR 0046, D10, D16): on the instance
/// whose subdomain serves the page, [builtIn] while developing elsewhere,
/// with no other to choose; its parts in the browser's storage.
Future<Widget> startMyrmex({required Instance builtIn}) async {
  final instance = Instance.servingPage(Uri.base, built: builtIn);
  final home = await openBrowserAppHome(appName: 'myrmex', instance: instance);
  final device = await MyrmexDevice.create(
    home: home,
    // Shown by the page while it is open in a tab (D6).
    reminders: PageReminders(const BrowserNotifications()),
    // Each step in a crypto worker of its own, with sodium.js (D17).
    accountCrypto: TaskAccountCrypto(cryptoWorker),
    // What the browser shows in a tab, anything else downloaded (D6).
    opener: BrowserFileOpener(PlatformFileSaver()),
    // A page may not read calendar servers, which allow no other site
    // (D6): linked calendars show in the apps alone.
    calendarFeeds: const NoCalendarFeeds(),
    // Whether the browser keeps the rows, which Settings › Sync says (D5).
    storage: home.storage,
    inBrowser: true,
  );
  return await myrmexRoot(
    device: device,
    choice: InstanceChoice.only(instance),
    // The app's documents in this browser: it ran here before.
    usedBefore: await home.shelf.document('look.json').read() != null,
  );
}

/// No push wakes the app in a browser (Halkyon's ADR 0054, D3).
Future<void> syncMyrmexAfterPush({required Instance builtIn}) async {}
