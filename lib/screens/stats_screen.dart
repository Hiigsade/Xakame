import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../theme/xakame_theme.dart';
import '../widgets/shared_widgets.dart';

/// Screen 5: Statistics – weekly chart, streaks, history.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final weeklyData = provider.weeklyMinutes(days: 7);
        final maxMinutes = weeklyData.reduce((a, b) => a > b ? a : b);
        final maxY = maxMinutes > 0 ? (maxMinutes + 30).toDouble() : 60.0;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Taariikhda Foojignaanta',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Toddobaadkan sida aad u shaqaysatay',
                style: TextStyle(fontSize: 13, color: Colors.white54),
              ),
              const SizedBox(height: 24),

              // Summary stats row
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                      label: 'Wadarta Daqiiqadaha',
                      value: '${provider.totalFocusMinutes}',
                      icon: Icons.timer_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatTile(
                      label: 'Kulamo la dhameeyay',
                      value: '${provider.totalSessionsCompleted}',
                      icon: Icons.emoji_events_rounded,
                      iconColor: XakameTheme.amberLight,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                      label: 'Xarigga Hadda',
                      value: '${provider.currentStreak} 🔥',
                      icon: Icons.local_fire_department_rounded,
                      iconColor: Colors.deepOrange,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatTile(
                      label: 'Maanta',
                      value: '${provider.todayFocusMinutes} daq.',
                      icon: Icons.today_rounded,
                      iconColor: XakameTheme.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Weekly bar chart
              const Text(
                '📊 Toddobaadka',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 16),
              GlassCard(
                padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
                child: SizedBox(
                  height: 200,
                  child: BarChart(
                    BarChartData(
                      maxY: maxY,
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            return BarTooltipItem(
                              '${rod.toY.toInt()} daq.',
                              const TextStyle(
                                color: XakameTheme.amber,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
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
                              final day = DateTime.now().subtract(
                                Duration(days: 6 - value.toInt()),
                              );
                              final label = DateFormat('E').format(day);
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  label.substring(0, 2),
                                  style: const TextStyle(
                                    color: Colors.white38,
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
                        horizontalInterval: maxY / 4,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: Colors.white.withValues(alpha: 0.05),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: List.generate(7, (index) {
                        final val = weeklyData[index].toDouble();
                        final isToday = index == 6;
                        return BarChartGroupData(
                          x: index,
                          barRods: [
                            BarChartRodData(
                              toY: val,
                              width: 24,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                              gradient: LinearGradient(
                                colors: isToday
                                    ? [XakameTheme.amber, XakameTheme.amberDark]
                                    : [
                                        XakameTheme.amber.withValues(
                                          alpha: 0.4,
                                        ),
                                        XakameTheme.amber.withValues(
                                          alpha: 0.2,
                                        ),
                                      ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Recent sessions
              const Text(
                '📋 Kullamadii ugu dambeeyay',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 12),
              if (provider.allSessions.isEmpty)
                GlassCard(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            Icons.hourglass_empty_rounded,
                            color: Colors.white.withValues(alpha: 0.2),
                            size: 40,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Wali ma jiro kulam la duubay.\nBilow foojignaan cusub!',
                            style: TextStyle(
                              color: Colors.white38,
                              fontSize: 13,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                ...provider.allSessions.reversed
                    .take(10)
                    .map(
                      (s) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: XakameTheme.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: XakameTheme.cardBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              s.completed
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_rounded,
                              color: s.completed
                                  ? XakameTheme.green
                                  : XakameTheme.red,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${s.durationMinutes} daqiiqo - ${s.goal}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    DateFormat(
                                      'MMM d, h:mm a',
                                    ).format(s.startTime),
                                    style: const TextStyle(
                                      color: Colors.white38,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    (s.completed
                                            ? XakameTheme.green
                                            : XakameTheme.red)
                                        .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                s.completed ? 'Dhameeyay' : 'Hakiyay',
                                style: TextStyle(
                                  color: s.completed
                                      ? XakameTheme.green
                                      : XakameTheme.red,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }
}
