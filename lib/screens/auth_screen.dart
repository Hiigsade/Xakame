import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../screens/home_screen.dart';
import '../services/sound_service.dart';
import '../services/supabase_service.dart';
import '../theme/xakame_theme.dart';
import '../widgets/shared_widgets.dart';

class AuthScreen extends StatefulWidget {
  final bool isFromOnboarding;

  const AuthScreen({
    super.key,
    this.isFromOnboarding = true,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();
  final _pinFocusNode = FocusNode();

  bool _isSignUp = false;
  bool _isLoading = false;
  String _pin = '';
  String? _errorMessage;

  @override
  void dispose() {
    _phoneController.dispose();
    _nameController.dispose();
    _pinFocusNode.dispose();
    super.dispose();
  }

  void _onDigitPressed(String digit) {
    if (_pin.length >= 4) return;
    HapticFeedback.lightImpact();
    AppSoundService.playClick();
    setState(() {
      _pin += digit;
      _errorMessage = null;
    });

    if (_pin.length == 4 && _phoneController.text.trim().isNotEmpty) {
      _submit();
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _errorMessage = null;
    });
  }

  void _onClear() {
    if (_pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin = '';
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    final phone = _phoneController.text.trim();
    if (phone.length < 7) {
      setState(() => _errorMessage = 'Fadlan geli lambar taleefan oo sax ah.');
      return;
    }
    if (_pin.length < 4) {
      setState(() => _errorMessage = 'Fadlan geli 4-ta lambar ee PIN-kaaga.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final provider = context.read<AppProvider>();
    final supabase = SupabaseService();

    try {
      if (_isSignUp) {
        await supabase.signUp(
          phone: phone,
          pin: _pin,
          name: _nameController.text.trim().isNotEmpty
              ? _nameController.text.trim()
              : (provider.userName.isNotEmpty ? provider.userName : 'Sxb'),
        );
      } else {
        await supabase.signIn(
          phone: phone,
          pin: _pin,
        );
      }

      // Sync or restore cloud backup
      await supabase.syncCloudBackup(provider);
      await supabase.restoreCloudBackup(provider);

      AppSoundService.playSuccess();

      if (!mounted) return;
      if (widget.isFromOnboarding) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
      } else {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isSignUp
                  ? 'Akoonkaaga si guul leh baa loo abuuray! 🎉'
                  : 'Ku soo dhawoow Xakame! 🚀',
            ),
            backgroundColor: XakameTheme.green,
          ),
        );
      }
    } catch (e) {
      setState(() {
        final err = e.toString().toLowerCase();
        if (err.contains('invalid login') || err.contains('invalid credentials')) {
          _errorMessage = 'Lambarka ama PIN-ka ayaa khaldan. Fadlan hubi.';
        } else if (err.contains('already registered') || err.contains('user already exists')) {
          _errorMessage = 'Lambarkan hore ayaa loo diiwaangeliyay. Fadlan "Gal" dooro.';
        } else {
          _errorMessage = 'Khalad ayaa dhacay: Fadlan hubi internet-kaaga ama iskuday mar kale.';
        }
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _skip() {
    AppSoundService.playClick();
    if (widget.isFromOnboarding) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (route) => false,
      );
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F14),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Bar with Skip Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (!widget.isFromOnboarding)
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white70, size: 20),
                      onPressed: () => Navigator.pop(context),
                    )
                  else
                    const SizedBox(width: 40),
                  TextButton(
                    onPressed: _skip,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white54,
                    ),
                    child: const Text(
                      'Hadda Ka Gudub ➔',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Shield Cloud Icon
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: XakameTheme.amber.withValues(alpha: 0.12),
                    border: Border.all(
                      color: XakameTheme.amber.withValues(alpha: 0.35),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: XakameTheme.amber.withValues(alpha: 0.2),
                        blurRadius: 28,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.cloud_sync_rounded,
                    color: XakameTheme.amber,
                    size: 40,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Title
              Text(
                _isSignUp ? 'Abuur Akoonka Xakame 🛡️' : 'Ku Soo Dhawoow Xakame 🔐',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _isSignUp
                    ? 'Ku xiro lambarkaaga si xadkaagu iyo joogtayntaadu ugu badbaadaan cloud-ka.'
                    : 'Geli lambarkaaga iyo 4-ta lambar ee PIN-kaaga si aad u gasho akoonkaaga.',
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.white60,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 24),

              // Switch Tab (Sign In vs Sign Up)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E26),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          AppSoundService.playClick();
                          setState(() {
                            _isSignUp = false;
                            _errorMessage = null;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: !_isSignUp ? XakameTheme.amber : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Gal Akoonka',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: !_isSignUp ? Colors.black : Colors.white60,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          AppSoundService.playClick();
                          setState(() {
                            _isSignUp = true;
                            _errorMessage = null;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _isSignUp ? XakameTheme.amber : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Sameyso Akoon',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _isSignUp ? Colors.black : Colors.white60,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Glass Card containing inputs
              GlassCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Optional Name field if signing up
                    if (_isSignUp) ...[
                      const Text(
                        'Magacaaga (Ikhtiyaari)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nameController,
                        style: const TextStyle(color: Colors.white, fontSize: 15),
                        decoration: InputDecoration(
                          hintText: 'Tusaale: Axmed',
                          hintStyle: const TextStyle(color: Colors.white30, fontSize: 14),
                          filled: true,
                          fillColor: const Color(0xFF14141B),
                          prefixIcon: const Icon(Icons.person_outline, color: Colors.white38, size: 20),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.white12),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.white12),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: XakameTheme.amber),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Phone Number Input
                    const Text(
                      'Lambarka Taleefanka',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF14141B),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                            decoration: const BoxDecoration(
                              border: Border(right: BorderSide(color: Colors.white12)),
                            ),
                            child: const Row(
                              children: [
                                Text('🇸🇴', style: TextStyle(fontSize: 16)),
                                SizedBox(width: 6),
                                Text(
                                  '+252',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                              ),
                              decoration: const InputDecoration(
                                hintText: '61 XXXXXXX',
                                hintStyle: TextStyle(
                                  color: Colors.white24,
                                  fontSize: 15,
                                  letterSpacing: 1.0,
                                ),
                                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // 4-Digit PIN Indicator
                    Center(
                      child: Text(
                        _isSignUp ? 'Dooro 4 Lambar oo PIN ah' : 'Geli 4-taada Lambar ee PIN-ka',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(4, (index) {
                        final isFilled = index < _pin.length;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isFilled ? XakameTheme.amber : Colors.transparent,
                            border: Border.all(
                              color: isFilled ? XakameTheme.amber : Colors.white30,
                              width: 2,
                            ),
                            boxShadow: isFilled
                                ? [
                                    BoxShadow(
                                      color: XakameTheme.amber.withValues(alpha: 0.5),
                                      blurRadius: 10,
                                      spreadRadius: 1,
                                    ),
                                  ]
                                : [],
                          ),
                        );
                      }),
                    ),

                    // Error Message
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: XakameTheme.red.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: XakameTheme.red.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, color: XakameTheme.red, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(color: XakameTheme.red, fontSize: 12, height: 1.3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),

                    // Numeric Keypad
                    _buildNumericKeypad(),

                    const SizedBox(height: 20),

                    // Submit CTA
                    ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: XakameTheme.amber,
                        foregroundColor: Colors.black,
                        disabledBackgroundColor: XakameTheme.amber.withValues(alpha: 0.4),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.black,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _isSignUp ? 'Abuur Akoon & Badbaadi' : 'Gal Akoonka',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.arrow_forward_rounded, size: 18),
                              ],
                            ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Security Trust Note
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline_rounded, color: Colors.white.withValues(alpha: 0.3), size: 14),
                    const SizedBox(width: 6),
                    Text(
                      'Xogtaadu waa mid sir ah oo la dhowrayo.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumericKeypad() {
    return Column(
      children: [
        Row(
          children: [
            _buildKeypadButton('1'),
            _buildKeypadButton('2'),
            _buildKeypadButton('3'),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _buildKeypadButton('4'),
            _buildKeypadButton('5'),
            _buildKeypadButton('6'),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _buildKeypadButton('7'),
            _buildKeypadButton('8'),
            _buildKeypadButton('9'),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _buildKeypadAction(
              icon: Icons.clear_all_rounded,
              onTap: _onClear,
            ),
            _buildKeypadButton('0'),
            _buildKeypadAction(
              icon: Icons.backspace_outlined,
              onTap: _onBackspace,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKeypadButton(String digit) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Material(
          color: const Color(0xFF191922),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => _onDigitPressed(digit),
            borderRadius: BorderRadius.circular(14),
            splashColor: XakameTheme.amber.withValues(alpha: 0.2),
            highlightColor: XakameTheme.amber.withValues(alpha: 0.1),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              child: Text(
                digit,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadAction({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              child: Icon(
                icon,
                color: Colors.white54,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
