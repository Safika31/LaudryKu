import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: android));

    await _plugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  static Future<void> tampil(int id, String judul, String isi) async {
    const detail = NotificationDetails(
      android: AndroidNotificationDetails(
        'laundry_channel',
        'Status Laundry',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    await _plugin.show(id, judul, isi, detail);
  }
}
