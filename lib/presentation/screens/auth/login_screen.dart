import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/detection_controller.dart';
import '../../widgets/server_settings_dialog.dart';
import '../../widgets/ui_kit.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final auth = Get.find<AuthController>();
    final ok = await auth.login(_emailCtrl.text, _passCtrl.text);
    if (!mounted) return;

    if (ok) {
      Get.find<DetectionController>().clear();
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    } else {
      showSnack(context, auth.errorMessage.value ?? 'Gagal masuk ke akun.');
    }
  }

  void _google() {
    showInfoDialog(
      context,
      title: 'Masuk dengan Google',
      message: 'Masuk dengan Google belum tersedia di versi ini. Silakan masuk memakai email dan kata sandi, atau buat akun baru lewat "Daftar sekarang".',
    );
  }

  Future<void> _forgotPassword() async {
    final message = await showDialog<String>(
      context: context,
      builder: (_) => _ResetPasswordDialog(initialEmail: _emailCtrl.text),
    );
    if (!mounted || message == null) return;
    showSnack(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final authCtrl = Get.find<AuthController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  const Center(child: _BrandHeader()),
                  const SizedBox(height: 32),
                  const Text('Selamat datang kembali', style: Tx.title),
                  const SizedBox(height: 8),
                  const Text(
                    'Masuk untuk menjaga tanaman Anda tetap sehat dan produktif.',
                    style: Tx.body,
                  ),
                  const SizedBox(height: 24),
                  const Text('Email', style: Tx.label),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: Validators.validateEmail,
                    decoration: appInput(
                      hint: 'Masukkan email Anda',
                      icon: Icons.mail_outline_rounded,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text('Kata sandi', style: Tx.label),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _passCtrl,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    validator: Validators.validateLoginPassword,
                    decoration: appInput(
                      hint: 'Masukkan kata sandi',
                      icon: Icons.lock_outline_rounded,
                      suffix: IconButton(
                        tooltip: _obscure
                            ? 'Tampilkan kata sandi'
                            : 'Sembunyikan kata sandi',
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AppColors.muted,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _forgotPassword,
                      child: const Text(
                        'Lupa kata sandi?',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Obx(
                    () => PrimaryButton(
                      label: 'MASUK',
                      loading: authCtrl.isLoading.value,
                      onPressed: _submit,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: const [
                      Expanded(child: Divider(color: AppColors.divider)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text('atau masuk dengan', style: Tx.small),
                      ),
                      Expanded(child: Divider(color: AppColors.divider)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  OutlineActionButton(
                    label: 'Masuk dengan Google',
                    onPressed: _google,
                    leading: const Text(
                      'G',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Belum punya akun? ', style: Tx.body),
                      InkWell(
                        onTap: () =>
                            Navigator.of(context).pushNamed(AppRoutes.register),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Daftar sekarang',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        size: 15,
                        color: AppColors.muted,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Data kebun Anda tersimpan dengan aman',
                        style: Tx.small,
                      ),
                    ],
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

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        CircleAvatar(
          radius: 38,
          backgroundColor: AppColors.primary,
          child: Icon(Icons.eco_outlined, color: Colors.white, size: 42),
        ),
        SizedBox(height: 14),
        Text(
          'TANI PINTAR',
          style: TextStyle(
            fontSize: 24,
            letterSpacing: 3,
            fontWeight: FontWeight.w800,
            color: AppColors.header,
          ),
        ),
        SizedBox(height: 4),
        Text('Kenali penyakit. Rawat lebih tepat.', style: Tx.small),
      ],
    );
  }
}

class _ResetPasswordDialog extends StatefulWidget {
  final String initialEmail;
  const _ResetPasswordDialog({required this.initialEmail});

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  late final TextEditingController _email;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail.trim());
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final err =
        await Get.find<AuthController>().requestPasswordReset(_email.text);
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop(
          'Jika email terdaftar, tautan atur ulang kata sandi akan dikirim. Cek kotak masuk dan folder spam.');
    } else {
      setState(() {
        _busy = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Lupa kata sandi', style: Tx.h2),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan email akunmu. Tautan untuk membuat kata sandi baru akan dikirim ke email tersebut.',
              style: Tx.body,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: appInput(
                  hint: 'Email akun', icon: Icons.mail_outline_rounded),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!,
                  style: const TextStyle(
                      color: AppColors.roseText, fontSize: 12.5)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _busy ? null : _send,
          child: const Text('Kirim Tautan',
              style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
