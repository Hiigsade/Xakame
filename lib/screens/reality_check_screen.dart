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
      appBar: AppBar(),
      body: Container(
        decoration: const BoxDecoration(gradient: XakameTheme.darkGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                // Warning icon
                const Icon(
                  Icons.warning_amber_rounded,
                  color: XakameTheme.red,
                  size: 56,
                ),
                const SizedBox(height: 24),
                Text(
                  '$userName, ma ogtahay inta saacadood ee kaa lumi doonta 10-ka sano ee soo socda?',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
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
                                '${(currentHours).toString()} saacadood',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white.withValues(alpha: 0.5),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      const Divider(color: Colors.white12),
                      const SizedBox(height: 20),
                      Builder(
                        builder: (context) {
                          int lifeTimeYears = (hoursPerDay * 60 / 24).round();
                          return Text(
                            'Haddii aad xaddigan ku sii socoto, inta ka dhiman noloshaada waxaad filaysaa inaad ka lumiso ku dhawaad $lifeTimeYears sano adigoo eegaya shaashadda!',
                            style: const TextStyle(
                              fontSize: 15,
                              color: Colors.white70,
                              height: 1.6,
                            ),
                            textAlign: TextAlign.center,
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // What you could do instead
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Waqtigaas waxaad ku qabsan lahayd:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: XakameTheme.amber,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _alternativeRow(
                        Icons.menu_book_rounded,
                        '${(totalHours / 6).floor()} buug oo aad akhrin lahayd',
                      ),
                      _alternativeRow(
                        Icons.school_rounded,
                        '${(totalHours / 1000).floor()} xirfadood oo aad baran lahayd',
                      ),
                      _alternativeRow(
                        Icons.fitness_center_rounded,
                        '${(totalHours).floor()} saacadood oo jimicsi',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                AnimatedPrimaryButton(
                  text: 'Badbaadi Waqtigaaga Hadda',
                  icon: Icons.rocket_launch_rounded,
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
