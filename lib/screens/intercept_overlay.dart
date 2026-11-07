import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../services/blocker_service.dart';
import '../services/sound_service.dart';
import '../theme/xakame_theme.dart';
import '../utils/pledge_normalizer.dart';
import '../widgets/shared_widgets.dart';

/// Hard Budget Lock Overlay – Replaces the 3-minute passive loophole with an active psychological barrier.
class InterceptOverlay extends StatefulWidget {
  final String packageName;
  final num todayUsageMs;
  final bool isSettingsBlocked;
  final bool isUninstallBlocked;

  const InterceptOverlay({
    super.key,
    this.packageName = '',
    this.todayUsageMs = 0,
    this.isSettingsBlocked = false,
    this.isUninstallBlocked = false,
  });

  @override
  State<InterceptOverlay> createState() => _InterceptOverlayState();
}

class _InterceptOverlayState extends State<InterceptOverlay> {
  static const String _strictPledge =
      'Waxaan ballan qaadayaa inaanan waqtigayga ku lumin app-kan, oo aan hadda ku laabto dantayda.';

  bool get _isSettings =>
      widget.isSettingsBlocked ||
      widget.packageName == 'com.android.settings' ||
      widget.packageName == 'com.google.android.settings';

  bool get _isUninstall =>
      widget.isUninstallBlocked ||
      widget.packageName.contains('packageinstaller');

  bool get _isStrictProtected => _isSettings || _isUninstall;

  void _showFrictionChallenge(BuildContext context) {
    // ZERO bypass/unlock loophole on protected Settings sub-screens or Uninstaller
    if (_isStrictProtected) return;

    final provider = context.read<AppProvider>();
    if (!provider.storage.canUnlockEmergencyPass()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Maanta waxaad isticmaashay 2-dii fursadood ee degdegga ah.',
          ),
          backgroundColor: XakameTheme.red,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _PledgeChallengeSheet(
        pledgeText: _strictPledge,
        onPledgeCompleted: () async {
          Navigator.pop(ctx);
          await provider.storage.incrementTodayEmergencyPassCount();
          final minutes = _isSettings ? 2 : 10;
          if (_isSettings) {
            await BlockerService.allowSettingsTemporarily(minutes * 60);
          }
          await BlockerService.grantEmergencyPass(widget.packageName, minutes);
          if (context.mounted) {
            Navigator.of(context, rootNavigator: true).pop();
          }
          await BlockerService.sendToBack(widget.packageName);
        },
      ),
    );
  }

  String _formatDuration(num milliseconds) {
    int totalMinutes = (milliseconds / (1000 * 60)).round();
    int hours = totalMinutes ~/ 60;
    int minutes = totalMinutes % 60;
    if (hours > 0) {
      return '$hours saac $minutes daq';
    } else {
      return '$minutes daqiiqo';
    }
  }

  @override
  void dispose() {
    unawaited(BlockerService.setOverlayVisible(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (context.mounted) {
            Navigator.of(context, rootNavigator: true).pop();
          }
          BlockerService.goToHome();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0F0F14),
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 30),

                  // Animated Red/Amber Shield Icon
                  Center(
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: XakameTheme.red.withValues(alpha: 0.15),
                        border: Border.all(
                          color: XakameTheme.red.withValues(alpha: 0.4),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: XakameTheme.red.withValues(alpha: 0.25),
                            blurRadius: 30,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.shield_rounded,
                        color: XakameTheme.red,
                        size: 46,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Headline
                  Text(
                    _isUninstall
                        ? 'Ma Tirtiri Kartid Xakame 🛡️'
                        : _isSettings
                        ? 'Waa La Ilaaliyay 🛡️'
                        : 'Xadkaagii Maanta Wuu Dhammaaday 🔒',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1.25,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),

                  if (_isUninstall)
                    const Text(
                      'Xakame wuxuu ilaalinayaa ballantaadii maanta. Ma tirtiri kartid app-ka inta Xaaladda Foojignaantu shaqaynayso ama xadkaagii maanta uu dhammaaday!',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white60,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    )
                  else if (_isSettings)
                    const Text(
                      'Ma beddeli kartid ogolaanshaha ama ma xiri kartid Xakame inta xadkaagu xiran yahay.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white60,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    )
                  else if (widget.todayUsageMs > 0)
                    Text(
                      'Waxaad maanta app-kan ku bixisay ${_formatDuration(widget.todayUsageMs)} oo ah xadkaagii maanta.',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.white60,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    )
                  else
                    const Text(
                      'Waxaad gaartay xadkaagii maanta ee barnaamijkan.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white60,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),

                  const SizedBox(height: 32),

                  // Spiritual / Reflection Card
                  GlassCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _isSettings
                                  ? Icons.lightbulb_outline_rounded
                                  : Icons.format_quote_rounded,
                              color: XakameTheme.amber,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _isSettings ? 'Talo degdeg ah:' : 'Xusuuso:',
                              style: const TextStyle(
                                color: XakameTheme.amber,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isUninstall
                              ? 'Xakame wuxuu u taagan yahay inuu difaaco ballanta aad naftaada la gashay. Ha u oggolaan damac daqiiqado ah inuu baabi\'iyo yoolkaaga.'
                              : _isSettings
                              ? 'Qaybaha kale ee Settings-ka moobilka (sida Display, Sound, Wi-Fi, ama Wallpaper) waad u isticmaali kartaa si xor ah mar kasta.'
                              : '«Waqtigu waa seef, haddii aadan goynin isagaa ku goynaya.»\n'
                                    'Ma waxaad doonaysaa inaad noloshaada ku dhammaysato daawashada dad kale oo tooda dhisaya?',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                            height: 1.5,
                            fontStyle: _isSettings
                                ? FontStyle.normal
                                : FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 36),

                  // Primary Choice: Go Home
                  AnimatedPrimaryButton(
                    text: _isStrictProtected
                        ? 'Ku Noqo (Ka Bax)'
                        : 'Ku Noqo Hawshaadii (Ka Bax)',
                    icon: _isStrictProtected
                        ? Icons.arrow_back_rounded
                        : Icons.home_rounded,
                    onPressed: () {
                      if (context.mounted) {
                        Navigator.of(context, rootNavigator: true).pop();
                      }
                      BlockerService.goToHome();
                    },
                  ),

                  // Friction Barrier: Active Unlock Pledge (ONLY for blocked apps, NEVER on Settings/Uninstall)
                  if (!_isStrictProtected) ...[
                    const SizedBox(height: 20),
                    Builder(
                      builder: (btnCtx) {
                        final provider = btnCtx.watch<AppProvider>();
                        final count = provider.storage
                            .getTodayEmergencyPassCount();
                        final canUnlock = count < 2;

                        return Center(
                          child: TextButton.icon(
                            onPressed: () => _showFrictionChallenge(btnCtx),
                            icon: Icon(
                              canUnlock
                                  ? Icons.lock_open_rounded
                                  : Icons.lock_rounded,
                              size: 16,
                              color: canUnlock
                                  ? Colors.white38
                                  : Colors.white24,
                            ),
                            label: Text(
                              canUnlock
                                  ? 'Furitaan Degdeg ah (Xaalad Daruuri ah) • ${2 - count} haray'
                                  : 'Fursadihii maanta way dhammaadeen (2/2)',
                              style: TextStyle(
                                color: canUnlock
                                    ? Colors.white38
                                    : Colors.white24,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                decoration: canUnlock
                                    ? TextDecoration.underline
                                    : TextDecoration.none,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The Active Psychological Friction Sheet: Forces the user to type a strict Somali pledge without errors.
class _PledgeChallengeSheet extends StatefulWidget {
  final String pledgeText;
  final VoidCallback onPledgeCompleted;

  const _PledgeChallengeSheet({
    required this.pledgeText,
    required this.onPledgeCompleted,
  });

  @override
  State<_PledgeChallengeSheet> createState() => _PledgeChallengeSheetState();
}

class _PledgeChallengeSheetState extends State<_PledgeChallengeSheet> {
  final TextEditingController _controller = TextEditingController();
  bool _isExactMatch = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_validate);
  }

  @override
  void dispose() {
    _controller.removeListener(_validate);
    _controller.dispose();
    super.dispose();
  }

  void _validate() {
    final matched = PledgeNormalizer.isMatch(
      _controller.text,
      widget.pledgeText,
    );
    if (matched != _isExactMatch) {
      setState(() => _isExactMatch = matched);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inputLen = _controller.text.trim().length;
    final targetLen = widget.pledgeText.trim().length;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF191920),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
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
            const SizedBox(height: 18),
            const Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: XakameTheme.amber,
                  size: 22,
                ),
                SizedBox(width: 8),
                Text(
                  'Xannibaadda Go\'aanka (Friction)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Si aadan u jabin ballantaada adigoon ka fikirin, qor weedhan hoose:',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white60,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),

            // Target Pledge Box
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: XakameTheme.amber.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                widget.pledgeText,
                style: const TextStyle(
                  color: XakameTheme.amber,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Text Input
            TextField(
              controller: _controller,
              maxLines: 4,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Halkan ku qor weedha kore...',
                hintStyle: const TextStyle(color: Colors.white30, fontSize: 12),
                filled: true,
                fillColor: Colors.black26,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: _isExactMatch ? Colors.green : Colors.white12,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: _isExactMatch ? Colors.green : XakameTheme.amber,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Match Progress
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isExactMatch
                      ? '✅ Weedhu 100% way saxan tahay'
                      : 'Weli way dhiman tahay',
                  style: TextStyle(
                    fontSize: 11,
                    color: _isExactMatch ? Colors.green : Colors.white38,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '$inputLen / $targetLen xaraf',
                  style: const TextStyle(fontSize: 11, color: Colors.white38),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Unlock button
            ElevatedButton(
              onPressed: _isExactMatch
                  ? () {
                      AppSoundService.playSuccess();
                      widget.onPledgeCompleted();
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber[800],
                disabledBackgroundColor: Colors.white12,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                _isExactMatch
                    ? 'Fur 10 Daqiiqo oo Degdeg Ah'
                    : 'Qor weedha kore si uu u furmo',
                style: TextStyle(
                  color: _isExactMatch ? Colors.white : Colors.white24,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
