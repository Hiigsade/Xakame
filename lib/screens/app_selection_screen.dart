import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:installed_apps/app_info.dart';

import '../providers/app_provider.dart';
import '../services/sound_service.dart';
import '../theme/xakame_theme.dart';
import '../services/blocker_service.dart';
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
    _loadApps();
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
      apps = apps.where((app) => !isCriticalSystemApp(app.packageName, app.name)).toList();

      // Sort alphabetically
      apps.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

      if (mounted) {
        setState(() {
          _installedApps = apps;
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

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                    final isSelected = mins == currentLimit;
                    return ChoiceChip(
                      label: Text('$mins daq'),
                      selected: isSelected,
                      selectedColor: XakameTheme.amber,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.black : Colors.white,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      backgroundColor: Colors.grey[800],
                      onSelected: (_) {
                        provider.setAppLimit(app.packageName, mins);
                        Navigator.pop(ctx);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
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
      body: _isLoading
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
                  child: Text(
                    'Dooro barnaamijyada aad jeceshahay in lagaa xannibo xilliga foojignaanta.',
                    style: TextStyle(color: Colors.grey[600]),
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

                            return ListTile(
                              leading: app.icon != null
                                  ? Image.memory(
                                      app.icon!,
                                      width: 40,
                                      height: 40,
                                    )
                                  : const Icon(Icons.android, size: 40),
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
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: XakameTheme.amber
                                              .withValues(alpha: 0.15),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: XakameTheme.amber
                                                .withValues(alpha: 0.4),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.timer_outlined,
                                              size: 13,
                                              color: XakameTheme.amber,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Xadka: ${provider.getLimitForApp(app.packageName)} daq',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: XakameTheme.amber,
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            const Icon(
                                              Icons.arrow_drop_down,
                                              size: 14,
                                              color: XakameTheme.amber,
                                            ),
                                          ],
                                        ),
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
                                  AppSoundService.playSelection();
                                  provider.toggleAppBlocked(app.packageName);
                                },
                              ),
                              onTap: () {
                                AppSoundService.playSelection();
                                provider.toggleAppBlocked(app.packageName);
                              },
                            );
                          },
                        ),
                ),
              ],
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
            final granted =
                await BlockerService.checkAndRequestPermissions(context);
            if (!granted) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'Fadlan bixi oggolaanshaha si uu Xakame u shaqeeyo.'),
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
            // Updating from Settings
            final granted =
                await BlockerService.checkAndRequestPermissions(context);
            if (granted) {
              BlockerService.startMonitoring(provider);
            }
            if (context.mounted) Navigator.pop(context);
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
