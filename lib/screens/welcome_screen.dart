import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../theme/xakame_theme.dart';
import '../widgets/shared_widgets.dart';
import 'usage_assessment_screen.dart';

/// Screen 0: Welcome / name onboarding.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _nameController = TextEditingController();
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _saveAndContinue() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    final provider = context.read<AppProvider>();
    await provider.storage.setUserName(name);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => UsageAssessmentScreen(userName: name)),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isButtonEnabled = _nameController.text.trim().isNotEmpty;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: XakameTheme.darkGradient),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 80),
                  // Animated Icon
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.elasticOut,
                    builder: (context, value, child) {
                      return Transform.scale(scale: value, child: child);
                    },
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: XakameTheme.amberGradient,
                        boxShadow: [
                          BoxShadow(
                            color: XakameTheme.amber.withValues(alpha: 0.3),
                            blurRadius: 30,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.waving_hand_rounded,
                        color: XakameTheme.bg,
                        size: 48,
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  const Text(
                    'Kusoo dhawoow\nXakame',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1.2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Barnaamijka kuu caawinaya inaad xakamayso\nwaqtiga shaashadda',
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.white.withValues(alpha: 0.6),
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),
                  GlassCard(
                    borderColor: XakameTheme.amber.withValues(alpha: 0.3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Maxaa lagugu magacaabaa?',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _nameController,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Geli magacaaga...',
                            hintStyle: const TextStyle(color: Colors.white38),
                            filled: true,
                            fillColor: XakameTheme.bg,
                            prefixIcon: const Icon(
                              Icons.person_outline,
                              color: XakameTheme.amber,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  AnimatedPrimaryButton(
                    text: 'Sii Wad',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: isButtonEnabled ? _saveAndContinue : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
