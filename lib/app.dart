import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/onboarding_tips_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/home/home_screen.dart';
import 'features/auth/auth_gate.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/auth');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/app_icon.png', width: 120, height: 120),
            const SizedBox(height: 32),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

class LifePrintApp extends StatelessWidget {
  const LifePrintApp({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return MaterialApp(
            title: 'LifePrint',
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.system,
            onGenerateRoute: (settings) {
              return MaterialPageRoute(builder: (_) => const SplashScreen());
            },
          );
        }
        if (snapshot.hasError) {
          print('Firebase init error: \\${snapshot.error}');
          return MaterialApp(
            home: Scaffold(
              body: Center(
                child: Text('Firebase init error: \\${snapshot.error}'),
              ),
            ),
          );
        }
        print('MaterialApp building.');
        return MaterialApp(
          title: 'LifePrint',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.system,
          debugShowCheckedModeBanner: false,
          onGenerateRoute: (settings) {
            print('onGenerateRoute: \\${settings.name}');
            if (settings.name == '/' || settings.name == '/splash') {
              return MaterialPageRoute(builder: (_) => const SplashScreen());
            }
            if (settings.name == '/auth') {
              return MaterialPageRoute(builder: (_) => const AuthGate());
            }
            if (settings.name == '/onboarding_tips') {
              return MaterialPageRoute(
                builder: (_) => const OnboardingTipsScreen(),
              );
            }
            if (settings.name == '/onboarding') {
              return MaterialPageRoute(builder: (_) => OnboardingScreen());
            }
            if (settings.name == '/home') {
              return MaterialPageRoute(builder: (_) => const HomeScreen());
            }
            // Fallback for any unknown route
            return MaterialPageRoute(
              builder: (_) => const Scaffold(
                body: Center(child: Text('404: Page not found')),
              ),
            );
          },
        );
      },
    );
  }
}
