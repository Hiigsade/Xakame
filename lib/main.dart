import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'providers/app_provider.dart';
import 'screens/home_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/notification_service.dart';
import 'services/supabase_service.dart';
import 'services/storage_service.dart';
import 'services/blocker_service.dart';
import 'theme/xakame_theme.dart';

final GlobalKey<NavigatorState> globalNavigatorKey =
    GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock orientation to portrait
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: XakameTheme.surface,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Initialize services
  final storageService = StorageService();
  await storageService.init();
  await NotificationService().init();
  await SupabaseService().init();

  runApp(XakameApp(storage: storageService));
}

class XakameApp extends StatelessWidget {
  final StorageService storage;
  const XakameApp({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) {
        final provider = AppProvider(storage);
        if (storage.onboardingComplete) {
          BlockerService.initialize();
          BlockerService.startMonitoring(provider);
        }
        return provider;
      },
      child: MaterialApp(
        navigatorKey: globalNavigatorKey,
        title: 'Xakame - Focus & Digital Wellbeing',
        debugShowCheckedModeBanner: false,
        theme: XakameTheme.theme,
        home: storage.onboardingComplete
            ? const HomeScreen()
            : const WelcomeScreen(),
      ),
    );
  }
}
