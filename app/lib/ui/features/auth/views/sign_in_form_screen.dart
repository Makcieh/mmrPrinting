import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';

/// Screen 02: Sign In Form (`Sign In Form — MMR Printing`)
class SignInFormScreen extends StatefulWidget {
  const SignInFormScreen({super.key});

  @override
  State<SignInFormScreen> createState() => _SignInFormScreenState();
}

class _SignInFormScreenState extends State<SignInFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'michael@example.com');
  final _passwordController = TextEditingController(text: 'mmrprint2026');
  bool _obscurePassword = true;
  bool _showForgotHint = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit({bool asAdmin = false}) async {
    if (!asAdmin && !(_formKey.currentState?.validate() ?? false)) return;
    final store = MmrScope.of(context);
    await store.signIn(
      email: asAdmin ? 'admin@mmrprinting.ph' : _emailController.text,
      password: _passwordController.text,
      asAdmin: asAdmin,
    );
    if (!mounted) return;
    context.go(store.isAdminMode ? '/admin/orders' : '/home');
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);

    return Scaffold(
      body: SafeArea(
        child: MobileSafeBody(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppIconButton(
                        icon: Icons.arrow_back,
                        tooltip: 'Back',
                        onPressed: () =>
                            context.canPop() ? context.pop() : context.go('/welcome'),
                      ),
                      const AppStatusBadge(
                        label: 'Apokon, Tagum',
                        icon: Icons.location_on_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const MmrBrandMark(size: 36),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Welcome back', style: AppTypography.h3),
                                  Text(
                                    '3D prototypes & custom tees printed locally.',
                                    style: AppTypography.bodySm,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const Wrap(
                          spacing: AppSpacing.sm,
                          children: [
                            AppStatusBadge(
                              label: '3D Models',
                              tone: AppBadgeTone.accent,
                              icon: Icons.view_in_ar_outlined,
                            ),
                            AppStatusBadge(
                              label: 'Custom Tees',
                              tone: AppBadgeTone.neutral,
                              icon: Icons.checkroom_outlined,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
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
                        hintText: 'michael@example.com',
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
                        style: AppTypography.labelSm.copyWith(
                          color: AppColors.accent,
                        ),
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
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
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
                  if (_showForgotHint) ...[
                    const SizedBox(height: AppSpacing.md),
                    const AppInlineAlertBanner(
                      icon: Icons.mark_email_read_outlined,
                      message:
                          'Enter your email above and we will send a sign-in link to your inbox.',
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(label: 'Sign in', onPressed: _submit),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: Text('or', style: AppTypography.bodySm),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: 'Continue with Google',
                    tone: AppButtonTone.secondary,
                    leadingIcon: Icons.account_circle_outlined,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: 'Sign in as Studio Admin',
                    tone: AppButtonTone.tertiary,
                    leadingIcon: Icons.admin_panel_settings_outlined,
                    onPressed: () => _submit(asAdmin: true),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Center(
                    child: Column(
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'New to MMR Printing?',
                              style: AppTypography.bodyMd,
                            ),
                            TextButton(
                              onPressed: () => context.push('/sign-up'),
                              child: const Text('Create account'),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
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
            ),
          ),
        ),
      ),
    );
  }
}
