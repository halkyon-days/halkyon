import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/android_pomodoro_platform.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/linux_pomodoro_platform.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_platform.dart';

/// The platform side of the Pomodoro timer for the platform the app runs
/// on, keeping what it must in [supportFolder]; none where there is none
/// yet (Windows, macOS, iOS).
PomodoroPlatform pomodoroPlatform(String supportFolder) =>
    switch (Platform.operatingSystem) {
      'android' => AndroidPomodoroPlatform(),
      'linux' => LinuxPomodoroPlatform(
        DBusClient.session(),
        Directory(supportFolder),
      ),
      _ => const NoPomodoroPlatform(),
    };
