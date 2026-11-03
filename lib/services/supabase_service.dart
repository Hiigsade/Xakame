import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../providers/app_provider.dart';

class SupabaseService {
  static const String supabaseUrl = 'https://snkeslupyzupffpmqaar.supabase.co';
  static const String supabaseAnonKey =
      'sb_publishable_xVZqXj81F1G5uKX-y1BBRQ_zbtEpBuu';

  static final SupabaseService _instance = SupabaseService._();
  factory SupabaseService() => _instance;
  SupabaseService._();

  bool _initialized = false;
  bool get isInitialized => _initialized;

  SupabaseClient get client => Supabase.instance.client;
  User? get currentUser => _initialized ? client.auth.currentUser : null;
  bool get isLoggedIn => currentUser != null;

  String get userPhone {
    if (!isLoggedIn) return '';
    final meta = currentUser?.userMetadata;
    return (meta?['phone'] as String?) ??
        currentUser?.email?.split('@').first ??
        '';
  }

  Future<void> init() async {
    if (_initialized) return;
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabaseAnonKey,
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Supabase initialization error: $e');
    }
  }

  /// Clean & normalize phone number for Somalia / International formats
  static String normalizePhone(String rawPhone) {
    var digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (!digits.startsWith('252') && digits.length <= 9) {
      digits = '252$digits';
    }
    return '+$digits';
  }

  static String _derivedEmail(String normalizedPhone) {
    final clean = normalizedPhone.replaceAll('+', '');
    return '$clean@xakame.app';
  }

  static String _derivedPassword(String pin) {
    return 'xakame_pin_$pin';
  }

  /// Sign Up with Phone Number + 4-digit PIN
  Future<AuthResponse> signUp({
    required String phone,
    required String pin,
    String? name,
  }) async {
    final normalized = normalizePhone(phone);
    final email = _derivedEmail(normalized);
    final password = _derivedPassword(pin);

    final response = await client.auth.signUp(
      email: email,
      password: password,
      data: {
        'phone': normalized,
        'full_name': name ?? 'Sxb',
      },
    );

    // Initial profile sync
    try {
      final userId = response.user?.id;
      if (userId != null) {
        await client.from('profiles').upsert({
          'id': userId,
          'phone': normalized,
          'full_name': name ?? 'Sxb',
          'updated_at': DateTime.now().toIso8601String(),
        });
      }
    } catch (_) {}

    return response;
  }

  /// Sign In with Phone Number + 4-digit PIN
  Future<AuthResponse> signIn({
    required String phone,
    required String pin,
  }) async {
    final normalized = normalizePhone(phone);
    final email = _derivedEmail(normalized);
    final password = _derivedPassword(pin);

    final response = await client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    return response;
  }

  /// Sign Out
  Future<void> signOut() async {
    if (!_initialized) return;
    await client.auth.signOut();
  }

  /// Sync local app rules & streak to Supabase cloud backup
  Future<void> syncCloudBackup(AppProvider provider) async {
    if (!isLoggedIn) return;
    final userId = currentUser!.id;

    try {
      // 1. Update Profile (Streak, Budget)
      await client.from('profiles').upsert({
        'id': userId,
        'phone': userPhone,
        'daily_budget_minutes': provider.dailyAppBudgetMinutes,
        'streak_days': provider.streakDays,
        'updated_at': DateTime.now().toIso8601String(),
      });

      // 2. Backup Blocked Apps and Limits
      await client.from('user_backups').upsert({
        'user_id': userId,
        'blocked_apps': provider.blockedAppPackages,
        'app_limits': provider.appLimits,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Cloud sync error: $e');
    }
  }

  /// Restore user settings from Supabase cloud backup
  Future<bool> restoreCloudBackup(AppProvider provider) async {
    if (!isLoggedIn) return false;
    final userId = currentUser!.id;

    try {
      final res = await client
          .from('user_backups')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (res != null) {
        final blocked = (res['blocked_apps'] as List?)?.cast<String>() ?? [];
        final limits = (res['app_limits'] as Map?)?.cast<String, dynamic>() ?? {};

        if (blocked.isNotEmpty) {
          await provider.setBlockedApps(blocked);
        }
        for (final entry in limits.entries) {
          final val = (entry.value as num?)?.toInt();
          if (val != null) {
            await provider.setAppLimit(entry.key, val);
          }
        }
        return true;
      }
    } catch (e) {
      debugPrint('Restore backup error: $e');
    }
    return false;
  }
}
