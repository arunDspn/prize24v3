import 'package:auth_api/auth_api.dart';
import 'package:auth_impl/src/l10n/auth_translations.g.dart';
import 'package:auth_impl/src/presentation/identity/bloc/sign_in_cubit.dart';
import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

@RoutePage()
class const LoginPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n.identity;
    final state = context.watch<SignInCubit>().state;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.title)),
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(context.spacing.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.loyalty_outlined, size: 64),
                SizedBox(height: context.spacing.lg),
                Text(
                  l10n.welcome,
                  style: context.typography.heading.h2,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: context.spacing.md),
                Text(l10n.subtitle, textAlign: TextAlign.center),
                SizedBox(height: context.spacing.xl),
                FilledButton(
                  key: const ValueKey('google-sign-in'),
                  onPressed: state.busy
                      ? null
                      : () => context.read<SignInCubit>().signIn(
                          IdentityProvider.google,
                        ),
                  child: Text(l10n.google),
                ),
                SizedBox(height: context.spacing.md),
                OutlinedButton(
                  key: const ValueKey('apple-sign-in'),
                  onPressed: state.busy
                      ? null
                      : () => context.read<SignInCubit>().signIn(
                          IdentityProvider.apple,
                        ),
                  child: Text(l10n.apple),
                ),
                if (state.busy)
                  const Center(child: CircularProgressIndicator()),
                if (state.failed)
                  Padding(
                    padding: EdgeInsets.all(context.spacing.md),
                    child: Text(l10n.error, textAlign: TextAlign.center),
                  ),
                TextButton(
                  onPressed: state.busy
                      ? null
                      : context.read<SignInCubit>().retrySession,
                  child: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
