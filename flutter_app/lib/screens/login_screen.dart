import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/sky_widgets.dart';
import 'main_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userC = TextEditingController();
  final _passC = TextEditingController();
  bool _loading = false;
  bool _hide = true;
  String? _error;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ApiService.instance.login(_userC.text.trim(), _passC.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _userC.dispose();
    _passC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SkyBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  const SunLogo(size: 92),
                  const SizedBox(height: 14),
                  const Text(
                    'SkyPlan',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.4,
                      shadows: [Shadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 2))],
                    ),
                  ),
                  const SizedBox(height: 30),
                  AppCard(
                    radius: 28,
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('Selamat datang',
                              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 18),
                          TextFormField(
                            controller: _userC,
                            decoration: appInput('Username', icon: Icons.person_rounded),
                            textInputAction: TextInputAction.next,
                            validator: (v) =>
                                (v == null || v.trim().isEmpty) ? 'Username wajib diisi' : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passC,
                            obscureText: _hide,
                            decoration: appInput(
                              'Password',
                              icon: Icons.lock_rounded,
                              suffix: IconButton(
                                icon: Icon(
                                  _hide ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                  color: AppColors.inkSoft,
                                ),
                                onPressed: () => setState(() => _hide = !_hide),
                              ),
                            ),
                            onFieldSubmitted: (_) => _login(),
                            validator: (v) => (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFBE3E3),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: const Color(0xFFF0B4B4)),
                              ),
                              child: Row(children: [
                                const Icon(Icons.error_outline_rounded, color: Color(0xFFA32D2D)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(_error!, style: const TextStyle(color: Color(0xFFA32D2D))),
                                ),
                              ]),
                            ),
                          ],
                          const SizedBox(height: 20),
                          SunsetButton(
                            label: 'MASUK',
                            icon: Icons.login_rounded,
                            loading: _loading,
                            onPressed: _loading ? null : _login,
                          ),
                        ],
                      ),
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