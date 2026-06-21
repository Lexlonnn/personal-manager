import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/services/encryption_service.dart';
import 'core/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait mode
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style for dark theme
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF181C24),
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  // Initialize notification service
  await NotificationService.instance.initialize();
  
  // Initialize encryption service
  await EncryptionService.instance.initialize();

  // Check onboarding status
  final prefs = await SharedPreferences.getInstance();
  final showOnboarding = !(prefs.getBool('lexlonnn_onboarding_complete') ?? false);

  runApp(
    ProviderScope(
      child: LexlonnnApp(showOnboarding: showOnboarding),
    ),
  );
}
