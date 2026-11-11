import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../services/blocker_service.dart';
import '../theme/xakame_theme.dart';
import '../widgets/shared_widgets.dart';
import '../widgets/app_icon_image.dart';
import 'app_selection_screen.dart';
import 'debug_screen.dart';

/// Screen: Settings – reorganized with battery options in Advanced section.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _debugTapCount = 0;
  DateTime? _lastTapTime;
  bool _advancedExpanded = false;

  void _handleVersionTap() {
    final now = DateTime.now();
    if (_lastTapTime != null &&
        now.difference(_lastTapTime!).inMilliseconds > 2000) {
      _debugTapCount = 0;
    }
    _lastTapTime = now;
    _debugTapCount++;

    if (_debugTapCount >= 5) {
      _debugTapCount = 0;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Xogta Baadhitaanka (Debug) waa la furay 🛠️'),
          duration: Duration(seconds: 1),
          backgroundColor: XakameTheme.amber,
        ),
      );
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const DebugScreen()),
      );
    }
  }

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
              // ── Header ──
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

              // ── Blocked Apps ──
              _sectionHeader('🚫 App-yada Xanniban'),
              const SizedBox(height: 12),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: () {
                        final seenNames = <String>{};
                        final chips = <Widget>[];
                        for (final pkg in provider.blockedAppPackages) {
                          final appInfo = provider.installedAppsCache
                              .where((a) => a.packageName == pkg)
                              .firstOrNull;
                          final displayName =
                              appInfo?.name ??
                              AppIconCache.instance.getName(pkg);
                          final normalized = displayName.trim().toLowerCase();
                          if (seenNames.contains(normalized)) {
                            continue;
                          }
                          seenNames.add(normalized);

                          chips.add(
                            Container(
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
                                  AppIconImage(
                                    icon: appInfo?.icon,
                                    packageName: pkg,
                                    size: 16,
                                    borderRadius: 4,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    displayName,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        return chips;
                      }(),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AppSelectionScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: const Text('Wax ka beddel App-yada'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Mahadcelin (Supporters) ──
              _sectionHeader('🌟 Mahadcelin'),
              const SizedBox(height: 12),
              GlassCard(
                borderColor: XakameTheme.amber.withValues(alpha: 0.3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(
                          Icons.military_tech_rounded,
                          color: XakameTheme.amber,
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Taageerayaasha Mashruuca',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Waad ku mahadsantihiin caawimaadiina, agtayada waxad ka tihiin geesiyo.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Divider(color: Colors.white12, height: 1),
                    const SizedBox(height: 12),
                    _supporterRow(
                      'Salmaan Khadar Maxamed',
                      Icons.workspace_premium_rounded,
                    ),
                    const SizedBox(height: 10),
                    _supporterRow(
                      'Cabdicasiis Cabdilaahi Yuusuf',
                      Icons.shield_rounded,
                    ),
                    const SizedBox(height: 10),
                    _supporterRow(
                      'Muxsin Axmed',
                      Icons.star_rounded,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Advanced (collapsed) ──
              GlassCard(
                padding: EdgeInsets.zero,
                child: Theme(
                  data: Theme.of(
                    context,
                  ).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    initiallyExpanded: _advancedExpanded,
                    onExpansionChanged: (v) =>
                        setState(() => _advancedExpanded = v),
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    title: const Text(
                      'Xulashooyinka Horumarsan',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    leading: const Icon(
                      Icons.tune_rounded,
                      color: Colors.white38,
                      size: 20,
                    ),
                    iconColor: Colors.white38,
                    collapsedIconColor: Colors.white38,
                    children: [
                      const Text(
                        'Moobillada Tecno, Infinix, iyo Xiaomi waxay u baahan yihiin in loo furo \'Auto-start\' iyo in batariga laga dhigo \'Unrestricted\' si xannibaaddu u shaqayso.',
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  BlockerService.requestIgnoreBatteryOptimizations(),
                              icon: const Icon(
                                Icons.battery_charging_full_rounded,
                                size: 16,
                              ),
                              label: const Text(
                                'Furo Xayiraadda Batariga',
                                style: TextStyle(fontSize: 11.5),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.tealAccent,
                                side: const BorderSide(
                                  color: Colors.tealAccent,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  BlockerService.openAutoStartSettings(),
                              icon: const Icon(
                                Icons.flash_on_rounded,
                                size: 16,
                              ),
                              label: const Text(
                                'Auto-Start',
                                style: TextStyle(fontSize: 11.5),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: XakameTheme.amber,
                                side: const BorderSide(
                                  color: XakameTheme.amber,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // App info
              Center(
                child: Column(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _handleVersionTap,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Text(
                          'Xakame v1.0.0',
                          style: TextStyle(color: Colors.white24, fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Waxa sameeyay Sharmarke Gahayr',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.25),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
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

  Widget _supporterRow(String name, IconData icon) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: XakameTheme.amber.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: XakameTheme.amber.withValues(alpha: 0.4),
            ),
          ),
          child: Icon(
            icon,
            color: XakameTheme.amber,
            size: 18,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: XakameTheme.amber.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: XakameTheme.amber.withValues(alpha: 0.3),
            ),
          ),
          child: const Text(
            'Geesi 🎖️',
            style: TextStyle(
              color: XakameTheme.amber,
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
