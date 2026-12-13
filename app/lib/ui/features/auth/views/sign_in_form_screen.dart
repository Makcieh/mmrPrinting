import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../core/motion/app_motion_widgets.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';
import '../../../core/widgets/app_vfx_headers.dart';
import 'auth_adaptive_shell.dart';

/// Screen 02: Sign In Form (`Sign In Form — MMR Printing`)
/// Adapts between Stitch vertical atmospheric sheet (`< 860px`) and 2-column
/// split desktop workspace (`>= 860px`).
class SignInFormScreen extends StatefulWidget {
  const SignInFormScreen({super.key});

  @override
  State<SignInFormScreen> createState() => _SignInFormScreenState();
}

class _SignInFormScreenState extends State<SignInFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _showForgotHint = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final store = MmrScope.of(context);
    final error = await store.signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = error;
      });
      return;
    }
    setState(() => _isSubmitting = false);
    context.go(store.isAdminMode ? '/admin/dashboard' : '/home');
  }

  Widget _buildFormContent(BuildContext context, MmrStore store) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Sign in', style: AppTypography.h1),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Access your saved 3D models, custom tee proofs, and active print quotes.',
            style: AppTypography.bodyMd,
          ),
          const SizedBox(height: AppSpacing.xl),
          AppLabeledField(
            label: 'Email',
            requiredField: true,
            child: TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'you@example.com',
              ),
              validator: (v) {
                if (v == null || !v.contains('@')) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppLabeledField(
            label: 'Password',
            requiredField: true,
            trailingLabelAction: TextButton(
              onPressed: () {
                setState(() => _showForgotHint = true);
                showAppToast(
                  context,
                  'Sign-in link sent if account exists for ${_emailController.text}.',
                );
              },
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Forgot password?',
                style: AppTypography.labelSm.copyWith(color: AppColors.accent),
              ),
            ),
            child: TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                hintText: 'Enter your password',
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (v) {
                if (v == null || v.length < 4) {
                  return 'Enter your password.';
                }
                return null;
              },
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppInlineAlertBanner(
              icon: Icons.error_outline,
              isWarning: true,
              message: _errorMessage!,
            ),
          ],
          if (_showForgotHint) ...[
            const SizedBox(height: AppSpacing.md),
            const AppInlineAlertBanner(
              icon: Icons.mark_email_read_outlined,
              message:
                  'Enter your email above and we will send a sign-in link to your inbox.',
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: _isSubmitting ? 'Signing in...' : 'Sign in',
            onPressed: _isSubmitting ? null : _submit,
          ),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: Column(
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('New to MMR Printing?', style: AppTypography.bodyMd),
                    TextButton(
                      onPressed: () => context.push('/sign-up'),
                      child: const Text('Create account'),
                    ),
                  ],
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Just browsing?', style: AppTypography.bodySm),
                    TextButton(
                      onPressed: () {
                        store.continueAsGuest();
                        context.go('/home');
                      },
                      child: const Text('Continue as Guest'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 860) {
          return DesktopAuthSplitLayout(
            eyebrow: 'Welcome back',
            headline: '3D prototypes & custom tees printed locally.',
            subtitle:
                'Sign in to review proofs, manage active prints, and pick up right at our Apokon, Tagum studio.',
            topLeftAction: MmrGlassIconButton(
              icon: Icons.arrow_back,
              tooltip: 'Back',
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/welcome'),
            ),
            formPanel: _buildFormContent(context, store),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.vfxAbyss,
          body: MmrVfxFullBackdrop(
            child: SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.sm,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          MmrGlassIconButton(
                            icon: Icons.arrow_back,
                            tooltip: 'Back',
                            onPressed: () => context.canPop()
                                ? context.pop()
                                : context.go('/welcome'),
                          ),
                          Text(
                            'Apokon, Tagum',
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.vfxIce,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppEntrance(
                      index: 0,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.sm,
                          AppSpacing.lg,
                          AppSpacing.xl,
                        ),
                        child: Column(
                          children: [
                            const MmrGlowingEmblem(size: 108),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'WELCOME BACK',
                              style: AppTypography.labelSm.copyWith(
                                color: AppColors.vfxIce,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '3D prototypes & custom tees printed locally.',
                              textAlign: TextAlign.center,
                              style: AppTypography.bodyMd.copyWith(
                                color:
                                    AppColors.onDark.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppRadius.xl),
                        ),
                        boxShadow: AppShadows.overlay,
                      ),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.xl,
                        AppSpacing.xl,
                        AppSpacing.xl,
                        AppSpacing.xxl,
                      ),
                      child: _buildFormContent(context, store),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
