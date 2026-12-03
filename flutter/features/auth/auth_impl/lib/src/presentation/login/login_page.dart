import 'dart:async';

import 'package:auth_impl/src/l10n/auth_translations.g.dart';
import 'package:auth_impl/src/presentation/login/bloc/login_bloc.dart';
import 'package:auth_impl/src/presentation/login/bloc/login_event.dart';
import 'package:auth_impl/src/presentation/login/bloc/login_state.dart';
import 'package:auth_impl/src/router/auth_router.dart';
import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:locale_core/locale_core.dart' as app_l10n;
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

/// Login page for authentication.
@RoutePage()
class const LoginPage({super.key}) extends StatefulWidget {
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState() extends State<LoginPage> {
  // Never prefill credentials. These controllers start empty in every build
  // mode: a prefilled `test@example.com`/`password123` used to ship here
  // unconditionally, including in release builds (Archipelago-v2jw).
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n;
    final colors = context.colors;
    final typography = context.typography;

    // LoginBloc comes from AuthShellPage, which owns and closes it.
    return BlocConsumer<LoginBloc, LoginState>(
      listenWhen: (previous, current) =>
          previous.isSuccess != current.isSuccess ||
          previous.error != current.error,
      listener: (context, state) {
        if (state.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Login failed: ${state.error}')),
          );
        }
      },
      builder: (context, state) => _buildScaffold(
        context: context,
        l10n: l10n,
        colors: colors,
        typography: typography,
        isSubmitting: state.isSubmitting,
        emailError: state.emailError,
        passwordError: state.passwordError,
        onEmailChanged: (email) =>
            context.read<LoginBloc>().add(LoginEvent.emailChanged(email)),
        onPasswordChanged: (password) =>
            context.read<LoginBloc>().add(LoginEvent.passwordChanged(password)),
        onLogin: () =>
            context.read<LoginBloc>().add(const LoginEvent.loginSubmitted()),
      ),
    );
  }

  Widget _buildScaffold({
    required BuildContext context,
    required AuthTranslations l10n,
    required P24ColorExtension colors,
    required P24TypographyExtension typography,
    required bool isSubmitting,
    required String? emailError,
    required String? passwordError,
    required void Function(String) onEmailChanged,
    required void Function(String) onPasswordChanged,
    required VoidCallback onLogin,
  }) => Scaffold(
    appBar: AppBar(
      title: Text(l10n.login.title),
      backgroundColor: Colors.transparent,
      elevation: 0,
      actions: [
        // Locale toggle for testing
        TextButton.icon(
          onPressed: () {
            final currentLocale = LocaleSettings.currentLocale;
            final newLocale = currentLocale == AuthLocale.en
                ? AuthLocale.id
                : AuthLocale.en;
            // Sync auth-scoped translations immediately...
            LocaleSettings.setLocale(newLocale);
            // ...and propagate app-wide through AppLocaleController, which
            // is the only thing that also writes the choice to disk.
            // Calling app_l10n.LocaleSettings.setLocale directly would look
            // identical in the running app but be forgotten on the next
            // cold start.
            unawaited(
              app_l10n.AppLocaleController.setLocale(
                app_l10n.P24Locale.values.firstWhere(
                  (l) => l.languageTag == newLocale.languageTag,
                  orElse: () => app_l10n.P24Locale.en,
                ),
              ),
            );
          },
          icon: const Icon(Icons.language),
          label: Text(LocaleSettings.currentLocale.languageTag.toUpperCase()),
        ),
      ],
    ),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.action.primary.active.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.lock_outlined,
                  size: 48,
                  color: colors.action.primary.active,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                l10n.login.title,
                style: typography.heading.h2.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.login.subtitle,
                style: typography.body.large.copyWith(
                  color: colors.foreground.subtle,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // Email field
              TextField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: l10n.login.emailLabel,
                  hintText: l10n.login.emailHint,
                  errorText: emailError,
                  prefixIcon: const Icon(Icons.email_outlined),
                  border: const OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                onChanged: onEmailChanged,
              ),
              const SizedBox(height: 16),

              // Password field
              TextField(
                controller: _passwordController,
                decoration: InputDecoration(
                  labelText: l10n.login.passwordLabel,
                  hintText: l10n.login.passwordHint,
                  errorText: passwordError,
                  prefixIcon: const Icon(Icons.lock_outlined),
                  border: const OutlineInputBorder(),
                ),
                obscureText: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => onLogin(),
                onChanged: onPasswordChanged,
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {},
                  child: Text(l10n.login.forgotPassword),
                ),
              ),
              const SizedBox(height: 16),

              // Sign In button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: isSubmitting ? null : onLogin,
                  child: isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.login.button),
                ),
              ),

              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => context.router.push(const RegisterRoute()),
                  child: Text('${l10n.login.noAccount} ${l10n.login.signUp}'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
