import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/focus_session.dart';
import '../providers/app_provider.dart';
import '../services/proverb_service.dart';
import '../services/sound_service.dart';
import '../services/notification_service.dart';
import '../theme/xakame_theme.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/shared_widgets.dart';

enum _FocusState { idle, active, completed }

class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen>
    with TickerProviderStateMixin {
  _FocusState _state = _FocusState.idle;
  int _selectedMinutes = 25;
  int _remainingSeconds = 0;
  Timer? _timer;
  int _totalSeconds = 0;
  String _proverb = '';

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  static const _presets = [15, 25, 45, 60, 90];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(
      begin: 0.95,
      end: 1.05,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _loadProverb();
  }

  void _loadProverb() {
    _proverb = ProverbService.random();
  }

  @override
  void dispose() {
    _timer?.cancel();
    try {
      context.read<AppProvider>().setFocusSessionEndTime(null);
    } catch (_) {}
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _startSession() {
    final provider = context.read<AppProvider>();
    if (!provider.hasSeenFocusExplainer) {
      _showFirstTimeExplainer(
        context,
        onConfirm: () async {
          await provider.setHasSeenFocusExplainer(true);
          _actuallyStartSession();
        },
      );
      return;
    }
    _actuallyStartSession();
  }

  void _actuallyStartSession() {
    HapticFeedback.mediumImpact();
    final seconds = _selectedMinutes * 60;
    final endMs = DateTime.now()
        .add(Duration(minutes: _selectedMinutes))
        .millisecondsSinceEpoch;
    try {
      context.read<AppProvider>().setFocusSessionEndTime(endMs);
    } catch (_) {}
    setState(() {
      _totalSeconds = seconds;
      _remainingSeconds = seconds;
      _state = _FocusState.active;
    });
    _loadProverb();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        t.cancel();
        AppSoundService.playSuccess();
        try {
          final provider = context.read<AppProvider>();
          provider.setFocusSessionEndTime(null);
          provider.storage.addSession(
            FocusSession(
              startTime: DateTime.now().subtract(
                Duration(minutes: _selectedMinutes),
              ),
              durationMinutes: _selectedMinutes,
              goal: provider.goal.isNotEmpty ? provider.goal : 'Xakame',
              completed: true,
            ),
          );
          NotificationService().showSessionComplete(
            sessionMinutes: _selectedMinutes,
            todayTotal: provider.storage.todayFocusMinutes,
          );
          if (provider.streakDays == 3 ||
              provider.streakDays == 7 ||
              provider.streakDays == 14 ||
              provider.streakDays == 30) {
            NotificationService().showStreakMilestone(
              days: provider.streakDays,
            );
          }
        } catch (_) {}
        setState(() => _state = _FocusState.completed);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _showFirstTimeExplainer(
    BuildContext context, {
    VoidCallback? onConfirm,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: const BoxDecoration(
            color: Color(0xFF191920),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: XakameTheme.amber.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.center_focus_strong_rounded,
                      color: XakameTheme.amber,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Waa Maxay Foojignaantu?',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Kani waa kalfadhi adag oo loogu talagalay inaad telefoonka iska dhigto si aad u qabsato shaqo, waxbarasho, ama cibaado (Deep Work). Inta uu wakhtigu socdo:',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white70,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  children: [
                    _buildFeatureBullet(
                      icon: Icons.lock_outline_rounded,
                      title: 'Quful Dhameystiran:',
                      desc:
                          'Dhammaan app-yadaada xanniban waa la xirayaa, ma furi kartid.',
                    ),
                    const SizedBox(height: 10),
                    _buildFeatureBullet(
                      icon: Icons.shield_outlined,
                      title: 'Ilaalinta Dejinta:',
                      desc:
                          'Settings-ka iyo rukhsadaha waxba kama beddeli kartid.',
                    ),
                    const SizedBox(height: 10),
                    _buildFeatureBullet(
                      icon: Icons.local_fire_department_outlined,
                      title: 'Dhis Streak-gaaga:',
                      desc:
                          'Kalfadhi kasta oo guulaysta wuxuu kordhinayaa dhibcahaaga.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              AnimatedPrimaryButton(
                text: onConfirm != null
                    ? 'Waan Fahmay, Bilow Foojignaanta 🚀'
                    : 'Gartay (Xir)',
                icon: Icons.check_circle_outline_rounded,
                onPressed: () {
                  Navigator.pop(ctx);
                  if (onConfirm != null) {
                    onConfirm();
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _stopSession() {
    _timer?.cancel();
    try {
      context.read<AppProvider>().setFocusSessionEndTime(null);
    } catch (_) {}
    AppSoundService.playClick();
    setState(() => _state = _FocusState.idle);
  }

  void _resetToIdle() {
    _timer?.cancel();
    try {
      context.read<AppProvider>().setFocusSessionEndTime(null);
    } catch (_) {}
    _loadProverb();
    setState(() => _state = _FocusState.idle);
  }

  String _formatCountdown(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  double get _progress => _totalSeconds > 0
      ? ((_totalSeconds - _remainingSeconds) / _totalSeconds).clamp(0.0, 1.0)
      : 0.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: _state == _FocusState.completed
                ? _buildCompleted()
                : _state == _FocusState.active
                ? _buildActive()
                : _buildIdle(),
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureBullet({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: XakameTheme.amber),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 12, height: 1.35),
              children: [
                TextSpan(
                  text: '$title ',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                TextSpan(
                  text: desc,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.65)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIdle() {
    return SingleChildScrollView(
      key: const ValueKey('idle'),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Xaaladda Foojignaanta',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: XakameTheme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Xakamee waqtigaaga. Ilaali ballantaada.',
                      style: TextStyle(
                        fontSize: 13,
                        color: XakameTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.help_outline_rounded,
                    color: XakameTheme.amber,
                    size: 18,
                  ),
                ),
                tooltip: 'Waa maxay foojignaantu?',
                onPressed: () {
                  AppSoundService.playClick();
                  _showFirstTimeExplainer(context);
                },
              ),
            ],
          ),
          const SizedBox(height: 24),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Muddo intee le\'eg?',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _presets.map((mins) {
                    final isSelected = _selectedMinutes == mins;
                    return GestureDetector(
                      onTap: () {
                        AppSoundService.playSelection();
                        setState(() => _selectedMinutes = mins);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? XakameTheme.amber
                              : Colors.white.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? XakameTheme.amber
                                : Colors.white.withValues(alpha: 0.12),
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: XakameTheme.amber.withValues(
                                      alpha: 0.3,
                                    ),
                                    blurRadius: 10,
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          '$mins daq',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.black : Colors.white70,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_proverb.isNotEmpty)
            GlassCard(
              borderColor: XakameTheme.amber.withValues(alpha: 0.2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('💡', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _proverb,
                      style: const TextStyle(
                        fontSize: 13,
                        color: XakameTheme.textSecondary,
                        height: 1.5,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          AnimatedPrimaryButton(
            text: 'Bilow Xaaladda Xakamaha ($_selectedMinutes daq)',
            icon: Icons.shield_rounded,
            onPressed: _startSession,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildActive() {
    return Column(
      key: const ValueKey('active'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Waqtiga Xakamuhu Shaqaynayo',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: XakameTheme.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Adkayso! Adiga ayaa xukuma waqtigaaga, ee moobilku kuma xukumo.',
            style: TextStyle(fontSize: 13, color: XakameTheme.textSecondary),
          ),
        ),
        const Spacer(),
        ScaleTransition(
          scale: _pulseAnim,
          child: ProgressRing(
            progress: _progress,
            color: XakameTheme.amber,
            size: 200,
            strokeWidth: 10,
            center: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _formatCountdown(_remainingSeconds),
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    color: XakameTheme.textPrimary,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'daqiiqo',
                  style: TextStyle(
                    fontSize: 12,
                    color: XakameTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Spacer(),
        if (_proverb.isNotEmpty)
          GlassCard(
            borderColor: XakameTheme.amber.withValues(alpha: 0.15),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('💡', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _proverb,
                    style: const TextStyle(
                      fontSize: 12,
                      color: XakameTheme.textSecondary,
                      height: 1.5,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () {
            HapticFeedback.mediumImpact();
            _stopSession();
          },
          icon: const Icon(Icons.stop_rounded, size: 18),
          label: const Text('Jooji'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white70,
            side: const BorderSide(color: Colors.white24),
            minimumSize: const Size(double.infinity, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildCompleted() {
    return Stack(
      children: [
        const Positioned.fill(child: ConfettiBurst()),
        Column(
          key: const ValueKey('completed'),
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 72)),
            const SizedBox(height: 20),
            const Text(
              'Waad Guulaysatay!',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Colors.greenAccent,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              '$_selectedMinutes daqiiqo oo qaali ah ayaad badbaadsatay!',
              style: const TextStyle(
                fontSize: 15,
                color: XakameTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            if (_proverb.isNotEmpty)
              GlassCard(
                borderColor: Colors.greenAccent.withValues(alpha: 0.3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('💡', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _proverb,
                        style: const TextStyle(
                          fontSize: 13,
                          color: XakameTheme.textSecondary,
                          height: 1.5,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 32),
            AnimatedPrimaryButton(
              text: 'Dib u bilow',
              icon: Icons.refresh_rounded,
              onPressed: _resetToIdle,
            ),
          ],
        ),
      ],
    );
  }
}
