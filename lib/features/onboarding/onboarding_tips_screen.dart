import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingTipsScreen extends StatefulWidget {
  const OnboardingTipsScreen({super.key});
  @override
  State<OnboardingTipsScreen> createState() => _OnboardingTipsScreenState();
}

class _OnboardingTipsScreenState extends State<OnboardingTipsScreen> {
  final PageController _controller = PageController();
  int _page = 0;
  final List<_OnboardingTip> _tips = [
    _OnboardingTip(
      title: 'Preserve Your Memories',
      description:
          'Record stories, voice notes, and photos to keep your legacy alive.',
      icon: Icons.auto_stories,
    ),
    _OnboardingTip(
      title: 'Build Your Family Tree',
      description:
          'Connect memories to family members and visualize your heritage.',
      icon: Icons.family_restroom,
    ),
    _OnboardingTip(
      title: 'Train Your Digital Self',
      description:
          'Let AI learn your style so future generations can chat with your digital persona.',
      icon: Icons.smart_toy,
    ),
    _OnboardingTip(
      title: 'Your Vault is Private',
      description:
          'All your memories are encrypted and secure, just for you and your family.',
      icon: Icons.lock,
    ),
  ];

  Future<void> _completeOnboarding() async {
    HapticFeedback.mediumImpact();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_seen', true);
    if (mounted) {
      Navigator.pushReplacementNamed(context, '/auth');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                itemCount: _tips.length,
                itemBuilder: (context, i) {
                  final tip = _tips[i];
                  return Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(tip.icon, size: 80, color: Colors.deepPurple),
                        const SizedBox(height: 32),
                        Text(
                          tip.title,
                          style: Theme.of(context).textTheme.headlineMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          tip.description,
                          style: Theme.of(context).textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _tips.length,
                (i) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == _page
                        ? Colors.deepPurple
                        : Colors.deepPurple.shade100,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: ElevatedButton(
                onPressed: _completeOnboarding,
                child: Text(_page == _tips.length - 1 ? 'Get Started' : 'Skip'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _OnboardingTip {
  final String title;
  final String description;
  final IconData icon;
  _OnboardingTip({
    required this.title,
    required this.description,
    required this.icon,
  });
}
