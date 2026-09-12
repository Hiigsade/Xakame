import 'package:flutter/material.dart';

import '../theme/xakame_theme.dart';
import '../widgets/shared_widgets.dart';
import 'reality_check_screen.dart';

/// Screen 1: Usage Assessment – user estimates daily screen time.
class UsageAssessmentScreen extends StatefulWidget {
  final String userName;
  const UsageAssessmentScreen({super.key, required this.userName});

  @override
  State<UsageAssessmentScreen> createState() => _UsageAssessmentScreenState();
}

class _UsageAssessmentScreenState extends State<UsageAssessmentScreen> {
  double hours = 5;

  Color _getUsageColor() {
    if (hours <= 2) return XakameTheme.green;
    if (hours <= 5) return XakameTheme.amber;
    return XakameTheme.red;
  }

  String _getUsageLabel() {
    if (hours <= 2) return 'Fiican! 👏';
    if (hours <= 5) return 'Dhexdhexaad 🤔';
    return 'Aad u badan! 😰';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: XakameTheme.darkGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 40),
                const Icon(
                  Icons.access_time_rounded,
                  color: XakameTheme.amber,
                  size: 48,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Waqtigu Waa Noloshaada',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Maalintii imisa saacadood ayaad ku qaadataa moobilka?',
                  style: TextStyle(fontSize: 15, color: Colors.white70),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                // Big number
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: hours),
                  duration: const Duration(milliseconds: 300),
                  builder: (context, val, _) {
                    return Text(
                      '${val.toInt()}',
                      style: TextStyle(
                        fontSize: 80,
                        fontWeight: FontWeight.w900,
                        color: _getUsageColor(),
                        height: 1,
                      ),
                      textAlign: TextAlign.center,
                    );
                  },
                ),
                Text(
                  'Saacadood',
                  style: TextStyle(
                    fontSize: 18,
                    color: _getUsageColor().withValues(alpha: 0.8),
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _getUsageLabel(),
                  style: const TextStyle(fontSize: 16, color: Colors.white54),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: _getUsageColor(),
                    thumbColor: _getUsageColor(),
                    overlayColor: _getUsageColor().withValues(alpha: 0.15),
                    trackHeight: 6,
                  ),
                  child: Slider(
                    value: hours,
                    min: 1,
                    max: 12,
                    divisions: 11,
                    onChanged: (val) => setState(() => hours = val),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text(
                      '1 saac',
                      style: TextStyle(color: Colors.white38, fontSize: 12),
                    ),
                    Text(
                      '12 saac',
                      style: TextStyle(color: Colors.white38, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 48),
                AnimatedPrimaryButton(
                  text: 'Xisaabi Saamaynta Mustaqbalka',
                  icon: Icons.calculate_rounded,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RealityCheckScreen(
                        hoursPerDay: hours.toInt(),
                        userName: widget.userName,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
