import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/page_reminders.dart';
import 'package:web/web.dart' as web;

/// [PageNotifications] on the browser's Notification API (Halkyon's ADR
/// 0046, D6); compiled for the web alone.
final class const BrowserNotifications() implements PageNotifications {
  /// Whether the browser has notifications at all.
  static bool get supported => web.window.has('Notification');

  @override
  bool get allowed => supported && web.Notification.permission == 'granted';

  @override
  Future<bool> ask() async {
    if (!supported) {
      return false;
    }
    final answer = await web.Notification.requestPermission().toDart;
    return answer.toDart == 'granted';
  }

  @override
  void show(String title, {required String body, required String tag}) =>
      web.Notification(
        title,
        web.NotificationOptions(
          body: body,
          tag: tag,
          icon: 'icons/Icon-192.png',
        ),
      );
}
