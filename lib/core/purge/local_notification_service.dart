import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Notification locale « Nettoyage » (Étape 7.2). Le callback de tap
/// n'est câblé que côté app au premier plan (un isolate d'arrière-plan n'a
/// pas de UI vers laquelle naviguer) — voir app/app.dart.
class LocalNotificationService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  /// Ne demande aucune autorisation : seul l'onboarding le fait, une fois
  /// (voir OnboardingPermissions.requestNotifications).
  Future<void> initialize({void Function()? onNotificationTap}) async {
    const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('ic_stat_vibe');
    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings();

    await _plugin.initialize(
      settings: const InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: (response) => onNotificationTap?.call(),
    );
  }

  Future<void> showOrphanCleanupNotification(int orphanCount) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'storage_cleanup',
      'Nettoyage',
      channelDescription: 'Titres qui ne sont dans aucune de tes playlists',
      importance: Importance.defaultImportance,
    );
    const NotificationDetails details = NotificationDetails(android: androidDetails, iOS: DarwinNotificationDetails());

    await _plugin.show(
      id: 0,
      title: 'Nettoyage',
      body: orphanCleanupText(orphanCount),
      notificationDetails: details,
    );
  }
}

String orphanCleanupText(int count) => count == 1
    ? '1 titre n\'est dans aucune de tes playlists. Touche pour le voir.'
    : '$count titres ne sont dans aucune de tes playlists. Touche pour les voir.';
