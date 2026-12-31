import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../core/app_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isLogin = true;
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final name = _nameCtrl.text.trim();

    if (email.isEmpty || pass.isEmpty || (!_isLogin && name.isEmpty)) {
      setState(() => _error = 'Please fill in all required fields.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final app = context.read<AppProvider>();
      if (_isLogin) {
        await app.login(email, pass);
      } else {
        await app.register(name, email, pass);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.charcoal : AppColors.ivory;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;
    final ink = isDark ? AppColors.inkDark : AppColors.ink;
    final muted = isDark ? AppColors.mutedInkDark : AppColors.mutedInk;
    final accent = isDark ? AppColors.peachDark : AppColors.sage;
    final btnFg = isDark ? AppColors.charcoal : Colors.white;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.fromLTRB(28, 34, 28, 30),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Text(
                        '2027',
                        style: GoogleFonts.fraunces(
                          fontSize: 38,
                          fontWeight: FontWeight.w600,
                          color: ink,
                          height: 1.05,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: Text(
                        'LIFE SPACE',
                        style: GoogleFonts.manrope(
                          fontSize: 11.5,
                          letterSpacing: 2.4,
                          fontWeight: FontWeight.w700,
                          color: muted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),

                    // Sign In / Create Account pill toggle
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceAltLight,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _ModePill(
                              label: 'Sign In',
                              active: _isLogin,
                              isDark: isDark,
                              onTap: () => setState(() {
                                _isLogin = true;
                                _error = null;
                              }),
                            ),
                          ),
                          Expanded(
                            child: _ModePill(
                              label: 'Create Account',
                              active: !_isLogin,
                              isDark: isDark,
                              onTap: () => setState(() {
                                _isLogin = false;
                                _error = null;
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    if (!_isLogin) ...[
                      _fieldLabel('Full Name', ink),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nameCtrl,
                        style: GoogleFonts.manrope(color: ink, fontSize: 14),
                        decoration: _inputDeco('Nitya', Icons.person_outline_rounded, isDark, accent, muted, border),
                      ),
                      const SizedBox(height: 14),
                    ],

                    _fieldLabel('Email Address', ink),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      style: GoogleFonts.manrope(color: ink, fontSize: 14),
                      decoration: _inputDeco('you@example.com', Icons.mail_outline_rounded, isDark, accent, muted, border),
                    ),
                    const SizedBox(height: 14),

                    _fieldLabel('Password', ink),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _passCtrl,
                      obscureText: _obscure,
                      onSubmitted: (_) => _submit(),
                      style: GoogleFonts.manrope(color: ink, fontSize: 14),
                      decoration: _inputDeco(
                        'Enter your password',
                        Icons.lock_outline_rounded,
                        isDark,
                        accent,
                        muted,
                        border,
                        suffix: IconButton(
                          icon: Icon(
                            _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            size: 18,
                            color: muted,
                          ),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                    ),

                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          _error!,
                          style: GoogleFonts.manrope(
                            fontSize: 12.5,
                            color: Colors.redAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: btnFg,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        child: _loading
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2.2, color: btnFg),
                              )
                            : Text(
                                _isLogin ? 'Sign In' : 'Create Account',
                                style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 15),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text, Color ink) => Text(
        text,
        style: GoogleFonts.manrope(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      );

  InputDecoration _inputDeco(
    String hint,
    IconData icon,
    bool isDark,
    Color accent,
    Color muted,
    Color border, {
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.manrope(color: muted, fontSize: 13.5),
      prefixIcon: Icon(icon, size: 18, color: muted),
      suffixIcon: suffix,
      filled: true,
      fillColor: isDark ? AppColors.surfaceAltDark : AppColors.ivory,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: accent, width: 1.5),
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final String label;
  final bool active;
  final bool isDark;
  final VoidCallback onTap;

  const _ModePill({
    required this.label,
    required this.active,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = isDark ? AppColors.peachDark : AppColors.sage;
    final activeFg = isDark ? AppColors.charcoal : Colors.white;
    final inactiveFg = isDark ? AppColors.mutedInkDark : AppColors.mutedInk;

    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.manrope(
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active ? activeFg : inactiveFg,
            ),
          ),
        ),
      ),
    );
  }
}
