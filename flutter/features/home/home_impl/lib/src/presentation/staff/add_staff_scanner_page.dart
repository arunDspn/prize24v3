import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:home_impl/src/presentation/identity/bloc/staff_scan_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

@RoutePage()
class const AddStaffScannerPage({required final String shopId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final identity = context.watch<IdentityCubit>().state;
    if (identity.session?.role != IdentityRole.owner) {
      return Scaffold(
        body: Center(child: Text(context.homeL10n.identity.unavailable)),
      );
    }
    return BlocProvider(
      create: (_) =>
          StaffScanCubit(context.read<IdentityCubit>().service, shopId),
      child: const _StaffScannerView(),
    );
  }
}

class const _StaffScannerView() extends StatefulWidget {
  @override
  State<_StaffScannerView> createState() => _StaffScannerViewState();
}

class _StaffScannerViewState extends State<_StaffScannerView> {
  final _camera = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );

  @override
  void dispose() {
    unawaited(_camera.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n.identity;
    return BlocConsumer<StaffScanCubit, StaffScanState>(
      listener: (context, state) {
        if (state.uid != null) unawaited(_camera.stop());
      },
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(l10n.addStaff)),
        body: Padding(
          padding: EdgeInsets.all(context.spacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.scanInstructions),
              SizedBox(height: context.spacing.md),
              if (state.uid == null)
                Expanded(
                  child: MobileScanner(
                    controller: _camera,
                    errorBuilder: (_, error) =>
                        Center(child: Text(l10n.cameraError)),
                    onDetect: (capture) {
                      final uid = capture.barcodes.firstOrNull?.rawValue;
                      if (uid != null) {
                        unawaited(context.read<StaffScanCubit>().scan(uid));
                      }
                    },
                  ),
                ),
              if (state.busy) const Center(child: CircularProgressIndicator()),
              if (state.succeeded) ...[
                const Icon(Icons.check_circle_outline),
                Text(l10n.staffAdded),
                SelectableText(state.uid!),
                FilledButton(
                  onPressed: () => context.router.maybePop(),
                  child: Text(l10n.done),
                ),
              ],
              if (state.failed) ...[
                Text(l10n.actionError),
                if (state.uid != null)
                  OutlinedButton(
                    onPressed: state.busy
                        ? null
                        : context.read<StaffScanCubit>().retry,
                    child: Text(l10n.retry),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
