import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/detection_controller.dart';
import '../../widgets/ui_kit.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final auth = Get.find<AuthController>();
    final ok = await auth.register(
      name: _nameCtrl.text,
      email: _emailCtrl.text,
      password: _passCtrl.text,
    );
    if (!mounted) return;

    if (ok) {
      Get.find<DetectionController>().clear();
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
    } else {
      showSnack(context, auth.errorMessage.value ?? 'Gagal mendaftar akun.');
    }
  }

  Widget _passwordSuffix(bool obscure, VoidCallback toggle) {
    return IconButton(
      tooltip: obscure ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
      icon: Icon(
        obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        color: AppColors.muted,
      ),
      onPressed: toggle,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authCtrl = Get.find<AuthController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.primary,
                      child: Icon(
                        Icons.eco_outlined,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    SizedBox(width: 12),
                    Text(
                      'TANI PINTAR',
                      style: TextStyle(
                        fontSize: 18,
                        letterSpacing: 2.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.header,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text('Buat akun baru', style: Tx.title),
                const SizedBox(height: 8),
                const Text(
                  'Daftar untuk menyimpan riwayat scan dan panduan perawatan kebun Anda.',
                  style: Tx.body,
                ),
                const SizedBox(height: 24),
                const Text('Nama lengkap', style: Tx.label),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: Validators.validateName,
                  decoration: appInput(
                    hint: 'Masukkan nama Anda',
                    icon: Icons.person_outline_rounded,
                  ),
                ),
                const SizedBox(height: 16),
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
                const SizedBox(height: 16),
                const Text('Kata sandi', style: Tx.label),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.next,
                  validator: Validators.validatePassword,
                  decoration: appInput(
                    hint: 'Minimal 8 karakter',
                    icon: Icons.lock_outline_rounded,
                    suffix: _passwordSuffix(
                      _obscure,
                      () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Ulangi kata sandi', style: Tx.label),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _confirmCtrl,
                  obscureText: _obscureConfirm,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  validator: (v) =>
                      Validators.validateConfirmPassword(v, _passCtrl.text),
                  decoration: appInput(
                    hint: 'Ketik ulang kata sandi',
                    icon: Icons.lock_outline_rounded,
                    suffix: _passwordSuffix(
                      _obscureConfirm,
                      () => setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Obx(
                  () => PrimaryButton(
                    label: 'DAFTAR SEKARANG',
                    loading: authCtrl.isLoading.value,
                    onPressed: _submit,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Sudah punya akun? ', style: Tx.body),
                    InkWell(
                      onTap: () => Navigator.of(context).maybePop(),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Masuk',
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
