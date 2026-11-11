import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/blocker_service.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../services/sound_service.dart';
import '../theme/xakame_theme.dart';
import '../utils/screen_time_helper.dart';
import '../utils/time_utils.dart';
import '../widgets/shared_widgets.dart';
import '../widgets/app_icon_image.dart';
import 'app_selection_screen.dart';

class HomeTab extends StatefulWidget {
  final VoidCallback onNavigateToInsights;
  final VoidCallback onNavigateToFocus;

  const HomeTab({
    super.key,
    required this.onNavigateToInsights,
    required this.onNavigateToFocus,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with WidgetsBindingObserver {
  bool _isLoading = true;
  num _dailyTotalMs = 0;
  List<_AppPreview> _topApps = [];
  List<_AppPreview> _allApps = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // 1. Instant synchronous first render from local cache (<10ms)
    final storage = context.read<AppProvider>().storage;
    final cachedTimes = storage.getCachedTodayAppUsage();
    final cachedTotal = storage.getCachedTodayTotalUsageMs();
    if (cachedTimes != null) {
      _dailyTotalMs = cachedTotal;
      _populateFromTimes(cachedTimes);
      _isLoading = false;
    }

    // 2. Non-blocking background refresh
    _refreshUsageStatsInBackground();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshUsageStatsInBackground();
    }
  }

  void _populateFromTimes(Map<String, num> times) {
    final provider = context.read<AppProvider>();
    num total = 0;
    final sorted = times.entries.where((e) => e.value >= 1000).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    for (var e in sorted) {
      total += e.value;
    }

    final all = sorted.map((e) {
      final pkg = e.key;
      final cachedApp = provider.getAppInfo(pkg);
      final name = cachedApp?.name ?? AppIconCache.instance.getName(pkg);
      final icon = cachedApp?.icon ?? AppIconCache.instance.getIcon(pkg);
      return _AppPreview(
        packageName: pkg,
        name: name,
        icon: icon,
        timeMs: e.value,
      );
    }).toList();

    _dailyTotalMs = total;
    _topApps = all.take(3).toList();
    _allApps = all;
  }

  Future<void> _refreshUsageStatsInBackground() async {
    try {
      final provider = context.read<AppProvider>();
      unawaited(provider.applyPendingAppChangesIfDue());

      final times = await ScreenTimeHelper.getForegroundTimes(
        startDate: TimeUtils.startOfToday,
        endDate: DateTime.now(),
      );

      if (!mounted) return;

      num total = 0;
      times.forEach((_, v) {
        if (v >= 1000) total += v;
      });

      final storage = provider.storage;
      await storage.saveTodayUsageCache(total, times);

      final topPackages = times.entries.where((e) => e.value >= 1000).toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final missingPackages = topPackages
          .take(10)
          .map((e) => e.key)
          .where((p) => AppIconCache.instance.getIcon(p) == null)
          .toList();

      if (missingPackages.isNotEmpty) {
        final meta = await BlockerService.getAppsMetadata(missingPackages);
        final namesToSave = <String, String>{};
        for (final entry in meta.entries) {
          final name = entry.value['name'] as String? ?? '';
          final iconBytes = entry.value['icon'] as Uint8List?;
          AppIconCache.instance.put(entry.key, name, iconBytes);
          if (name.isNotEmpty) {
            namesToSave[entry.key] = name;
          }
        }
        if (namesToSave.isNotEmpty) {
          unawaited(storage.saveCachedAppNames(namesToSave));
        }
      }

      if (mounted) {
        setState(() {
          _populateFromTimes(times);
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted && _allApps.isEmpty) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Subax wanaagsan';
    if (h < 15) return 'Duhur wanaagsan';
    if (h < 18) return 'Galab wanaagsan';
    return 'Fiid wanaagsan';
  }

  String _formatDuration(num ms) {
    final totalSeconds = (ms / 1000).floor();
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    if (hours > 0) return '$hours saac $minutes daq';
    if (minutes > 0) return '$minutes daqiiqo';
    return '${totalSeconds % 60} ilb';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final goalHours = provider.hoursPerDay > 0 ? provider.hoursPerDay : 2;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshUsageStatsInBackground,
          color: XakameTheme.amber,
          backgroundColor: XakameTheme.surface,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            children: [
              // ── Greeting ──
              StaggeredEntrance(index: 0, child: _buildGreeting(provider)),
              const SizedBox(height: 20),

              // ── Usage Ring Card ──
              StaggeredEntrance(
                index: 1,
                child: _isLoading
                    ? GlassCard(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            ShimmerBox(width: 86, height: 86, borderRadius: 43),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ShimmerBox.row(height: 28),
                                  const SizedBox(height: 10),
                                  ShimmerBox(width: 160, height: 12),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    : UsageRingCard(
                        usageMs: _dailyTotalMs,
                        goalHours: goalHours,
                        streakDays: provider.streakDays,
                        formattedUsage: _formatDuration(_dailyTotalMs),
                      ),
              ),
              const SizedBox(height: 24),

              // ── Top Apps ──
              StaggeredEntrance(
                index: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeader(
                      title: 'App-yada Maanta Ugu Isticmaalka Badan',
                      trailing: TextButton(
                        onPressed: () {
                          AppSoundService.playClick();
                          _showAllAppsSheet();
                        },
                        child: const Text(
                          'Arag dhammaan →',
                          style: TextStyle(
                            color: XakameTheme.amber,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _isLoading
                        ? Column(
                            children: List.generate(
                              3,
                              (_) => const Padding(
                                padding: EdgeInsets.only(bottom: 10),
                                child: ShimmerAppItem(),
                              ),
                            ),
                          )
                        : _topApps.isEmpty
                        ? GlassCard(
                            padding: const EdgeInsets.all(24),
                            child: Center(
                              child: Column(
                                children: const [
                                  Icon(
                                    Icons.celebration_rounded,
                                    color: XakameTheme.amber,
                                    size: 36,
                                  ),
                                  SizedBox(height: 10),
                                  Text(
                                    'Weli maanta wax app ah ma aadan furin 👏',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : Column(
                            children: [
                              ..._topApps.map(_buildTopAppRow),
                              if (_allApps.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    AppSoundService.playClick();
                                    _showAllAppsSheet();
                                  },
                                  icon: const Icon(
                                    Icons.apps_rounded,
                                    size: 18,
                                    color: XakameTheme.amber,
                                  ),
                                  label: const Text(
                                    'Eeg dhammaan app-yada aad isticmaashay',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: BorderSide(
                                      color: XakameTheme.amber.withValues(
                                        alpha: 0.35,
                                      ),
                                    ),
                                    backgroundColor: Colors.white.withValues(
                                      alpha: 0.04,
                                    ),
                                    minimumSize: const Size(
                                      double.infinity,
                                      48,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // ── Focus CTA ──
              StaggeredEntrance(index: 3, child: _buildFocusCTA()),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGreeting(AppProvider provider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_greeting()}, ${provider.userName}! 🌅',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: XakameTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _todayLabel(),
              style: const TextStyle(
                fontSize: 12,
                color: XakameTheme.textSecondary,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: XakameTheme.amber.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.wb_sunny_rounded,
            color: XakameTheme.amber,
            size: 22,
          ),
        ),
      ],
    );
  }

  String _todayLabel() {
    final now = DateTime.now();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return 'Maanta: ${now.day} ${months[now.month - 1]} ${now.year}';
  }

  Widget _buildTopAppRow(_AppPreview app) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            AppIconImage(
              icon: app.icon,
              packageName: app.packageName,
              size: 34,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                app.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              _formatDuration(app.timeMs),
              style: const TextStyle(
                color: XakameTheme.amber,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAllAppsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFF16161E),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              // Grab handle
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'App-yada Aad Isticmaashay',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Maanta • ${_allApps.length} barnaamij',
                          style: const TextStyle(
                            fontSize: 12,
                            color: XakameTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white70,
                      ),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white12, height: 24),
              Expanded(
                child: _allApps.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.inbox_rounded,
                              color: Colors.white38,
                              size: 48,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Maanta wax barnaamij ah ma aadan isticmaalin weli.',
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        physics: const BouncingScrollPhysics(),
                        itemCount: _allApps.length,
                        itemBuilder: (context, index) {
                          final app = _allApps[index];
                          final percent = _dailyTotalMs > 0
                              ? ((app.timeMs / _dailyTotalMs) * 100).round()
                              : 0;
                          return StaggeredEntrance(
                            index: index.clamp(0, 12),
                            delay: const Duration(milliseconds: 30),
                            slideOffset: 16,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: GlassCard(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                child: Row(
                                  children: [
                                    AppIconImage(
                                      icon: app.icon,
                                      packageName: app.packageName,
                                      size: 34,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            app.name,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '$percent% isticmaalkaaga maanta',
                                            style: const TextStyle(
                                              color: Colors.white38,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      _formatDuration(app.timeMs),
                                      style: const TextStyle(
                                        color: XakameTheme.amber,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFocusCTA() {
    return GestureDetector(
      onTap: () {
        AppSoundService.playClick();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const AppSelectionScreen(),
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1A2C4E), Color(0xFF0F1D35)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: XakameTheme.amber.withValues(alpha: 0.35)),
          boxShadow: [
            BoxShadow(
              color: XakameTheme.amber.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: XakameTheme.amber.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.block_rounded,
                color: XakameTheme.amber,
                size: 26,
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Iska xakamee app-yada aad wakhtiga badan ku bixiso',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: XakameTheme.textPrimary,
                      height: 1.3,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Xulo app-yada aad xannibayso & xadka maalinlaha ah.',
                    style: TextStyle(
                      fontSize: 12,
                      color: XakameTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: XakameTheme.amber,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}

class _AppPreview {
  final String packageName;
  final String name;
  final dynamic icon;
  final num timeMs;
  const _AppPreview({
    required this.packageName,
    required this.name,
    this.icon,
    required this.timeMs,
  });
}
