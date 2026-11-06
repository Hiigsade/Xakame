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
      backgroundColor: XakameTheme.bg,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: XakameTheme.darkGradient),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 40),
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
                      child: const Center(
                        child: _WavingHandIcon(color: XakameTheme.bg, size: 48),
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
                    'Barnaamijka kaa caawinaya inaad xakamayso\nisticmaalka teleefanka',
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
                          'Geli Magacaaga?',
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
                            hintText: 'Qor magacaaga...',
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
                    text: 'Sii soco',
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

/// A natural waving hand animation widget that rotates rhythmically around the wrist pivot.
class _WavingHandIcon extends StatefulWidget {
  final double size;
  final Color color;

  const _WavingHandIcon({required this.size, required this.color});

  @override
  State<_WavingHandIcon> createState() => _WavingHandIconState();
}

class _WavingHandIconState extends State<_WavingHandIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _waveAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    // Sequence of rotation angles simulating a real hand wave:
    // tilt left -> tilt right -> tilt left -> tilt right -> settle
    _waveAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.0,
          end: -0.28,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 15,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: -0.28,
          end: 0.28,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.28,
          end: -0.22,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: -0.22,
          end: 0.15,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.15,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 15,
      ),
    ]).animate(_controller);

    _runWaveLoop();
  }

  void _runWaveLoop() async {
    while (mounted) {
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) break;
      await _controller.forward(from: 0.0);
      if (!mounted) break;
      await Future.delayed(const Duration(milliseconds: 1400));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _waveAnimation,
      builder: (context, child) {
        return Transform.rotate(
          angle: _waveAnimation.value,
          alignment: Alignment.bottomRight,
          child: child,
        );
      },
      child: Icon(
        Icons.waving_hand_rounded,
        color: widget.color,
        size: widget.size,
      ),
    );
  }
}
