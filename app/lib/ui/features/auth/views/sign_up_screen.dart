import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../core/motion/app_motion_widgets.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';
import '../../../core/widgets/app_vfx_headers.dart';
import '../../../core/widgets/terms_conditions_sheet.dart';
import 'auth_adaptive_shell.dart';

/// Screen 03: Sign Up (`Sign Up — MMR Printing`)
/// Adapts between Stitch vertical atmospheric sheet (`< 860px`) and 2-column
/// split desktop workspace (`>= 860px`).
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
  bool _acceptedTerms = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acceptedTerms) {
      setState(
        () => _errorMessage =
            'Please read and agree to the MMR Printing Terms & Conditions before creating your account.',
      );
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final store = MmrScope.of(context);
    final error = await store.signUp(
      fullName: _nameController.text,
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
    context.go('/home');
  }

  Widget _buildFormContent(BuildContext context, MmrStore store) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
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
              decoration: const InputDecoration(hintText: 'Michael Alcantara'),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Enter your full name.'
                  : null,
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
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (v) => (v == null || v.length < 6)
                  ? 'Password must be at least 6 characters.'
                  : null,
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
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Checkbox(
                value: _acceptedTerms,
                onChanged: (v) => setState(() {
                  _acceptedTerms = v ?? false;
                  if (_acceptedTerms) _errorMessage = null;
                }),
              ),
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('I agree to the ', style: AppTypography.bodySm),
                    InkWell(
                      onTap: () => showTermsAndConditionsSheet(context),
                      child: Text(
                        'Terms & Conditions',
                        style: AppTypography.labelSm.copyWith(
                          color: AppColors.accent,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: _isSubmitting ? 'Creating account...' : 'Create account',
            onPressed: _isSubmitting ? null : _submit,
          ),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Already have an account?', style: AppTypography.bodyMd),
                TextButton(
                  onPressed: () => context.go('/sign-in'),
                  child: const Text('Sign in'),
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
            eyebrow: 'Join MMR Printing',
            headline: 'Save print files, request quotes, and pick up locally.',
            subtitle:
                'Build your personal STL & apparel library and track every proof from Apokon Studio.',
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
                            const MmrGlowingEmblem(size: 100),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'JOIN MMR PRINTING',
                              style: AppTypography.labelSm.copyWith(
                                color: AppColors.vfxIce,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Save print files, request quotes, and pick up locally.',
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
