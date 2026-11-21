import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:installed_apps/app_info.dart';

import '../providers/app_provider.dart';
import '../services/sound_service.dart';
import '../theme/xakame_theme.dart';
import '../services/blocker_service.dart';
import '../widgets/app_icon_image.dart';
import 'home_screen.dart';

class AppSelectionScreen extends StatefulWidget {
  final int? hoursPerDay;
  final String? goal;
  final String? userName;

  const AppSelectionScreen({
    super.key,
    this.hoursPerDay,
    this.goal,
    this.userName,
  });

  @override
  State<AppSelectionScreen> createState() => _AppSelectionScreenState();
}

class _AppSelectionScreenState extends State<AppSelectionScreen> {
  List<AppInfo> _installedApps = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    final provider = context.read<AppProvider>();
    if (provider.appsLoaded && provider.cachedFilteredApps.isNotEmpty) {
      _installedApps = provider.cachedFilteredApps;
      _isLoading = false;
    } else {
      _loadApps();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AppProvider>().applyPendingAppChangesIfDue();
      }
    });
  }

  static bool isCriticalSystemApp(String packageName, String appName) {
    final pkg = packageName.toLowerCase();
    final name = appName.toLowerCase();

    // Critical phone, dialer, telecom packages
    if (pkg.contains('dialer') ||
        pkg.contains('telecom') ||
        pkg.contains('telephony') ||
        pkg.contains('phone') ||
        pkg == 'com.android.phone' ||
        pkg == 'com.android.server.telecom') {
      return true;
    }

    // Emergency and safety services
    if (pkg.contains('emergency') ||
        pkg.contains('safetyhub') ||
        pkg.contains('safetyassurance') ||
        pkg.contains('sos')) {
      return true;
    }

    // System Settings and Google Play Core
    if (pkg == 'com.android.settings' ||
        pkg == 'com.google.android.settings' ||
        pkg == 'com.android.systemui' ||
        pkg == 'com.android.packageinstaller' ||
        pkg == 'com.google.android.packageinstaller' ||
        pkg == 'com.google.android.gms' ||
        pkg == 'com.android.vending') {
      return true;
    }

    // Xakame app itself
    if (pkg == 'com.example.casood' || name == 'xakame') {
      return true;
    }

    if (name == 'phone' ||
        name == 'dialer' ||
        name == 'emergency' ||
        name == 'settings') {
      return true;
    }

    return false;
  }

  Future<void> _loadApps() async {
    try {
      final provider = context.read<AppProvider>();
      List<AppInfo> apps = await provider.getApps();

      // Filter out essential emergency, phone dialer, and system apps
      apps = apps
          .where((app) => !isCriticalSystemApp(app.packageName, app.name))
          .toList();

      // Sort alphabetically
      apps.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

      // Deduplicate installed apps strictly by packageName and normalized name
      final uniqueApps = <AppInfo>[];
      final seenPackages = <String>{};
      final seenNames = <String>{};
      for (final a in apps) {
        final p = a.packageName.toLowerCase();
        final n = a.name.toLowerCase().trim();
        if (!seenPackages.contains(p) && !seenNames.contains(n)) {
          seenPackages.add(p);
          seenNames.add(n);
          uniqueApps.add(a);
        }
      }

      // If initial onboarding and no apps selected yet, pre-select default popular apps IF installed
      final isInitialOnboarding =
          widget.goal != null || !provider.storage.onboardingComplete;
      if (isInitialOnboarding && provider.blockedAppPackages.isEmpty) {
        final defaultPackagesToSelect = <String>[];
        for (final app in uniqueApps) {
          final lowerPkg = app.packageName.toLowerCase();
          final lowerName = app.name.toLowerCase();
          if (lowerPkg == 'com.zhiliaoapp.musically' ||
              lowerPkg == 'com.ss.android.ugc.trill' ||
              lowerPkg == 'com.instagram.android' ||
              lowerName == 'tiktok' ||
              lowerName == 'instagram') {
            defaultPackagesToSelect.add(app.packageName);
          }
        }
        if (defaultPackagesToSelect.isNotEmpty) {
          await provider.setBlockedApps(defaultPackagesToSelect);
        }
      }

      if (mounted) {
        setState(() {
          _installedApps = uniqueApps;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showLimitDialog(
    BuildContext context,
    AppProvider provider,
    AppInfo app,
  ) {
    final currentLimit = provider.getLimitForApp(app.packageName);
    final presets = [15, 30, 45, 60, 90, 120];
    int selectedLimit = currentLimit;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Xadka: ${app.name}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Dooro waqtiga loo oggol yahay maalintii:',
                      style: TextStyle(color: Colors.grey[400], fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: presets.map((mins) {
                        final isSelected = mins == selectedLimit;
                        return ChoiceChip(
                          label: Text('$mins daq'),
                          selected: isSelected,
                          selectedColor: XakameTheme.amber,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.black : Colors.white,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                          backgroundColor: Colors.grey[800],
                          onSelected: (_) {
                            AppSoundService.playClick();
                            setSheetState(() {
                              selectedLimit = mins;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: XakameTheme.amber,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _applySelectedLimit(context, provider, app, selectedLimit);
                      },
                      child: const Text(
                        'Keydi',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _applySelectedLimit(
    BuildContext context,
    AppProvider provider,
    AppInfo app,
    int selectedLimit,
  ) async {
    final appLimits = provider.storage.getAppLimits();
    bool hasExplicitLimit = appLimits.containsKey(app.packageName);
    if (!hasExplicitLimit && BlockerService.isTikTokPackage(app.packageName)) {
      hasExplicitLimit = BlockerService.tikTokVariants
          .any((v) => appLimits.containsKey(v));
    }
    final currentLimit = provider.getLimitForApp(app.packageName);

    if (selectedLimit == currentLimit && hasExplicitLimit) return;

    if (provider.isFocusActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ma beddeli kartid xadka inta Xaaladda Foojignaantu shaqaynayso.',
          ),
          backgroundColor: XakameTheme.red,
        ),
      );
      return;
    }

    final isInitialOnboarding =
        widget.goal != null || !provider.storage.onboardingComplete;
    final isFirstTimeSetting = !hasExplicitLimit;
    final isReduction = selectedLimit < currentLimit;

    if (isInitialOnboarding || isFirstTimeSetting || isReduction) {
      AppSoundService.playSelection();
      await provider.cancelPendingChange(app.packageName);
      await provider.setAppLimit(app.packageName, selectedLimit);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Xadka ${app.name} waxaa laga dhigay $selectedLimit daqiiqo.',
            ),
            backgroundColor: XakameTheme.amber,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } else {
      _handleLimitIncrease(context, provider, app, selectedLimit);
    }
  }

  void _handleLimitIncrease(
    BuildContext context,
    AppProvider provider,
    AppInfo app,
    int newLimit,
  ) {
    if (provider.isFocusActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ma beddeli kartid xannibaadda inta Xaaladda Foojignaantu shaqaynayso.',
          ),
          backgroundColor: XakameTheme.red,
        ),
      );
      return;
    }

    _showTomorrowEffectConfirmation(
      context: context,
      onConfirm: () async {
        await provider.schedulePendingLimitIncrease(app.packageName, newLimit);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Xadka cusub ee ${app.name} ($newLimit daq) wuxuu dhaqan-geli doonaa 12:00 AM.',
              ),
              backgroundColor: XakameTheme.amber,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      },
    );
  }

  void _handleToggleApp(
    BuildContext context,
    AppProvider provider,
    AppInfo app,
    bool isBlocked,
  ) {
    final isInitialOnboarding =
        widget.goal != null || !provider.storage.onboardingComplete;

    if (isInitialOnboarding || !isBlocked) {
      AppSoundService.playSelection();
      provider.toggleAppBlocked(app.packageName);
      return;
    }

    if (provider.isFocusActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ma beddeli kartid xannibaadda inta Xaaladda Foojignaantu shaqaynayso.',
          ),
          backgroundColor: XakameTheme.red,
        ),
      );
      return;
    }

    final pending = provider.getPendingChangeForApp(app.packageName);
    if (pending != null && pending['action'] == 'unblock') {
      AppSoundService.playClick();
      provider.cancelPendingChange(app.packageName);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Furitaankii berri waa la tirtiray. ${app.name} wuu xanniban yahay.',
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    _showTomorrowEffectConfirmation(
      context: context,
      onConfirm: () async {
        await provider.schedulePendingUnblock(app.packageName);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Furitaanka ${app.name} wuxuu dhaqan-geli doonaa 12:00 AM.',
              ),
              backgroundColor: XakameTheme.amber,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      },
    );
  }

  void _showTomorrowEffectConfirmation({
    required BuildContext context,
    required VoidCallback onConfirm,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Wuxuu Dhaqan-gelayaa Berri (12:00 AM) ⏳',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Si aad u ilaaliso ballantaada maanta, isbeddelkan wuxuu dhaqan-geli doonaa saqda dhexe ee caawa (12:00 AM). Maanta xadkaagii hore ayaa shaqaynaya.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    AppSoundService.playSelection();
                    Navigator.pop(ctx);
                    onConfirm();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Haye, Jadwalee Berri',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () {
                    AppSoundService.playClick();
                    Navigator.pop(ctx);
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white60,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text(
                    'Iska Daa (Ilaali Xadka)',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final blockedPackages = provider.blockedAppPackages;

    // Filter by search query
    final filteredApps = _installedApps.where((app) {
      final name = app.name.toLowerCase();
      return name.contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Apps-ka Xanniban'),
        actions: [
          if (blockedPackages.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: Text(
                  '${blockedPackages.length} la doortay',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Raadi application...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        filled: true,
                        fillColor: Colors.grey.withValues(alpha: 0.1),
                      ),
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Container(
                      padding: const EdgeInsets.all(14.0),
                      decoration: BoxDecoration(
                        color: XakameTheme.amber.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: XakameTheme.amber.withValues(alpha: 0.35),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: XakameTheme.amber.withValues(alpha: 0.18),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.shield_outlined,
                              color: XakameTheme.amber,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Xakamee App-yada Waqtiga kaa Lumiya',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(height: 5),
                                Text(
                                  'Shid badhanka app-ka ku mashquuliya (sida TikTok ama Instagram), kadibna taabo "Xadka" si aad ugu go\'aamiso daqiiqadaha aad maalintii isticmaali karto.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.white70,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: filteredApps.isEmpty
                        ? const Center(child: Text('App lama helin'))
                        : ListView.builder(
                            itemCount: filteredApps.length,
                            itemBuilder: (context, index) {
                              final app = filteredApps[index];
                              final isBlocked = blockedPackages.contains(
                                app.packageName,
                              );
                              final pendingChange = provider
                                  .getPendingChangeForApp(app.packageName);

                              return ListTile(
                                leading: AppIconImage(
                                  icon: app.icon,
                                  packageName: app.packageName,
                                  size: 40,
                                ),
                                title: Text(
                                  app.name,
                                  style: TextStyle(
                                    fontWeight: isBlocked
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      app.packageName,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    if (isBlocked) ...[
                                      const SizedBox(height: 6),
                                      InkWell(
                                        onTap: () => _showLimitDialog(
                                          context,
                                          provider,
                                          app,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: XakameTheme.amber.withValues(
                                              alpha: 0.18,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: XakameTheme.amber
                                                  .withValues(alpha: 0.5),
                                              width: 1.2,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.timer_outlined,
                                                size: 14,
                                                color: XakameTheme.amber,
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                'Xadka: ${provider.getLimitForApp(app.packageName)} daq',
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.bold,
                                                  color: XakameTheme.amber,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(
                                                Icons.edit_rounded,
                                                size: 13,
                                                color: XakameTheme.amber,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (pendingChange != null) ...[
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(
                                            0xFFF59E0B,
                                          ).withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: const Color(
                                              0xFFF59E0B,
                                            ).withValues(alpha: 0.35),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              pendingChange['action'] ==
                                                      'unblock'
                                                  ? '⏳ Waa la furayaa 12:00 AM • '
                                                  : '⏳ Berri: ${pendingChange["newLimitMinutes"]} daq • ',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: Color(0xFFF59E0B),
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            InkWell(
                                              onTap: () async {
                                                AppSoundService.playClick();
                                                await provider
                                                    .cancelPendingChange(
                                                      app.packageName,
                                                    );
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                        'Isbeddelkii berri waa la tirtiray. Xadkaagii ayaa sidiisii u shaqaynaya.',
                                                      ),
                                                      backgroundColor:
                                                          Colors.green,
                                                      duration: Duration(
                                                        seconds: 2,
                                                      ),
                                                    ),
                                                  );
                                                }
                                              },
                                              child: const Padding(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 2,
                                                  vertical: 1,
                                                ),
                                                child: Text(
                                                  'Ka noqo',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    decoration: TextDecoration
                                                        .underline,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                trailing: Switch(
                                  value: isBlocked,
                                  activeThumbColor: Theme.of(
                                    context,
                                  ).primaryColor,
                                  onChanged: (value) {
                                    _handleToggleApp(
                                      context,
                                      provider,
                                      app,
                                      isBlocked,
                                    );
                                  },
                                ),
                                onTap: () {
                                  _handleToggleApp(
                                    context,
                                    provider,
                                    app,
                                    isBlocked,
                                  );
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          AppSoundService.playClick();
          if (widget.goal != null) {
            if (provider.blockedAppPackages.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Fadlan dooro ugu yaraan hal barnaamij!'),
                  backgroundColor: XakameTheme.red,
                ),
              );
              return;
            }

            // Check and guide user through required permissions
            final granted = await BlockerService.checkAndRequestPermissions(
              context,
            );
            if (!granted) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Fadlan bixi oggolaanshaha si uu Xakame u shaqeeyo.',
                    ),
                    backgroundColor: XakameTheme.amber,
                  ),
                );
              }
              return;
            }

            await provider.completeOnboarding(
              name: widget.userName ?? 'Sxb',
              goal: widget.goal!,
              hoursPerDay: widget.hoursPerDay ?? 2,
              blockedApps: provider.blockedAppPackages,
            );

            // Start native monitoring immediately
            BlockerService.initialize();
            BlockerService.startMonitoring(provider);

            if (!context.mounted) return;
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const HomeScreen()),
              (route) => false,
            );
          } else {
            // Updating from Settings: sync immediately to background service
            await BlockerService.startMonitoring(provider);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Xadka app-yada si guul leh ayaa loo keydiyay.',
                  ),
                  backgroundColor: Colors.green,
                  duration: Duration(seconds: 2),
                ),
              );
              Navigator.pop(context);
            }
          }
        },
        backgroundColor: XakameTheme.amber,
        icon: const Icon(Icons.check, color: Colors.black),
        label: Text(
          widget.goal != null ? 'Dhameystir' : 'Keydi',
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
