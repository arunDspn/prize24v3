import 'package:auth_impl/src/l10n/auth_translations.g.dart';
import 'package:auth_impl/src/presentation/register/bloc/register_bloc.dart';
import 'package:auth_impl/src/presentation/register/bloc/register_event.dart';
import 'package:auth_impl/src/presentation/register/bloc/register_state.dart';
import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

/// Register page for new user signup.
@RoutePage()
class const RegisterPage({super.key}) extends StatefulWidget {
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState() extends State<RegisterPage> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n;
    final colors = context.colors;
    final typography = context.typography;

    // RegisterBloc comes from AuthShellPage, which owns and closes it.
    return BlocConsumer<RegisterBloc, RegisterState>(
      listenWhen: (previous, current) =>
          previous.isSuccess != current.isSuccess ||
          previous.error != current.error,
      listener: (context, state) {
        if (state.isSuccess) {
          context.router.maybePop(true);
        } else if (state.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Registration failed: ${state.error}')),
          );
        }
      },
      builder: (context, state) => _buildScaffold(
        context: context,
        l10n: l10n,
        colors: colors,
        typography: typography,
        isSubmitting: state.isSubmitting,
        nameError: state.nameError,
        emailError: state.emailError,
        passwordError: state.passwordError,
        confirmPasswordError: state.confirmPasswordError,
        onNameChanged: (name) =>
            context.read<RegisterBloc>().add(RegisterEvent.nameChanged(name)),
        onEmailChanged: (email) =>
            context.read<RegisterBloc>().add(RegisterEvent.emailChanged(email)),
        onPasswordChanged: (password) => context.read<RegisterBloc>().add(
          RegisterEvent.passwordChanged(password),
        ),
        onConfirmPasswordChanged: (cp) => context.read<RegisterBloc>().add(
          RegisterEvent.confirmPasswordChanged(cp),
        ),
        onRegister: () => context.read<RegisterBloc>().add(
          const RegisterEvent.registerSubmitted(),
        ),
      ),
    );
  }

  Widget _buildScaffold({
    required BuildContext context,
    required AuthTranslations l10n,
    required P24ColorExtension colors,
    required P24TypographyExtension typography,
    required bool isSubmitting,
    required String? nameError,
    required String? emailError,
    required String? passwordError,
    required String? confirmPasswordError,
    required void Function(String) onNameChanged,
    required void Function(String) onEmailChanged,
    required void Function(String) onPasswordChanged,
    required void Function(String) onConfirmPasswordChanged,
    required VoidCallback onRegister,
  }) => Scaffold(
    appBar: AppBar(
      title: Text(l10n.register.title),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => context.router.maybePop(),
      ),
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
                  Icons.person_add_outlined,
                  size: 48,
                  color: colors.action.primary.active,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                l10n.register.title,
                style: typography.heading.h2.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.register.subtitle,
                style: typography.body.large.copyWith(
                  color: colors.foreground.subtle,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // Name field
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: l10n.register.nameLabel,
                  hintText: l10n.register.nameHint,
                  errorText: nameError,
                  prefixIcon: const Icon(Icons.person_outlined),
                  border: const OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                onChanged: onNameChanged,
              ),
              const SizedBox(height: 16),

              // Email field
              TextField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: l10n.register.emailLabel,
                  hintText: l10n.register.emailHint,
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
                  labelText: l10n.register.passwordLabel,
                  hintText: l10n.register.passwordHint,
                  errorText: passwordError,
                  prefixIcon: const Icon(Icons.lock_outlined),
                  border: const OutlineInputBorder(),
                ),
                obscureText: true,
                textInputAction: TextInputAction.next,
                onChanged: onPasswordChanged,
              ),
              const SizedBox(height: 16),

              // Confirm Password field
              TextField(
                controller: _confirmPasswordController,
                decoration: InputDecoration(
                  labelText: l10n.register.confirmPasswordLabel,
                  hintText: l10n.register.confirmPasswordHint,
                  errorText: confirmPasswordError,
                  prefixIcon: const Icon(Icons.lock_outlined),
                  border: const OutlineInputBorder(),
                ),
                obscureText: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => onRegister(),
                onChanged: onConfirmPasswordChanged,
              ),
              const SizedBox(height: 24),

              // Create Account button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: isSubmitting ? null : onRegister,
                  child: isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.register.button),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => context.router.maybePop(),
                  child: Text(
                    '${l10n.register.hasAccount} ${l10n.register.signIn}',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
