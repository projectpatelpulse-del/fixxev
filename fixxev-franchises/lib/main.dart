import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fixxev/core/router/app_router.dart';
import 'package:fixxev/core/config/url_strategy.dart';
import 'package:provider/provider.dart';
import 'package:fixxev/core/providers/theme_provider.dart';
import 'package:fixxev/core/providers/auth_provider.dart';
import 'package:sizer/sizer.dart';

import 'package:fixxev/core/services/notification_service.dart';
import 'package:fixxev/core/services/socket_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:fixxev/core/services/firebase_messaging_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase (Requires google-services.json for mobile, config for web)
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint("Firebase initialization error: $e");
  }

  // Initialize Notifications for Socket.IO (Optional if using FCM)
  try {
    await NotificationService.initialize();
  } catch (e) {
    debugPrint("NotificationService initialization error: $e");
  }

  // Configure URL strategy
  configureUrlStrategy();

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => SocketService()),
        Provider(create: (_) => FirebaseMessagingService()),
      ],
      child: const FixxevApp(),
    ),
  );
}

class FixxevApp extends StatelessWidget {
  const FixxevApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return Sizer(
          builder: (context, orientation, deviceType) {
            return MaterialApp.router(
              title: 'FIXXEV',
              debugShowCheckedModeBanner: false,
              theme: themeProvider.themeData,
              routerConfig: AppRouter.router,
            );
          },
        );
      },
    );
  }
}
