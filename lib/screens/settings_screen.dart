import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../services/blocker_service.dart';
import '../theme/xakame_theme.dart';
import '../widgets/shared_widgets.dart';
import '../widgets/app_icon_image.dart';
import 'app_selection_screen.dart';
import 'welcome_screen.dart';
import 'debug_screen.dart';
import '../services/supabase_service.dart';
import 'auth_screen.dart';

/// Screen: Settings – reorganized with battery options in Advanced section.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  int _debugTapCount = 0;
  DateTime? _lastTapTime;
  bool _advancedExpanded = false;
  bool _uninstallProtectionActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkUninstallProtection();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkUninstallProtection();
    }
  }

  Future<void> _checkUninstallProtection() async {
    final active = await BlockerService.isUninstallProtectionEnabled();
    if (mounted) {
      setState(() => _uninstallProtectionActive = active);
    }
  }

  Future<void> _handleToggleUninstallProtection(AppProvider provider, bool value) async {
    final isEnforcementActive = provider.isFocusActive;

    if (!value && isEnforcementActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ma damin kartid ilaalinta inta xadkaagu xiran yahay!'),
          backgroundColor: XakameTheme.red,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    try {
      await BlockerService.toggleUninstallProtection(
        enable: value,
        isEnforcementActive: isEnforcementActive,
      );
      await _checkUninstallProtection();
    } on PlatformException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message ?? 'Ma damin kartid ilaalinta inta xadkaagu xiran yahay!'),
            backgroundColor: XakameTheme.red,
            duration: const Duration(seconds: 3),
          ),
        );
        await _checkUninstallProtection();
      }
    }
  }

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

              _buildAccountSection(context, provider),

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
                      children: provider.blockedAppPackages.map((pkg) {
                        final appInfo = provider.installedAppsCache
                            .where((a) => a.packageName == pkg)
                            .firstOrNull;
                        final displayName = appInfo?.name ?? pkg;

                        return Container(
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
                        );
                      }).toList(),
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
              const SizedBox(height: 24),

              // ── Advanced (collapsed) ──
              GlassCard(
                padding: EdgeInsets.zero,
                child: Theme(
                  data: Theme.of(context).copyWith(
                    dividerColor: Colors.transparent,
                  ),
                  child: ExpansionTile(
                    initiallyExpanded: _advancedExpanded,
                    onExpansionChanged: (v) => setState(() => _advancedExpanded = v),
                    tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                              onPressed: () => BlockerService.requestIgnoreBatteryOptimizations(),
                              icon: const Icon(Icons.battery_charging_full_rounded, size: 16),
                              label: const Text('Furo Xayiraadda Batariga', style: TextStyle(fontSize: 11.5)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.tealAccent,
                                side: const BorderSide(color: Colors.tealAccent),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => BlockerService.openAutoStartSettings(),
                              icon: const Icon(Icons.flash_on_rounded, size: 16),
                              label: const Text('Auto-Start', style: TextStyle(fontSize: 11.5)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: XakameTheme.amber,
                                side: const BorderSide(color: XakameTheme.amber),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _uninstallProtectionActive
                                ? XakameTheme.green.withValues(alpha: 0.3)
                                : Colors.white10,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: _uninstallProtectionActive
                                    ? XakameTheme.green.withValues(alpha: 0.15)
                                    : Colors.white.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.shield_rounded,
                                size: 20,
                                color: _uninstallProtectionActive ? XakameTheme.green : Colors.white38,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'Ilaalinta Tirtiridda App-ka (Uninstall Lock)',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Ka hortag in Xakame la tirtiro marka xadkaagu dhammaado.',
                                    style: TextStyle(color: Colors.white54, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: _uninstallProtectionActive,
                              activeThumbColor: XakameTheme.green,
                              onChanged: (v) => _handleToggleUninstallProtection(provider, v),
                            ),
                          ],
                        ),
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
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: Text(
                          'Xakame v1.0.0',
                          style: TextStyle(color: Colors.white24, fontSize: 12),
                        ),
                      ),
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

  Widget _buildAccountSection(BuildContext context, AppProvider provider) {
    final supabase = SupabaseService();
    final isLoggedIn = supabase.isLoggedIn;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader('☁️ Akoonka & Cloud Backup'),
        const SizedBox(height: 12),
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: isLoggedIn
              ? Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: XakameTheme.green.withValues(alpha: 0.15),
                        border: Border.all(color: XakameTheme.green.withValues(alpha: 0.4)),
                      ),
                      child: Icon(Icons.cloud_done_rounded, color: XakameTheme.green, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                supabase.userPhone,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: XakameTheme.green.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Ku Xiran',
                                  style: TextStyle(color: XakameTheme.green, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Xadkaaga iyo streak-gaagu waxay ku badbaadsan yihiin Cloud-ka.',
                            style: TextStyle(color: Colors.white54, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.logout_rounded, color: Colors.white38, size: 20),
                      tooltip: 'Ka Bax',
                      onPressed: () async {
                        await supabase.signOut();
                        setState(() {});
                      },
                    ),
                  ],
                )
              : Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: XakameTheme.amber.withValues(alpha: 0.15),
                        border: Border.all(color: XakameTheme.amber.withValues(alpha: 0.4)),
                      ),
                      child: const Icon(Icons.cloud_off_rounded, color: XakameTheme.amber, size: 22),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bilaa Akoon',
                            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Ku xiro lambarkaaga si aad u badbaadiso xogtaada.',
                            style: TextStyle(color: Colors.white54, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AuthScreen(isFromOnboarding: false)),
                        );
                        setState(() {});
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: XakameTheme.amber,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                      child: const Text('Gal', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 24),
      ],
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
