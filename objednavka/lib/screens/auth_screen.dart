import 'dart:io';
import 'package:flutter/material.dart';

import '../services.dart';
import '../theme.dart';
import '../models.dart';
import '../session_store.dart';

import 'orders/orders_screen.dart';
import 'rezervo_entry_screen.dart';

class AuthScreen extends StatefulWidget {
  final Color primaryColor;

  const AuthScreen({
    super.key,
    required this.primaryColor,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _authService = AuthService();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  bool _isRegister = false;
  bool _loading = false;
  String? _error;
  bool _showPassword = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final name = _nameController.text.trim();

    if (email.isEmpty || password.isEmpty || (_isRegister && name.isEmpty)) {
      setState(() => _error = 'Vyplň email, heslo a názov (pri registrácii).');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (_isRegister) {
        final ok = await _authService.register(
          name: name,
          email: email,
          password: password,
          role: 'prevádzka',
          primaryColorHex: '#6366F1',
        );

        if (!mounted) return;

        if (!ok) {
          setState(() => _error = 'Registrácia zlyhala. Skús iný email alebo neskôr.');
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Účet bol vytvorený, môžeš sa prihlásiť.')),
          );
          setState(() => _isRegister = false);
        }
      } else {
        final AuthResult? result = await _authService.login(
          email: email,
          password: password,
        );

        if (!mounted) return;

        if (result == null) {
          setState(() => _error = 'Nesprávny email alebo heslo.');
          return;
        }

        final primaryHex = result.primaryColorHex.isNotEmpty ? result.primaryColorHex : '#6366F1';

        await SessionStore.save(
          token: result.token,
          userId: result.userId,
          name: result.name,
          role: result.role,
          primaryHex: primaryHex,
        );

        final primaryColor = parseHexColor(primaryHex);

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (ctx) => Container(
              decoration: const BoxDecoration(gradient: kBackgroundGradient),
              child: OrdersScreen(
                userId: result.userId,
                token: result.token,
                userName: result.name,
                role: result.role,
                onLogout: () async {
                  await SessionStore.clear();
                  if (!ctx.mounted) return;

                  Navigator.of(ctx).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => RezervoEntryScreen(primaryColor: primaryColor),
                    ),
                    (route) => false,
                  );
                },
              ),
            ),
          ),
        );
      }
    } on HandshakeException catch (e) {
      if (!mounted) return;
      setState(() => _error = 'SSL problém (certifikát): ${e.message}');
    } on SocketException catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Sieťový problém: ${e.message}');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Chyba: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _dec({
    required String label,
    String? hint,
    IconData? icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: widget.primaryColor, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = widget.primaryColor;

    return Scaffold(
      // ✅ už nie transparent => žiadne čierne pozadie spodku
      backgroundColor: const Color(0xFF0B1220),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Container(
          // ✅ gradient pozadie priamo tu (nezávislé od parenta)
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF0B1220),
                primary.withOpacity(0.22),
                const Color(0xFF111827),
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: Colors.white.withOpacity(0.10),
                          border: Border.all(color: Colors.white.withOpacity(0.18)),
                        ),
                        child: const Icon(Icons.auto_awesome_rounded, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Rezervo',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white.withOpacity(0.18)),
                        ),
                        child: Row(
                          children: [
                            _SegBtn(
                              label: 'Login',
                              selected: !_isRegister,
                              onTap: _loading
                                  ? null
                                  : () => setState(() {
                                        _isRegister = false;
                                        _error = null;
                                      }),
                            ),
                            _SegBtn(
                              label: 'Register',
                              selected: _isRegister,
                              onTap: _loading
                                  ? null
                                  : () => setState(() {
                                        _isRegister = true;
                                        _error = null;
                                      }),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            color: Colors.white.withOpacity(0.96),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.12),
                                blurRadius: 32,
                                offset: const Offset(0, 18),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isRegister ? 'Vytvor účet' : 'Prihlás sa',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF111827),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _isRegister
                                    ? 'Založ si profil prevádzky za pár sekúnd.'
                                    : 'Pokračuj do objednávok a zákazníkov.',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                              const SizedBox(height: 16),

                              if (_isRegister) ...[
                                TextField(
                                  controller: _nameController,
                                  textInputAction: TextInputAction.next,
                                  decoration: _dec(
                                    label: 'Názov prevádzky',
                                    hint: 'napr. Tradičné kaderníctvo',
                                    icon: Icons.storefront_rounded,
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],

                              TextField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                decoration: _dec(
                                  label: 'Email',
                                  hint: 'napr. info@firma.sk',
                                  icon: Icons.alternate_email_rounded,
                                ),
                              ),
                              const SizedBox(height: 12),

                              TextField(
                                controller: _passwordController,
                                obscureText: !_showPassword,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _loading ? null : _submit(),
                                decoration: _dec(
                                  label: 'Heslo',
                                  hint: '••••••••',
                                  icon: Icons.lock_rounded,
                                  suffix: IconButton(
                                    onPressed: () => setState(() => _showPassword = !_showPassword),
                                    icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 12),

                              if (_error != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEE2E2),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.error_outline, color: Color(0xFFB91C1C), size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _error!,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFFB91C1C),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],

                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: FilledButton(
                                  onPressed: _loading ? null : _submit,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                  child: _loading
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : Text(
                                          _isRegister ? 'Vytvoriť účet' : 'Prihlásiť sa',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                ),
                              ),

                              const SizedBox(height: 10),

                              Center(
                                child: TextButton(
                                  onPressed: _loading
                                      ? null
                                      : () => setState(() {
                                            _isRegister = !_isRegister;
                                            _error = null;
                                          }),
                                  child: Text(
                                    _isRegister ? 'Už máš účet? Prihlás sa' : 'Nemáš účet? Vytvor si ho',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: primary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),
                  Text(
                    '© Rezervo',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.70),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SegBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _SegBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected ? Colors.white : Colors.transparent,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: selected ? const Color(0xFF111827) : Colors.white,
          ),
        ),
      ),
    );
  }
}
