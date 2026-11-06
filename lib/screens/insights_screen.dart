import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:installed_apps/app_info.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:usage_stats/usage_stats.dart';

import '../providers/app_provider.dart';
import '../services/sound_service.dart';
import '../theme/xakame_theme.dart';
import '../utils/screen_time_helper.dart';
import '../utils/time_utils.dart';
import '../widgets/shared_widgets.dart';
import '../widgets/app_icon_image.dart';

class AppUsageData {
  final String packageName;
  final String appName;
  final num totalTimeInForegroundMs;
  final dynamic icon;

  AppUsageData({
    required this.packageName,
    required this.appName,
    required this.totalTimeInForegroundMs,
    this.icon,
  });

  double get hours => totalTimeInForegroundMs / (1000 * 60 * 60);
  double get minutes => totalTimeInForegroundMs / (1000 * 60);
}

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen>
    with WidgetsBindingObserver {
  bool _isWeeklyMode = false;
  bool _isLoading = true;

  // Daily data
  List<AppUsageData> _dailyUsageList = [];
  num _dailyTotalMs = 0;

  // Weekly data
  List<AppUsageData> _weeklyUsageList = [];
  num _weeklyTotalMs = 0;
  List<DayUsageSummary> _weeklyDailyBreakdown = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fetchAllUsage();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _fetchAllUsage();
    }
  }

  Future<void> _fetchAllUsage() async {
    try {
      bool? isGranted = await UsageStats.checkUsagePermission();
      if (isGranted == false) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      // 1. Fetch 7-Day Bar Chart Daily Breakdown
      if (mounted) {
        await context.read<AppProvider>().applyPendingAppChangesIfDue();
      }
      // Calculates each of the 7 days (including today) using exact, non-overlapping session accounting.
      final breakdown = await ScreenTimeHelper.getWeeklyDailyBreakdown(days: 7);

      if (!mounted) return;

      // Extract today's app usage from the last breakdown entry (today)
      final todaySummary = breakdown.isNotEmpty && breakdown.last.isToday
          ? breakdown.last
          : null;

      final dailyTimes = (todaySummary?.appTimes.isNotEmpty == true)
          ? todaySummary!.appTimes
          : await ScreenTimeHelper.getForegroundTimes(
              startDate: TimeUtils.startOfToday,
              endDate: DateTime.now(),
            );

      // Deterministically aggregate weekly app times from the 7 daily breakdowns:
      // Guaranteed: Sum of Weekly Apps == Sum of 7 Daily Bars == Weekly Total.
      final weeklyTimes = ScreenTimeHelper.aggregateWeeklyAppTimes(breakdown);

      if (!mounted) return;

      // Load cached installed apps
      List<AppInfo> installedApps = await context.read<AppProvider>().getApps();
      Map<String, AppInfo> appInfoMap = {};
      for (var app in installedApps) {
        appInfoMap[app.packageName] = app;
      }

      // Process Daily List
      final dailyData = await _buildUsageList(dailyTimes, appInfoMap);
      num dailyTotal = todaySummary?.totalTimeMs ?? 0;
      if (dailyTotal == 0) {
        for (var item in dailyData) {
          dailyTotal += item.totalTimeInForegroundMs;
        }
      }

      // Process Weekly List
      final weeklyData = await _buildUsageList(weeklyTimes, appInfoMap);
      num weeklyTotal = 0;
      for (var day in breakdown) {
        weeklyTotal += day.totalTimeMs;
      }
      if (weeklyTotal == 0) {
        for (var item in weeklyData) {
          weeklyTotal += item.totalTimeInForegroundMs;
        }
      }

      if (mounted) {
        setState(() {
          _dailyUsageList = dailyData;
          _dailyTotalMs = dailyTotal;
          _weeklyUsageList = weeklyData;
          _weeklyTotalMs = weeklyTotal;
          _weeklyDailyBreakdown = breakdown;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching usage stats: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<List<AppUsageData>> _buildUsageList(
    Map<String, num> packageTimes,
    Map<String, AppInfo> appInfoMap,
  ) async {
    List<AppUsageData> aggregated = [];

    for (var entry in packageTimes.entries) {
      final pkg = entry.key;
      final timeMs = entry.value;

      if (pkg.trim().isEmpty) continue;
      // Include any app/process with at least 1 second of recorded usage
      if (timeMs < 1000) continue;

      AppInfo? appInfo = appInfoMap[pkg];
      if (appInfo == null) {
        try {
          appInfo = await InstalledApps.getAppInfo(pkg);
          if (appInfo != null) {
            appInfoMap[pkg] = appInfo;
          }
        } catch (_) {}
      }

      String displayName;
      if (appInfo?.name != null && appInfo!.name.trim().isNotEmpty) {
        displayName = appInfo.name;
      } else if (pkg == 'com.example.casood') {
        displayName = 'Xakame';
      } else if (pkg == 'android') {
        displayName = 'Android System';
      } else {
        displayName = AppIconCache.instance.getName(pkg);
      }

      aggregated.add(
        AppUsageData(
          packageName: pkg,
          appName: displayName,
          totalTimeInForegroundMs: timeMs,
          icon: appInfo?.icon,
        ),
      );
    }

    aggregated.sort(
      (a, b) => b.totalTimeInForegroundMs.compareTo(a.totalTimeInForegroundMs),
    );

    return aggregated;
  }

  String _formatDuration(num milliseconds) {
    int totalSeconds = (milliseconds / 1000).floor();
    int hours = totalSeconds ~/ 3600;
    int minutes = (totalSeconds % 3600) ~/ 60;
    int seconds = totalSeconds % 60;

    if (hours > 0) {
      return '$hours saac $minutes daq';
    } else if (minutes > 0) {
      return '$minutes daqiiqo';
    } else {
      return '$seconds ilb';
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Waqtiga Shaashadda',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isWeeklyMode
                            ? 'Waqtiga 7-dii maalmood ee la soo dhaafay'
                            : 'Laga soo bilaabo saqdii dhexe (12:00 AM) ilaa hadda',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: Colors.white70,
                    ),
                    tooltip: 'Dib u cusbooneysii',
                    onPressed: () {
                      setState(() => _isLoading = true);
                      _fetchAllUsage();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Period Selector Tabs (Daily vs Weekly)
              _buildPeriodSelector(),
              const SizedBox(height: 16),

              // Main Content
              Expanded(
                child: _isLoading
                    ? _buildShimmerList()
                    : RefreshIndicator(
                        onRefresh: _fetchAllUsage,
                        color: XakameTheme.amber,
                        backgroundColor: XakameTheme.surface,
                        child: _isWeeklyMode
                            ? _buildWeeklyView()
                            : _buildDailyView(provider),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildSelectorButton(
              title: 'Maanta',
              icon: Icons.today_rounded,
              isActive: !_isWeeklyMode,
              onTap: () => setState(() => _isWeeklyMode = false),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _buildSelectorButton(
              title: '7-dii Maalmood ee u Dambeeyay',
              icon: Icons.bar_chart_rounded,
              isActive: _isWeeklyMode,
              onTap: () => setState(() => _isWeeklyMode = true),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectorButton({
    required String title,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        AppSoundService.playSelection();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? XakameTheme.amber : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: XakameTheme.amber.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isActive ? Colors.black : Colors.white60,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                color: isActive ? Colors.black : Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── SHIMMER LOADING ──
  Widget _buildShimmerList() {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      children: [
        // Mimic the total card
        GlassCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              ShimmerBox(width: 52, height: 52, borderRadius: 26),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox.row(height: 11),
                    const SizedBox(height: 8),
                    ShimmerBox(width: 160, height: 22),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ShimmerBox(width: 200, height: 14, borderRadius: 6),
        const SizedBox(height: 14),
        for (int i = 0; i < 6; i++) ...[const ShimmerAppItem()],
        const SizedBox(height: 24),
      ],
    );
  }

  // ── DAILY VIEW ──
  Widget _buildDailyView(AppProvider provider) {
    final activeAppsCount = _dailyUsageList.length;
    final baselineHours = provider.hoursPerDay > 0 ? provider.hoursPerDay : 2;
    final baselineMs = baselineHours * 60 * 60 * 1000;
    final timeSavedMs = (baselineMs > _dailyTotalMs)
        ? (baselineMs - _dailyTotalMs)
        : 0;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      children: [
        // Total Today Summary Card
        GlassCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: XakameTheme.amber.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.access_time_filled_rounded,
                      color: XakameTheme.amber,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Wadarta Maanta (Laga bilaabo 12:00 AM) • ${DateFormat('d MMM').format(DateTime.now())}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: XakameTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        AnimatedCounter(
                          value: _dailyTotalMs.toDouble(),
                          formatter: (v) => _formatDuration(v),
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: XakameTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'App-yada la furay: $activeAppsCount',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                    Row(
                      children: const [
                        Icon(
                          Icons.bolt_rounded,
                          color: Colors.greenAccent,
                          size: 14,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Toos (Hadda)',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.greenAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Time Saved Today Card
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.greenAccent.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: Colors.greenAccent,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Waqtiga La Badbaadiyay Maanta',
                      style: TextStyle(
                        fontSize: 12,
                        color: XakameTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatDuration(timeSavedMs),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.greenAccent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hadafkaaga: ugu badnaan ${baselineHours}h maalinle ah',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        const Text(
          'Barnaamijyada Maanta ugu Badan',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 12),

        if (_dailyUsageList.isEmpty)
          _buildEmptyCard(
            'Maanta wax barnaamij ah ma aadan isticmaalin weli 👏',
          )
        else
          ..._dailyUsageList.map(
            (app) => _buildAppItem(app, _dailyTotalMs, provider: provider),
          ),
        const SizedBox(height: 24),
      ],
    );
  }

  // ── WEEKLY VIEW ──
  Widget _buildWeeklyView() {
    final dailyAverageMs = _weeklyTotalMs > 0 ? (_weeklyTotalMs / 7) : 0;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      children: [
        // Weekly Summary Cards
        Row(
          children: [
            Expanded(
              child: GlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Wadarta 7-da Maalmood',
                      style: TextStyle(fontSize: 11, color: Colors.white54),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatDuration(_weeklyTotalMs),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Celceliska Maalintii',
                      style: TextStyle(fontSize: 11, color: Colors.white54),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatDuration(dailyAverageMs),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: XakameTheme.amber,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 7-Day Bar Chart Card
        GlassCard(
          padding: const EdgeInsets.fromLTRB(14, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text(
                    'Shaxda 7-dii Maalmood (Saacadaha)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.white70,
                    ),
                  ),
                  Text(
                    'Saacadaha',
                    style: TextStyle(fontSize: 11, color: Colors.white38),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(height: 180, child: _buildBarChart()),
            ],
          ),
        ),
        const SizedBox(height: 20),

        const Text(
          'Barnaamijyada Toddobaadkan ugu Badan',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 12),

        if (_weeklyUsageList.isEmpty)
          _buildEmptyCard('Toddobaadkan wax xog ah lama helin.')
        else
          ..._weeklyUsageList.map((app) => _buildAppItem(app, _weeklyTotalMs)),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildBarChart() {
    if (_weeklyDailyBreakdown.isEmpty) {
      return const Center(
        child: Text('Xog lama hayo', style: TextStyle(color: Colors.white38)),
      );
    }

    double maxHours = 0;
    for (var day in _weeklyDailyBreakdown) {
      if (day.totalHours > maxHours) {
        maxHours = day.totalHours;
      }
    }
    final maxY = maxHours > 0 ? (maxHours * 1.25).ceilToDouble() : 6.0;

    return BarChart(
      BarChartData(
        maxY: maxY,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => const Color(0xFF1E1E24),
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final day = _weeklyDailyBreakdown[group.x.toInt()];
              final dayName = TimeUtils.somaliWeekdayFull(day.date.weekday);
              return BarTooltipItem(
                '$dayName\n${_formatDuration(day.totalTimeMs)}',
                const TextStyle(
                  color: XakameTheme.amber,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= _weeklyDailyBreakdown.length) {
                  return const SizedBox.shrink();
                }
                final day = _weeklyDailyBreakdown[index];
                final shortLabel = TimeUtils.somaliWeekdayShort(
                  day.date.weekday,
                );

                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    shortLabel,
                    style: TextStyle(
                      color: day.isToday ? XakameTheme.amber : Colors.white54,
                      fontWeight: day.isToday
                          ? FontWeight.bold
                          : FontWeight.normal,
                      fontSize: 11,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 4 > 0 ? maxY / 4 : 1,
          getDrawingHorizontalLine: (value) => FlLine(
            color: Colors.white.withValues(alpha: 0.05),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(_weeklyDailyBreakdown.length, (index) {
          final day = _weeklyDailyBreakdown[index];
          final hours = day.totalHours;

          // Color zone: green <= 2h, amber 2–4h, red > 4h
          final Color topColor;
          final Color botColor;
          if (hours <= 2.0) {
            topColor = const Color(0xFF4ADE80);
            botColor = const Color(0xFF16A34A);
          } else if (hours <= 4.0) {
            topColor = XakameTheme.amberLight;
            botColor = XakameTheme.amberDark;
          } else {
            topColor = const Color(0xFFFF7070);
            botColor = XakameTheme.red;
          }

          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: hours,
                width: 22,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(7),
                ),
                gradient: LinearGradient(
                  colors: day.isToday
                      ? [XakameTheme.amberLight, XakameTheme.amber]
                      : [
                          topColor.withValues(alpha: 0.9),
                          botColor.withValues(alpha: 0.5),
                        ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                backDrawRodData: BackgroundBarChartRodData(
                  show: day.isToday,
                  toY: maxY,
                  color: XakameTheme.amber.withValues(alpha: 0.05),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildAppItem(
    AppUsageData app,
    num totalContextMs, {
    AppProvider? provider,
  }) {
    final double percentage = totalContextMs > 0
        ? (app.totalTimeInForegroundMs / totalContextMs).clamp(0.0, 1.0)
        : 0.0;
    final int percentInt = (percentage * 100).round();

    final isMonitored =
        provider != null &&
        provider.blockedAppPackages.contains(app.packageName);
    final limitMins = isMonitored
        ? provider.getLimitForApp(app.packageName)
        : null;
    final limitMs = (limitMins != null && limitMins > 0)
        ? limitMins * 60 * 1000
        : null;
    final limitProgress = (limitMs != null && limitMs > 0)
        ? (app.totalTimeInForegroundMs / limitMs).clamp(0.0, 1.0)
        : null;
    final isExceeded =
        limitMs != null && app.totalTimeInForegroundMs >= limitMs;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          children: [
            Row(
              children: [
                AppIconImage(
                  icon: app.icon,
                  packageName: app.packageName,
                  size: 36,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.appName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatDuration(app.totalTimeInForegroundMs),
                        style: const TextStyle(
                          color: XakameTheme.amber,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isExceeded
                        ? XakameTheme.red.withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                    border: isExceeded
                        ? Border.all(
                            color: XakameTheme.red.withValues(alpha: 0.5),
                          )
                        : null,
                  ),
                  child: Text(
                    isExceeded ? 'Xadkii wuu dhaafay 🔒' : '$percentInt%',
                    style: TextStyle(
                      color: isExceeded ? XakameTheme.red : Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            if (isMonitored && limitMins != null) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Xadka: $limitMins daq',
                    style: TextStyle(
                      fontSize: 11,
                      color: isExceeded ? XakameTheme.red : Colors.white60,
                      fontWeight: isExceeded
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  Text(
                    '${(app.totalTimeInForegroundMs / (60 * 1000)).toInt()} / $limitMins daq',
                    style: TextStyle(
                      fontSize: 11,
                      color: isExceeded ? XakameTheme.red : XakameTheme.amber,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: limitProgress ?? 0.0,
                  minHeight: 5,
                  backgroundColor: Colors.white.withValues(alpha: 0.07),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isExceeded
                        ? XakameTheme.red
                        : ((limitProgress ?? 0) > 0.8
                              ? XakameTheme.amber
                              : const Color(0xFF4ADE80)),
                  ),
                ),
              ),
            ] else ...[
              const SizedBox(height: 8),
              // Progress Bar showing proportion of total screen time
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: percentage,
                  minHeight: 4,
                  backgroundColor: Colors.white.withValues(alpha: 0.07),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    percentInt > 40
                        ? XakameTheme.zoneHeavy
                        : (percentInt > 20
                              ? XakameTheme.zoneFair
                              : XakameTheme.zoneGood),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCard(String message) {
    return GlassCard(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          children: [
            const Icon(
              Icons.celebration_rounded,
              color: XakameTheme.amber,
              size: 40,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
