import 'package:flutter/material.dart';
import 'package:usage_stats/usage_stats.dart';

import '../services/blocker_service.dart';
import '../services/sound_service.dart';
import '../theme/xakame_theme.dart';
import '../widgets/shared_widgets.dart';
import '../utils/screen_time_helper.dart';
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
  int _targetGoalHours = 2;
  bool _isFetchingUsage = false;

  Future<void> _fetchRealScreenTime() async {
    setState(() => _isFetchingUsage = true);

    try {
      bool? isGranted = await UsageStats.checkUsagePermission();
      if (isGranted == false) {
        await BlockerService.allowSettingsTemporarily(60);
        UsageStats.grantUsagePermission();
        setState(() => _isFetchingUsage = false);
        return;
      }

      final foregroundTimes = await ScreenTimeHelper.getForegroundTimes();

      num totalMs = 0;
      for (var ms in foregroundTimes.values) {
        totalMs += ms;
      }

      double totalHours = totalMs / (1000 * 60 * 60);

      setState(() {
        if (totalHours > 12) {
          hours = 12;
        } else if (totalHours < 1) {
          hours = 1;
        } else {
          hours = totalHours;
        }
      });
    } catch (e) {
      debugPrint('Error fetching real screen time: $e');
    } finally {
      if (mounted) setState(() => _isFetchingUsage = false);
    }
  }

  Color _getUsageColor() {
    if (hours <= 2) return XakameTheme.green;
    if (hours <= 5) return XakameTheme.amber;
    return XakameTheme.red;
  }

  String _getUsageLabel() {
    if (hours <= 2) return 'Aad u fiican! 👏';
    if (hours <= 5) return 'Waa caadi 🤔';
    return 'Waa xad-dhaaf! 😰';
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
                  'Celcelis ahaan, imisa saacadood ayaad maalintii isticmaashaa moobilka?',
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
                const SizedBox(height: 24),
                // Auto-fetch button
                TextButton.icon(
                  onPressed: _isFetchingUsage ? null : _fetchRealScreenTime,
                  icon: _isFetchingUsage
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: XakameTheme.amber,
                          ),
                        )
                      : const Icon(
                          Icons.auto_graph_rounded,
                          color: XakameTheme.amber,
                        ),
                  label: const Text(
                    'Si toos ah u soo saar waqtigayga',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: Colors.white.withValues(alpha: 0.05),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: XakameTheme.amber.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // ── Daily Goal Selector ──
                GlassCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: XakameTheme.amber.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.track_changes_rounded,
                              color: XakameTheme.amber,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Xadkaaga Maalinlaha ah',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Ugu badnaan imisa saacadood ayaad rabtaa inaad moobilka isticmaasho maalintii?',
                        style: TextStyle(fontSize: 12.5, color: Colors.white70),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [1, 2, 3, 4].map((g) {
                          final isSelected = _targetGoalHours == g;
                          final isRecommended = g == 2;
                          return ChoiceChip(
                            label: Text(
                              isRecommended ? '$g saac (Talo)' : '$g saac',
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.black
                                    : Colors.white70,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 12,
                              ),
                            ),
                            selected: isSelected,
                            onSelected: (_) {
                              AppSoundService.playSelection();
                              setState(() => _targetGoalHours = g);
                            },
                            selectedColor: XakameTheme.amber,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.05,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(
                                color: isSelected
                                    ? XakameTheme.amber
                                    : Colors.white.withValues(alpha: 0.1),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                AnimatedPrimaryButton(
                  text: 'Xisaabi Saamaynta Mustaqbalka',
                  icon: Icons.calculate_rounded,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RealityCheckScreen(
                        hoursPerDay: hours.toInt(),
                        targetGoalHours: _targetGoalHours,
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
