import 'package:flutter/material.dart';

import '../theme/xakame_theme.dart';
import '../widgets/shared_widgets.dart';
import 'goal_setting_screen.dart';

/// Screen 2: Reality Check – shows 10-year impact of screen time.
class RealityCheckScreen extends StatelessWidget {
  final int hoursPerDay;
  final int targetGoalHours;
  final String userName;
  const RealityCheckScreen({
    super.key,
    required this.hoursPerDay,
    this.targetGoalHours = 2,
    required this.userName,
  });

  @override
  Widget build(BuildContext context) {
    int totalHours = hoursPerDay * 365 * 10;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: XakameTheme.bg,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: XakameTheme.darkGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                // Warning icon
                const Icon(
                  Icons.warning_amber_rounded,
                  color: XakameTheme.red,
                  size: 56,
                ),
                const SizedBox(height: 20),
                Text(
                  '$userName, ma ogtahay inta saacadood ee kaa lumi doonta 10-ka sano ee soo socda?',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                // Animated counter card
                GlassCard(
                  borderColor: XakameTheme.amber,
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 2000),
                        curve: Curves.easeOutCubic,
                        builder: (context, val, child) {
                          int currentHours = (totalHours * val).toInt();
                          int currentDays = (currentHours / 24).floor();
                          int cYears = (currentDays / 365).floor();
                          int cMonths = ((currentDays % 365) / 30).floor();
                          return Column(
                            children: [
                              Text(
                                '$cYears Sano iyo $cMonths Bilood',
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  color: XakameTheme.amber,
                                  height: 1.2,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${currentHours.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} Saacadood',
                                style: const TextStyle(
                                  fontSize: 18,
                                  color: Colors.white54,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Waqtigaas waxaad ku qaban kartay:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _alternativeRow(
                        Icons.school_rounded,
                        'Kala barasho 2 Shahaado Jaamacadeed',
                      ),
                      _alternativeRow(
                        Icons.menu_book_rounded,
                        'Akhrinta in ka badan 500 oo buug',
                      ),
                      _alternativeRow(
                        Icons.translate_rounded,
                        'Barashada 3 luqadood oo cusub',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                AnimatedPrimaryButton(
                  text: 'Hadda Sameyso Qorshe',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GoalSettingScreen(
                        hoursPerDay: targetGoalHours,
                        userName: userName,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _alternativeRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: Colors.white54, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white60, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
