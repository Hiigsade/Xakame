import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../theme/xakame_theme.dart';
import '../widgets/shared_widgets.dart';
import 'welcome_screen.dart';

/// Screen 6: Settings – Pomodoro duration, daily goal, notifications, etc.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Dejinta',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Magaca: ${provider.userName}',
                style: const TextStyle(fontSize: 13, color: Colors.white54),
              ),
              const SizedBox(height: 24),

              // ── Focus Timer Settings ──
              _sectionHeader('⏱ Taymeriga Foojignaanta'),
              const SizedBox(height: 12),
              GlassCard(
                child: Column(
                  children: [
                    _settingRow(
                      'Muddada Pomodoro',
                      '${provider.pomodoroDuration} daqiiqo',
                      trailing: SizedBox(
                        width: 140,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            _circleButton(Icons.remove, () {
                              if (provider.pomodoroDuration > 5) {
                                provider.setPomodoroDuration(
                                  provider.pomodoroDuration - 5,
                                );
                              }
                            }),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                '${provider.pomodoroDuration}',
                                style: const TextStyle(
                                  color: XakameTheme.amber,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            _circleButton(Icons.add, () {
                              if (provider.pomodoroDuration < 120) {
                                provider.setPomodoroDuration(
                                  provider.pomodoroDuration + 5,
                                );
                              }
                            }),
                          ],
                        ),
                      ),
                    ),
                    const Divider(color: Colors.white12, height: 24),
                    _settingRow(
                      'Hadafka Maalinlaha',
                      '${provider.dailyGoalMinutes} daqiiqo',
                      trailing: SizedBox(
                        width: 140,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            _circleButton(Icons.remove, () {
                              if (provider.dailyGoalMinutes > 15) {
                                provider.setDailyGoalMinutes(
                                  provider.dailyGoalMinutes - 15,
                                );
                              }
                            }),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                '${provider.dailyGoalMinutes}',
                                style: const TextStyle(
                                  color: XakameTheme.amber,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            _circleButton(Icons.add, () {
                              if (provider.dailyGoalMinutes < 480) {
                                provider.setDailyGoalMinutes(
                                  provider.dailyGoalMinutes + 15,
                                );
                              }
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Notifications ──
              _sectionHeader('🔔 Ogeysiisyada'),
              const SizedBox(height: 12),
              GlassCard(
                child: _settingRow(
                  'Ogeysiisyada',
                  provider.notificationsEnabled ? 'Shiddan' : 'Damsan',
                  trailing: Switch(
                    value: provider.notificationsEnabled,
                    onChanged: provider.setNotificationsEnabled,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // ── Strict Mode ──
              _sectionHeader('🛡️ Qaabka Adag'),
              const SizedBox(height: 12),
              GlassCard(
                child: Column(
                  children: [
                    _settingRow(
                      'Strict Mode',
                      provider.strictModeEnabled ? 'Shiddan' : 'Damsan',
                      trailing: Switch(
                        value: provider.strictModeEnabled,
                        onChanged: provider.setStrictModeEnabled,
                      ),
                    ),
                    if (provider.strictModeEnabled) ...[
                      const Divider(color: Colors.white12, height: 16),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          'Marka Strict Mode la shido, waxaad u baahan doontaa inaad qorto jumla si aad u furto barnaamijyada la xannibay.',
                          style: TextStyle(
                            color: Colors.white38,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Blocked Apps ──
              _sectionHeader('🚫 Barnaamijyada La Xannibay'),
              const SizedBox(height: 12),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: provider.blockedApps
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
                              child: Text(
                                app,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Si aad u beddesho liiska, dib u bilow onboarding-ka.',
                      style: TextStyle(color: Colors.white30, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // ── Danger Zone ──
              _sectionHeader('⚠️ Qeybta Khatarta'),
              const SizedBox(height: 12),
              GlassCard(
                borderColor: XakameTheme.red.withValues(alpha: 0.3),
                child: Column(
                  children: [
                    _dangerButton(
                      context,
                      'Tirtir Taariikhda Kullamada',
                      'Tani waxay tirtireysaa dhammaan kullamadadii la kaydiyay.',
                      () async {
                        final confirmed = await _confirmDialog(
                          context,
                          'Tirtir Taariikhda',
                          'Ma hubtaa? Taariikhda kullamadaada oo dhan waa la tirtiri doonaa.',
                        );
                        if (confirmed == true) {
                          await provider.storage.clearSessions();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Taariikhda waa la tirtiray ✓'),
                                backgroundColor: XakameTheme.green,
                              ),
                            );
                          }
                        }
                      },
                    ),
                    const Divider(color: Colors.white12, height: 24),
                    _dangerButton(
                      context,
                      'Dib U Deji App-ka Oo Dhan',
                      'Tirtir dhammaan xogta oo dib u bilow.',
                      () async {
                        final confirmed = await _confirmDialog(
                          context,
                          'Dib U Dejinta',
                          'Ma hubtaa? Xog walba waa la tirtiri doonaa oo waxaad dib ugu laabanaysaa bilowga.',
                        );
                        if (confirmed == true) {
                          await provider.resetAll();
                          if (context.mounted) {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const WelcomeScreen(),
                              ),
                              (route) => false,
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // App info
              Center(
                child: Column(
                  children: [
                    const Text(
                      'Xakame v1.0.0',
                      style: TextStyle(color: Colors.white24, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lagu sameeyay ❤️ Soomaaliya',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.15),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionHeader(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: Colors.white70,
      ),
    );
  }

  Widget _settingRow(String title, String subtitle, {Widget? trailing}) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.08),
          border: Border.all(color: Colors.white12),
        ),
        child: Icon(icon, color: Colors.white70, size: 16),
      ),
    );
  }

  Widget _dangerButton(
    BuildContext context,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: XakameTheme.red,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.white30, fontSize: 11),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: Colors.white24,
            size: 20,
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmDialog(
    BuildContext context,
    String title,
    String body,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: XakameTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(color: Colors.white)),
        content: Text(body, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Maya', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Haa', style: TextStyle(color: XakameTheme.red)),
          ),
        ],
      ),
    );
  }
}
