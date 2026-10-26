import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/focus_session.dart';
import '../providers/app_provider.dart';
import '../services/proverb_service.dart';
import '../services/sound_service.dart';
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
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    _loadProverb();
  }

  void _loadProverb() {
    _proverb = ProverbService.random();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _startSession() {
    HapticFeedback.mediumImpact();
    final seconds = _selectedMinutes * 60;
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
          provider.storage.addSession(FocusSession(
            startTime: DateTime.now().subtract(Duration(minutes: _selectedMinutes)),
            durationMinutes: _selectedMinutes,
            goal: provider.goal.isNotEmpty ? provider.goal : 'Xakame',
            completed: true,
          ));
        } catch (_) {}
        setState(() => _state = _FocusState.completed);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _stopSession() {
    _timer?.cancel();
    AppSoundService.playClick();
    setState(() => _state = _FocusState.idle);
  }

  void _resetToIdle() {
    _timer?.cancel();
    _loadProverb();
    setState(() => _state = _FocusState.idle);
  }

  String _formatCountdown(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  double get _progress =>
      _totalSeconds > 0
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

  Widget _buildIdle() {
    return Column(
      key: const ValueKey('idle'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Xaaladda Foojignaanta',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: XakameTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Xakamee waqtigaaga. Ilaali ballantaada.',
          style: TextStyle(fontSize: 13, color: XakameTheme.textSecondary),
        ),
        const SizedBox(height: 36),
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
                                  color: XakameTheme.amber.withValues(alpha: 0.3),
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
        const SizedBox(height: 20),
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
        const Spacer(),
        AnimatedPrimaryButton(
          text: 'Bilow Xaaladda Xakamaha ($_selectedMinutes daq)',
          icon: Icons.shield_rounded,
          onPressed: _startSession,
        ),
        const SizedBox(height: 8),
      ],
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
                  style: TextStyle(fontSize: 12, color: XakameTheme.textSecondary),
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
              style: const TextStyle(fontSize: 15, color: XakameTheme.textSecondary),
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
