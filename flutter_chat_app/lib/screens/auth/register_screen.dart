import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/color_constants.dart';
import '../../core/constants/route_constants.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/gradient_button.dart';
import '../../widgets/common/app_text_field.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(authNotifierProvider.notifier).register(
          email: _emailCtrl.text,
          password: _passCtrl.text,
          displayName: _nameCtrl.text.trim(),
        );

    final authState = ref.read(authNotifierProvider);
    authState.whenOrNull(
      error: (e, _) {
        String msg = e.toString();
        if (msg.contains('email-already-in-use')) {
          msg = 'This email is already registered.';
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authNotifierProvider) is AsyncLoading;

    ref.listen(authStateProvider, (_, next) {
      if (next.valueOrNull != null && mounted) context.go(AppRoutes.home);
    });

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.bgGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),

                  // Back button
                  IconButton(
                    onPressed: () => context.go(AppRoutes.login),
                    icon: const Icon(Icons.arrow_back_ios_new,
                        color: Colors.white),
                    padding: EdgeInsets.zero,
                  ),
                  const SizedBox(height: 24),

                  // ─── Header ─────────────────────────────────────────
                  const Text(
                    'Create Account 🚀',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Join ChatApp and start connecting',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55), fontSize: 15),
                  ),
                  const SizedBox(height: 36),

                  // ─── Display Name ───────────────────────────────────
                  AppTextField(
                    controller: _nameCtrl,
                    label: 'Display Name',
                    hint: 'How should we call you?',
                    prefixIcon: Icons.person_outline,
                    validator: AppValidators.displayName,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),

                  // ─── Email ──────────────────────────────────────────
                  AppTextField(
                    controller: _emailCtrl,
                    label: 'Email',
                    hint: 'you@example.com',
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.email_outlined,
                    validator: AppValidators.email,
                  ),
                  const SizedBox(height: 16),

                  // ─── Password ───────────────────────────────────────
                  AppTextField(
                    controller: _passCtrl,
                    label: 'Password',
                    hint: 'Min. 6 characters',
                    obscureText: _obscurePass,
                    prefixIcon: Icons.lock_outline,
                    validator: AppValidators.password,
                    suffixIcon: IconButton(
                      icon: Icon(
                          _obscurePass
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AppColors.textHint),
                      onPressed: () =>
                          setState(() => _obscurePass = !_obscurePass),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ─── Confirm Password ───────────────────────────────
                  AppTextField(
                    controller: _confirmPassCtrl,
                    label: 'Confirm Password',
                    hint: 'Repeat your password',
                    obscureText: _obscureConfirm,
                    prefixIcon: Icons.lock_outline,
                    validator: (val) {
                      if (val != _passCtrl.text) return 'Passwords do not match';
                      return AppValidators.password(val);
                    },
                    suffixIcon: IconButton(
                      icon: Icon(
                          _obscureConfirm
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AppColors.textHint),
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // ─── Register Button ────────────────────────────────
                  GradientButton(
                    label: 'Create Account',
                    isLoading: isLoading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 28),

                  // ─── Login Link ─────────────────────────────────────
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Already have an account? ',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5))),
                        GestureDetector(
                          onTap: () => context.go(AppRoutes.login),
                          child: const Text(
                            'Sign In',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
