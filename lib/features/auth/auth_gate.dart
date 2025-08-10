import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../home/home_screen.dart';
import 'login_screen.dart';
import '../onboarding/onboarding_tips_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    Future<bool> _shouldShowOnboarding() async {
      final prefs = await SharedPreferences.getInstance();
      return !(prefs.getBool('onboarding_seen') ?? false);
    }

    return FutureBuilder<bool>(
      future: _shouldShowOnboarding(),
      builder: (context, seenSnap) {
        if (seenSnap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final showOnboarding = seenSnap.data == true;
        if (showOnboarding) {
          return const OnboardingTipsScreen();
        }
        return StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (!snapshot.hasData) {
              return const LoginScreen();
            }
            if (snapshot.data == null) {
              return const Scaffold(
                body: Center(child: Text('Error: User is null')),
              );
            }
            return const HomeScreen();
          },
        );
      },
    );
  }
}
