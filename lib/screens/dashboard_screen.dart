import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../services/blocker_service.dart';
import '../theme/xakame_theme.dart';
import '../widgets/shared_widgets.dart';
import 'intercept_overlay.dart';

/// Screen 4: Main Focus Dashboard with Pomodoro timer and proverbs.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        // Initialize blocker service and start monitoring if focusing
        BlockerService.initialize(context);
        if (provider.isFocusing) {
          BlockerService.startMonitoring(provider);
        } else {
          BlockerService.stopMonitoring();
        }

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Greeting
              Text(
                'Maalin wanaagsan, ${provider.userName} 👋',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Hadafkaaga: ${provider.goal}',
                style: TextStyle(
                  fontSize: 13,
                  color: XakameTheme.amber.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 20),

              // Daily Progress
              GlassCard(
                borderColor: XakameTheme.amber.withValues(alpha: 0.3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Hadafka Maanta',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${provider.todayFocusMinutes}/${provider.dailyGoalMinutes} daq.',
                          style: const TextStyle(
                            color: XakameTheme.amber,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: provider.dailyGoalProgress,
                        minHeight: 8,
                        backgroundColor: Colors.white12,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          provider.dailyGoalProgress >= 1.0
                              ? XakameTheme.green
                              : XakameTheme.amber,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      provider.dailyGoalProgress >= 1.0
                          ? 'Hambalyo! Hadafkaagii maanta waad gaadhay! 🎉'
                          : '${(provider.dailyGoalProgress * 100).toInt()}% waa la gaadhi doonaa',
                      style: TextStyle(
                        fontSize: 11,
                        color: provider.dailyGoalProgress >= 1.0
                            ? XakameTheme.green
                            : Colors.white38,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Stats row
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                      label: 'Maanta',
                      value: '${provider.todaySessionsCompleted}',
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: XakameTheme.green,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatTile(
                      label: 'Xarig',
                      value: '${provider.currentStreak} 🔥',
                      icon: Icons.local_fire_department_rounded,
                      iconColor: XakameTheme.amber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Proverb Card
              GlassCard(
                borderColor: XakameTheme.amber.withValues(alpha: 0.2),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: XakameTheme.amber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.wb_twilight_rounded,
                        color: XakameTheme.amber,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '"${provider.currentProverb}"',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontStyle: FontStyle.italic,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white24,
                        size: 18,
                      ),
                      onPressed: provider.refreshProverb,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Center Focus Timer
              Center(
                child: ScaleTransition(
                  scale: provider.isFocusing
                      ? _pulseAnimation
                      : const AlwaysStoppedAnimation(1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: provider.isFocusing
                          ? [
                              BoxShadow(
                                color: XakameTheme.amber.withValues(
                                  alpha: 0.15,
                                ),
                                blurRadius: 50,
                                spreadRadius: 15,
                              ),
                            ]
                          : [],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 220,
                          height: 220,
                          child: CircularProgressIndicator(
                            value: provider.timerProgress,
                            strokeWidth: 10,
                            backgroundColor: XakameTheme.card,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              provider.isFocusing
                                  ? XakameTheme.amber
                                  : Colors.white24,
                            ),
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              provider.formattedTime,
                              style: TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w900,
                                color: provider.isFocusing
                                    ? Colors.white
                                    : Colors.white38,
                                letterSpacing: 2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              provider.isFocusing
                                  ? 'Foojignaan...'
                                  : '${provider.pomodoroDuration} daq.',
                              style: TextStyle(
                                fontSize: 12,
                                color: provider.isFocusing
                                    ? XakameTheme.amber
                                    : Colors.white38,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Timer controls
              Row(
                children: [
                  if (provider.blockedAppPackages.isNotEmpty ||
                      provider.remainingSeconds !=
                          provider.pomodoroDuration * 60)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: provider.resetTimer,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white12),
                            ),
                            alignment: Alignment.center,
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.stop_rounded,
                                  color: Colors.white54,
                                  size: 20,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Jooji',
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    flex: 2,
                    child: AnimatedPrimaryButton(
                      text: provider.isFocusing
                          ? 'Hakee ⏸'
                          : provider.remainingSeconds !=
                                provider.pomodoroDuration * 60
                          ? 'Sii Wad ▶'
                          : 'Bilaw Foojignaan ▶',
                      color: provider.isFocusing
                          ? XakameTheme.amberDark
                          : XakameTheme.amber,
                      onPressed: provider.toggleTimer,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Blocked apps
              const Text(
                'Barnaamijyada La Xannibay',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white54,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: provider
                    .blockedAppPackages // Fixed to blockedAppPackages
                    .map(
                      (app) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: XakameTheme.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: XakameTheme.red.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.block_rounded,
                              color: XakameTheme.red,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              app,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 20),

              // Test strict mode
              if (provider.strictModeEnabled)
                TextButton.icon(
                  onPressed: () {
                    showGeneralDialog(
                      context: context,
                      pageBuilder: (context, a1, a2) =>
                          const InterceptOverlay(),
                      barrierDismissible: false,
                      barrierColor: Colors.black.withValues(alpha: 0.95),
                      transitionDuration: const Duration(milliseconds: 300),
                    );
                  },
                  icon: const Icon(
                    Icons.shield_rounded,
                    color: Colors.white24,
                    size: 16,
                  ),
                  label: const Text(
                    'Tijaabi Shaashadda Joojinta',
                    style: TextStyle(color: Colors.white24, fontSize: 12),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
