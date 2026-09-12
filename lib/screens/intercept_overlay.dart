import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../theme/xakame_theme.dart';
import '../widgets/shared_widgets.dart';

/// Strict Mode overlay – discourages bypassing app blocks.
class InterceptOverlay extends StatefulWidget {
  const InterceptOverlay({super.key});

  @override
  State<InterceptOverlay> createState() => _InterceptOverlayState();
}

class _InterceptOverlayState extends State<InterceptOverlay>
    with SingleTickerProviderStateMixin {
  bool _showStrictChallenge = false;
  final TextEditingController _unlockController = TextEditingController();
  final String _strictPhrase = "Waan aqbalay inaan waqtigayga lumiyo";
  late AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _unlockController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _verifyUnlock() {
    if (_unlockController.text.trim() == _strictPhrase) {
      Navigator.pop(context);
    } else {
      HapticFeedback.heavyImpact();
      _shakeController.forward(from: 0);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('KHALAD: Qor farriinta sida ay tahay!'),
          backgroundColor: XakameTheme.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 60),
                // Animated lock icon
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.5, end: 1.0),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.elasticOut,
                  builder: (context, value, child) {
                    return Transform.scale(scale: value, child: child);
                  },
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: XakameTheme.amber.withValues(alpha: 0.15),
                      border: Border.all(
                        color: XakameTheme.amber.withValues(alpha: 0.4),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      color: XakameTheme.amber,
                      size: 36,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  '${provider.userName}, waxa kaaga fiican inaad ${provider.goal} ku noqoto!',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Baraha bulshadu meelna uma socdaan. Dib ugu noqo hadafkaagii aad maanta u qorshaysatay noloshaada.',
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.white70,
                    height: 1.6,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                if (!_showStrictChallenge) ...[
                  AnimatedPrimaryButton(
                    text: 'Ku Noqo Hawshaadii',
                    icon: Icons.arrow_back_rounded,
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(height: 24),
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _showStrictChallenge = true),
                    icon: const Icon(
                      Icons.warning_rounded,
                      color: XakameTheme.red,
                      size: 16,
                    ),
                    label: const Text(
                      'Runtii waan rabaa inaan galo',
                      style: TextStyle(
                        color: XakameTheme.red,
                        decoration: TextDecoration.underline,
                        decorationColor: XakameTheme.red,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ] else ...[
                  AnimatedBuilder(
                    animation: _shakeController,
                    builder: (context, child) {
                      final shake = _shakeController.isAnimating
                          ? ((_shakeController.value * 4 * 3.14159265).clamp(
                                  -1.0,
                                  1.0,
                                )) *
                                8.0
                          : 0.0;
                      return Transform.translate(
                        offset: Offset(shake, 0),
                        child: child,
                      );
                    },
                    child: GlassCard(
                      borderColor: XakameTheme.red.withValues(alpha: 0.5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: XakameTheme.red,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Si aad u furto, qor weedhan sida ay tahay:',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: XakameTheme.bg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '"$_strictPhrase"',
                              style: const TextStyle(
                                color: XakameTheme.amber,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _unlockController,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: XakameTheme.bg,
                              hintText: 'Kudhufo halkan si aad u qorto...',
                              hintStyle: const TextStyle(color: Colors.white24),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          AnimatedPrimaryButton(
                            text: 'Caddee oo Fur',
                            color: XakameTheme.red,
                            icon: Icons.lock_open_rounded,
                            onPressed: _verifyUnlock,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _showStrictChallenge = false),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white54,
                      size: 16,
                    ),
                    label: const Text(
                      'Maya, dib u noqo',
                      style: TextStyle(color: Colors.white54, fontSize: 13),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
