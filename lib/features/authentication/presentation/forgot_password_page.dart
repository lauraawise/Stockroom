import 'package:flutter/material.dart';
import '../../../core/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/section_panel.dart';

/// Halaman lupa kata sandi dua langkah: permintaan kode reset dan pembaruan kata sandi.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _emailFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _codeRequested = false;
  String? _statusMessage;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _requestCode() async {
    if (!_emailFormKey.currentState!.validate()) return;
    final deps = StockroomScope.of(context);
    setState(() {
      _errorMessage = null;
      _statusMessage = null;
    });
    try {
      final result = await deps.auth.forgotPassword(_emailController.text.trim());
      if (!mounted) return;
      setState(() {
        _codeRequested = true;
        _statusMessage = result.devResetCode != null
            ? '${result.message} (Kode dev: ${result.devResetCode})'
            : result.message;
        if (result.devResetCode != null) {
          _codeController.text = result.devResetCode!;
        }
      });
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    }
  }

  Future<void> _resetPassword() async {
    if (!_resetFormKey.currentState!.validate()) return;
    final deps = StockroomScope.of(context);
    setState(() => _errorMessage = null);
    try {
      await deps.auth.resetPassword(
        email: _emailController.text.trim(),
        resetCode: _codeController.text.trim(),
        newPassword: _passwordController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kata sandi berhasil direset. Silakan masuk.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = StockroomScope.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Lupa Kata Sandi')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: ListenableBuilder(
                listenable: deps.auth,
                builder: (context, _) {
                  final busy = deps.auth.isBusy;
                  return SectionPanel(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _codeRequested ? 'Atur Ulang Kata Sandi' : 'Reset Kata Sandi',
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _codeRequested
                              ? 'Masukkan kode reset 6 digit dan kata sandi baru Anda.'
                              : 'Masukkan email terdaftar untuk mendapatkan kode reset kata sandi.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (_statusMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.accentSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _statusMessage!,
                              style: const TextStyle(color: AppColors.primary, fontSize: 12.5),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (_errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.errorSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(color: AppColors.error, fontSize: 12.5),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (!_codeRequested)
                          Form(
                            key: _emailFormKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  validator: AppValidators.email,
                                  decoration: const InputDecoration(
                                    labelText: 'Email',
                                    prefixIcon: Icon(Icons.email_outlined, size: 20),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                FilledButton(
                                  onPressed: busy ? null : _requestCode,
                                  child: busy
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Text('Kirim Kode Reset'),
                                ),
                              ],
                            ),
                          )
                        else
                          Form(
                            key: _resetFormKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextFormField(
                                  controller: _codeController,
                                  validator: (v) => AppValidators.requiredField(v, 'Kode reset'),
                                  decoration: const InputDecoration(
                                    labelText: 'Kode Reset',
                                    prefixIcon: Icon(Icons.pin_outlined, size: 20),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: true,
                                  validator: AppValidators.password,
                                  decoration: const InputDecoration(
                                    labelText: 'Kata sandi baru',
                                    prefixIcon: Icon(Icons.lock_outline_rounded, size: 20),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                FilledButton(
                                  onPressed: busy ? null : _resetPassword,
                                  child: busy
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Text('Simpan Kata Sandi Baru'),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
