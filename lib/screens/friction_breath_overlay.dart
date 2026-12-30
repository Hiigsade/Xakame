import 'dart:async';
import 'package:flutter/material.dart';

import '../services/blocker_service.dart';
import '../services/sound_service.dart';
import '../theme/xakame_theme.dart';
import '../widgets/shared_widgets.dart';

/// 15-Second Friction Breath Speedbump to snap out of TikTok / Reel dopamine trance.
class FrictionBreathOverlay extends StatefulWidget {
  final String packageName;
  const FrictionBreathOverlay({super.key, required this.packageName});

  @override
  State<FrictionBreathOverlay> createState() => _FrictionBreathOverlayState();
}

class _FrictionBreathOverlayState extends State<FrictionBreathOverlay>
    with SingleTickerProviderStateMixin {
  int _secondsLeft = 15;
  Timer? _countdownTimer;
  late AnimationController _breathController;
  late Animation<double> _breathScale;
  late Animation<double> _glowScale;

  @override
  void initState() {
    super.initState();

    // 4-second breathing cycle (Inhale 4s, Exhale 4s)
    _breathController =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 3800),
          )
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed ||
                status == AnimationStatus.dismissed) {
              AppSoundService.playSelection();
            }
          })
          ..repeat(reverse: true);

    _breathScale = Tween<double>(begin: 0.88, end: 1.18).animate(
      CurvedAnimation(parent: _breathController, curve: Curves.easeInOutSine),
    );

    _glowScale = Tween<double>(begin: 0.95, end: 1.42).animate(
      CurvedAnimation(parent: _breathController, curve: Curves.easeInOutCubic),
    );

    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft > 1) {
        setState(() => _secondsLeft--);
      } else {
        setState(() => _secondsLeft = 0);
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _breathController.dispose();
    super.dispose();
  }

  String _getBreathPrompt() {
    if (_secondsLeft > 9) return 'Neef fiican qaado';
    if (_secondsLeft > 4) return 'Si tartiib ah u sii daa... 🍃';
    if (_secondsLeft > 0) return 'xusuuso hadafkaaga... ✨';
    return 'Miyaad u baahan tahay inaad sii wadato!?';
  }

  @override
  Widget build(BuildContext context) {
    bool canProceed = _secondsLeft == 0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (context.mounted) {
            Navigator.of(context, rootNavigator: true).pop();
          }
          BlockerService.goToHome();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0D11),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),

                // Title
                const Text(
                  'BARAARUG',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  '10 daqiiqo oo xidhiidh ah ayaad ku jirtay app-kan.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white60,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 40),

                // Multi-layered Ambient Breathing Pulse with Countdown
                Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Outer Ambient Shimmer Ring
                      AnimatedBuilder(
                        animation: _glowScale,
                        builder: (context, _) {
                          return Transform.scale(
                            scale: _glowScale.value,
                            child: Container(
                              width: 220,
                              height: 220,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    XakameTheme.amber.withValues(alpha: 0.22),
                                    Colors.tealAccent.withValues(alpha: 0.08),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      // Middle Breathing Ripple Ring
                      AnimatedBuilder(
                        animation: _breathScale,
                        builder: (context, _) {
                          return Transform.scale(
                            scale: _breathScale.value,
                            child: Container(
                              width: 175,
                              height: 175,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: XakameTheme.amber.withValues(
                                    alpha: 0.35,
                                  ),
                                  width: 1.5,
                                ),
                                gradient: RadialGradient(
                                  colors: [
                                    XakameTheme.amber.withValues(alpha: 0.25),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      // Core Frosted Timer Circle
                      Container(
                        width: 136,
                        height: 136,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF16161E),
                          border: Border.all(
                            color: XakameTheme.amber.withValues(alpha: 0.65),
                            width: 2.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: XakameTheme.amber.withValues(alpha: 0.28),
                              blurRadius: 24,
                              spreadRadius: 3,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$_secondsLeft',
                                style: const TextStyle(
                                  fontSize: 44,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: -1,
                                ),
                              ),
                              const Text(
                                'ilbiriqsi',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white54,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 36),

                // Dynamic Prompt Text
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    _getBreathPrompt(),
                    key: ValueKey(_getBreathPrompt()),
                    style: TextStyle(
                      fontSize: canProceed ? 15 : 16,
                      fontWeight: FontWeight.bold,
                      color: canProceed ? XakameTheme.amber : Colors.white70,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                const Spacer(),

                // Decision Action Buttons
                AnimatedPrimaryButton(
                  text: 'Way Iigu Filan Tahay (Ka Bax)',
                  icon: Icons.check_circle_outline_rounded,
                  onPressed: () {
                    AppSoundService.playClick();
                    if (context.mounted) {
                      Navigator.of(context, rootNavigator: true).pop();
                    }
                    BlockerService.goToHome();
                  },
                ),
                const SizedBox(height: 12),

                OutlinedButton(
                  onPressed: canProceed
                      ? () async {
                          AppSoundService.playClick();
                          await BlockerService.resetFrictionBreath();
                          if (context.mounted) {
                            Navigator.of(context, rootNavigator: true).pop();
                          }
                          await BlockerService.sendToBack(widget.packageName);
                        }
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    disabledForegroundColor: Colors.white24,
                    side: BorderSide(
                      color: canProceed ? Colors.white24 : Colors.transparent,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    canProceed
                        ? 'Sii wado (5 daqiiqo oo keliya)'
                        : 'Fadlan $_secondsLeft ilbiriqsi neefso...',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: canProceed
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
