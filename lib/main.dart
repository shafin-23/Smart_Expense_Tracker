import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'services/firebase_bootstrap.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase (automatically activates once `flutterfire configure` is run).
  await FirebaseBootstrap.initialize();

  // Initialize local notifications (safe across Android, Windows, and Web).
  await NotificationService.initialize();

  // Restore saved daily reminder preference.
  final prefs = await SharedPreferences.getInstance();
  final notificationsEnabled = prefs.getBool('notifications_enabled') ?? false;
  if (notificationsEnabled) {
    await NotificationService.enableNotifications();
  }

  runApp(
    const ProviderScope(
      child: SmartExpenseApp(),
    ),
  );
}
