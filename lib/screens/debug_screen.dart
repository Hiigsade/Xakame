import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../services/blocker_service.dart';
import '../theme/xakame_theme.dart';
import '../utils/screen_time_helper.dart';
import '../utils/time_utils.dart';
import '../widgets/shared_widgets.dart';

class DebugScreen extends StatefulWidget {
  const DebugScreen({super.key});

  @override
  State<DebugScreen> createState() => _DebugScreenState();
}

class _DebugScreenState extends State<DebugScreen> {
  bool _isLoading = true;
  num _xakameTotalMs = 0;
  num _nativeTotalMs = 0;
  Map<String, num> _xakameAppTimes = {};
  Map<String, num> _nativeAppTimes = {};
  int _passesUsedToday = 0;
  DateTime _startTime = TimeUtils.startOfToday;
  DateTime _endTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _fetchDiagnostics();
  }

  Future<void> _fetchDiagnostics() async {
    setState(() => _isLoading = true);
    _startTime = TimeUtils.startOfToday;
    _endTime = DateTime.now();

    try {
      final provider = context.read<AppProvider>();
      _passesUsedToday = provider.storage.getTodayEmergencyPassCount();

      // 1. Authoritative event calculation (Xakame)
      _xakameAppTimes = await ScreenTimeHelper.getForegroundTimes(
        startDate: _startTime,
        endDate: _endTime,
      );
      _xakameTotalMs = _xakameAppTimes.values.fold<num>(
        0,
        (sum, val) => sum + val,
      );

      // 2. Native direct device usage stats (Digital Wellbeing comparator)
      _nativeAppTimes = await BlockerService.getExactDeviceUsageStats(
        start: _startTime,
        end: _endTime,
      );
      _nativeTotalMs = _nativeAppTimes.values.fold<num>(
        0,
        (sum, val) => sum + val,
      );
    } catch (e) {
      debugPrint('[DebugScreen] Error loading diagnostics: $e');
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  String _formatDuration(num ms) {
    final int totalMinutes = (ms / (1000 * 60)).round();
    final int hours = totalMinutes ~/ 60;
    final int minutes = totalMinutes % 60;
    if (hours == 0) return '${minutes}m';
    if (minutes == 0) return '${hours}h';
    return '${hours}h ${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final deltaMs = (_xakameTotalMs - _nativeTotalMs).abs();
    final deltaMinutes = (deltaMs / (1000 * 60)).round();

    return Scaffold(
      backgroundColor: XakameTheme.bg,
      appBar: AppBar(
        title: const Text('Baadhitaanka Xogta (Debug)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Dib u cusbooneysii',
            onPressed: _fetchDiagnostics,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: XakameTheme.amber),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Side-by-Side Comparison Card
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.compare_arrows_rounded,
                              color: XakameTheme.amber,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Isbarbardhigga Waqtiga Maanta',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _metricBox(
                                title: 'Xakame Live',
                                value: _formatDuration(_xakameTotalMs),
                                rawMs: _xakameTotalMs,
                                color: XakameTheme.amber,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _metricBox(
                                title: 'Digital Wellbeing',
                                value: _formatDuration(_nativeTotalMs),
                                rawMs: _nativeTotalMs,
                                color: Colors.cyanAccent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: deltaMinutes <= 5
                                ? Colors.green.withValues(alpha: 0.15)
                                : Colors.orange.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: deltaMinutes <= 5
                                  ? Colors.green.withValues(alpha: 0.3)
                                  : Colors.orange.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                deltaMinutes <= 5
                                    ? Icons.check_circle_rounded
                                    : Icons.info_outline,
                                color: deltaMinutes <= 5
                                    ? Colors.greenAccent
                                    : Colors.orangeAccent,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  deltaMinutes <= 5
                                      ? 'Isku dhawaansho buuxda: Farqiga waa kaliya ${deltaMinutes}m (isku mid)'
                                      : 'Farqiga labada dhinac waa ${deltaMinutes}m',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: deltaMinutes <= 5
                                        ? Colors.greenAccent
                                        : Colors.orangeAccent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Diagnostics Info Card
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Xogta Nidaamka & Xuduudaha',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _infoRow(
                          'Taariikhda Maanta (Local Key)',
                          TimeUtils.todayLocalDateKey,
                        ),
                        _infoRow(
                          'Saqda Dhexe (Start)',
                          DateFormat('yyyy-MM-dd HH:mm:ss').format(_startTime),
                        ),
                        _infoRow(
                          'Waqtiga Hadda (End)',
                          DateFormat('yyyy-MM-dd HH:mm:ss').format(_endTime),
                        ),
                        _infoRow('Timezone ID', DateTime.now().timeZoneName),
                        _infoRow(
                          'Furashada Degdegga (Passes)',
                          '$_passesUsedToday / 2 la isticmaalay',
                        ),
                        _infoRow(
                          'Barnaamijyada La Ilaaliyo',
                          '${provider.blockedAppPackages.length} apps',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Monitored Apps Status
                  const Text(
                    'Barnaamijyada Xadka Leh (Limits vs Usage)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (provider.blockedAppPackages.isEmpty)
                    const GlassCard(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Weli ma jiro app la xannibay.',
                          style: TextStyle(color: Colors.white54, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    ...provider.blockedAppPackages.map((pkg) {
                      final usedMs = _xakameAppTimes[pkg] ?? 0;
                      final limitMins = provider.getLimitForApp(pkg);
                      final limitMs = limitMins * 60 * 1000;
                      final isBlocked = usedMs >= limitMs;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: GlassCard(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pkg,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Isticmaalka: ${_formatDuration(usedMs)} • Xadka: ${limitMins}m',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.white60,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isBlocked
                                      ? XakameTheme.red.withValues(alpha: 0.2)
                                      : Colors.green.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isBlocked
                                        ? XakameTheme.red.withValues(alpha: 0.5)
                                        : Colors.green.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  isBlocked
                                      ? 'Xanniban 🔒'
                                      : 'Loo Oggolyahay ✅',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isBlocked
                                        ? XakameTheme.red
                                        : Colors.greenAccent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 20),

                  // Top Apps Raw Events List
                  const Text(
                    'Apps-ka Maanta ugu Waqtiga Badan (Raw Data)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._xakameAppTimes.entries.take(15).map((entry) {
                    final nativeMs = _nativeAppTimes[entry.key] ?? 0;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.key,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white70,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  _formatDuration(entry.value),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: XakameTheme.amber,
                                  ),
                                ),
                                if (nativeMs > 0)
                                  Text(
                                    'DW: ${_formatDuration(nativeMs)}',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: Colors.white38,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
  }

  Widget _metricBox({
    required String title,
    required String value,
    required num rawMs,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 11, color: Colors.white60),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${(rawMs / 1000).toStringAsFixed(0)}s',
            style: const TextStyle(fontSize: 10, color: Colors.white30),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.white54),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
