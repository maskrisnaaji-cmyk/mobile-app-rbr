import 'dart:ui';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:mobile_app/core/services/user_session.dart';
import 'package:mobile_app/features/auth/views/welcome_view.dart';
import 'package:mobile_app/features/home/views/main_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: 'AIzaSyAAKm2qOGk_rOL99mAjdfOlejWg7GPk-1w',
          appId: '1:168887649734:android:a0f18c003324c05dbf1ec7',
          messagingSenderId: '168887649734',
          projectId: 'rumah-budaya-ratna-8a624',
          storageBucket: 'rumah-budaya-ratna-8a624.firebasestorage.app',
          authDomain: 'rumah-budaya-ratna-8a624.firebaseapp.com',
        ),
      );
    } catch (e) {
      debugPrint('[Firebase Web] Init error: $e');
    }
  } else {
    await Firebase.initializeApp();
  }
  runApp(const MyApp());

  // ── Global Error Handling (Mencegah Force Close) ────────────
  FlutterError.onError = (FlutterErrorDetails details) {
    debugPrint('[Flutter Error] ${details.exceptionAsString()}');
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('[Platform Error] $error');
    if (kDebugMode) {
      debugPrint('[Platform Stack] $stack');
    }
    return true; // Menandakan error telah ditangani agar app tidak crash
  };
  // ────────────────────────────────────────────────────────────

  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint('[dotenv] Load notice: $e');
  }
  await UserSession.instance.init();
  final isLoggedIn = UserSession.instance.isLoggedIn;
  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;

  const MyApp({super.key, this.isLoggedIn = false});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rumah Budaya Ratna',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6B1D1B)),
        useMaterial3: true,
      ),
      home: isLoggedIn ? const MainScreen() : const WelcomeView(),
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth > 450) {
              final mediaQuery = MediaQuery.of(context);
              return ColoredBox(
                color: const Color(0xFF121212),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 430),
                    child: ClipRect(
                      child: MediaQuery(
                        data: mediaQuery.copyWith(
                          size: Size(430, mediaQuery.size.height),
                        ),
                        child: child ?? const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              );
            }
            return child ?? const SizedBox.shrink();
          },
        );
      },
    );
  }
}
