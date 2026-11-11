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

                          int currentQuran = (currentHours / 15).floor();
                          int currentBooks = ((currentHours * 30) / 250).floor();
                          int currentFamily = currentHours;

                          String formatNum(int n) => n.toString().replaceAllMapped(
                                RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                                (m) => '${m[1]},',
                              );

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
                                '${formatNum(currentHours)} Saacadood',
                                style: const TextStyle(
                                  fontSize: 18,
                                  color: Colors.white54,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 20),
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Waqtigaas waxaad ku qaban kartay:',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              _opportunityRow(
                                icon: Icons.auto_stories_rounded,
                                title: 'Inta jeer eed Quraanka dhamayn kartay',
                                value: '${formatNum(currentQuran)} jeer',
                                isPrimary: true,
                              ),
                              _opportunityRow(
                                icon: Icons.menu_book_rounded,
                                title: 'Buugaagta aad akhrin kartay',
                                value: '${formatNum(currentBooks)} buug',
                              ),
                              _opportunityRow(
                                icon: Icons.groups_rounded,
                                title: 'Waqtiga aad qoyskaaga la qaadan kartay',
                                value: '${formatNum(currentFamily)} saacadood',
                              ),
                            ],
                          );
                        },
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

  Widget _opportunityRow({
    required IconData icon,
    required String title,
    required String value,
    bool isPrimary = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isPrimary
            ? XakameTheme.amber.withValues(alpha: 0.12)
            : Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isPrimary
              ? XakameTheme.amber.withValues(alpha: 0.45)
              : Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isPrimary
                  ? XakameTheme.amber.withValues(alpha: 0.2)
                  : Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: isPrimary ? XakameTheme.amber : Colors.white70,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: isPrimary ? Colors.white : Colors.white70,
                fontSize: 13,
                fontWeight: isPrimary ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              color: isPrimary ? XakameTheme.amber : Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
