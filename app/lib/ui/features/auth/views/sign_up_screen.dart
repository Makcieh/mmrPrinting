import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_inputs.dart';

/// Screen 03: Sign Up (`Sign Up — MMR Printing`)
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final store = MmrScope.of(context);
    await store.signUp(
      fullName: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    context.go('/home');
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
                                  Text('Join MMR Printing', style: AppTypography.h3),
                                  Text(
                                    'Save print files, request quotes, and pick up locally.',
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
                  Text('Create account', style: AppTypography.h1),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Start a custom print quote or order from the ready-made shop.',
                    style: AppTypography.bodyMd,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppLabeledField(
                    label: 'Full name',
                    requiredField: true,
                    child: TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        hintText: 'Michael Alcantara',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Enter your full name.' : null,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppLabeledField(
                    label: 'Email',
                    requiredField: true,
                    child: TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'michael@example.com',
                      ),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? 'Enter a valid email address.'
                          : null,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppLabeledField(
                    label: 'Password',
                    requiredField: true,
                    child: TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        hintText: 'At least 6 characters',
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
                      validator: (v) => (v == null || v.length < 6)
                          ? 'Password must be at least 6 characters.'
                          : null,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(label: 'Create account', onPressed: _submit),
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
                    onPressed: () {
                      store.signIn(
                        email: 'michael@example.com',
                        password: 'google-oauth-demo',
                      );
                      context.go('/home');
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Already have an account?',
                          style: AppTypography.bodyMd,
                        ),
                        TextButton(
                          onPressed: () => context.go('/sign-in'),
                          child: const Text('Sign in'),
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
