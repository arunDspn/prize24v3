import 'package:auth_api/auth_api.dart';
import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/home/home_page.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:qr_flutter/qr_flutter.dart';

@RoutePage()
class const ProfilePage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final session = context.watch<IdentityCubit>().state.session;
    final l10n = context.homeL10n.identity;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.myProfile)),
      body: session?.role != IdentityRole.customer
          ? const IdentityUnavailable()
          : _CustomerProfile(key: ValueKey(session!.uid), session: session),
    );
  }
}

class const _CustomerProfile({
  required final IdentitySession session,
  super.key,
}) extends StatefulWidget {
  @override
  State<_CustomerProfile> createState() => _CustomerProfileState();
}

class _CustomerProfileState extends State<_CustomerProfile> {
  late final _phone = TextEditingController(text: widget.session.phone);
  bool _saving = false;
  String? _requestId;
  String? _submittedPhone;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final value = _phone.text.trim();
    if (_submittedPhone != value) {
      _requestId = identityRequestId();
      _submittedPhone = value;
    }
    setState(() => _saving = true);
    final identity = context.read<IdentityCubit>();
    try {
      await identity.service.execute('updateProfile', {
        'requestId': _requestId,
        'phone': value,
      });
      await identity.retry();
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.homeL10n.identity.actionError)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n.identity;
    return ListView(
      padding: EdgeInsets.all(context.spacing.lg),
      children: [
        Text(widget.session.displayName, style: context.typography.heading.h3),
        SizedBox(height: context.spacing.md),
        Text(l10n.qrInstructions),
        Center(
          child: QrImageView(
            key: const ValueKey('customer-uid-qr'),
            data: widget.session.uid,
            size: 240,
            // QR contrast is fixed for scanner readability in both app themes.
            backgroundColor: Colors.white,
            semanticsLabel: l10n.myQr,
          ),
        ),
        SelectableText(widget.session.uid, textAlign: TextAlign.center),
        SizedBox(height: context.spacing.lg),
        TextField(
          controller: _phone,
          enabled: !_saving,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: l10n.phone,
            helperText: l10n.phoneHelp,
          ),
        ),
        SizedBox(height: context.spacing.md),
        FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.save)),
      ],
    );
  }
}
