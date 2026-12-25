import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NavigationReminderService {
  NavigationReminderService._();

  static const int _reminderNotificationId = 8801;
  static const String _channelId = 'navigation_reminder_channel';
  static const String _channelName = 'Pengingat Navigasi';
  static const String _channelDesc =
      'Pengingat untuk menyelesaikan sesi navigasi saat menjauh dari gunung';

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _channelCreated = false;

  static Future<void> _ensureChannel() async {
    if (_channelCreated) return;
    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidImpl != null) {
      const channel = AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDesc,
        importance: Importance.high,
        enableVibration: true,
        playSound: true,
      );
      await androidImpl.createNotificationChannel(channel);
    }
    _channelCreated = true;
  }

  static Future<void> showFarFromMountainReminder({
    required String mountainName,
  }) async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return;
    try {
      await _ensureChannel();
      const androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        icon: 'ic_notification',
        importance: Importance.high,
        priority: Priority.high,
        autoCancel: true,
        onlyAlertOnce: true,
      );
      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      );
      await _plugin.show(
        id: _reminderNotificationId,
        title: 'Sesi navigasi masih aktif',
        body:
            'Kamu sudah menjauh dari $mountainName. Klik untuk membuka dan mengakhiri sesi.',
        notificationDetails: const NotificationDetails(
          android: androidDetails,
          iOS: darwinDetails,
        ),
      );
    } catch (e) {
      debugPrint('NavigationReminderService show error: $e');
    }
  }

  static Future<void> cancelReminder() async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return;
    try {
      await _plugin.cancel(id: _reminderNotificationId);
    } catch (e) {
      debugPrint('NavigationReminderService cancel error: $e');
    }
  }
}
