import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/home/home_page.dart';
import 'package:home_impl/src/presentation/home_shell_page.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:home_impl/src/presentation/loyalty/bloc/check_in_cubit.dart';
import 'package:home_impl/src/presentation/loyalty/bloc/loyalty_page_cubit.dart';
import 'package:home_impl/src/router/home_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

@RoutePage()
class const CheckInPage({
  @PathParam('shopId') required final String shopId,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CheckInCubit(
      HomeScope.of(context).loyalty,
      context.read<IdentityCubit>().service,
      shopId,
    ),
    child: const CheckInView(),
  );
}

class const CheckInView({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<CheckInCubit>().state;
    final cubit = context.read<CheckInCubit>();
    final l10n = context.homeL10n.loyalty;
    return PopScope(
      canPop: !state.authorized || (!state.busy && !state.uncertain),
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.checkIn)),
        body: !state.authorized
            ? const IdentityUnavailable()
            : state.result != null
            ? _CheckInSuccess(result: state.result!, shopId: cubit.shopId)
            : state.resolved
            ? const _BillForm()
            : state.uncertain
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.uncertain),
                    FilledButton(
                      onPressed: cubit.retry,
                      child: Text(context.homeL10n.identity.retry),
                    ),
                  ],
                ),
              )
            : state.busy
            ? const Center(child: CircularProgressIndicator())
            : state.error != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      state.error == 'invalid_customer'
                          ? l10n.invalidCustomer
                          : l10n.actionError,
                    ),
                    FilledButton(
                      onPressed: cubit.reset,
                      child: Text(l10n.scanAnother),
                    ),
                  ],
                ),
              )
            : CustomerQrScanner(
                instructions: l10n.scanCustomer,
                onScan: cubit.scan,
              ),
      ),
    );
  }
}

class const CustomerQrScanner({
  required final String instructions,
  required final Future<void> Function(String) onScan,
  super.key,
}) extends StatefulWidget {
  @override
  State<CustomerQrScanner> createState() => _CustomerScannerState();
}

class _CustomerScannerState extends State<CustomerQrScanner> {
  final _camera = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  @override
  void dispose() {
    unawaited(_camera.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.all(context.spacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.instructions),
        SizedBox(height: context.spacing.md),
        Expanded(
          child: MobileScanner(
            controller: _camera,
            errorBuilder: (_, _) =>
                Center(child: Text(context.homeL10n.identity.cameraError)),
            onDetect: (capture) {
              final uid = capture.barcodes.firstOrNull?.rawValue;
              if (uid != null) {
                unawaited(widget.onScan(uid));
              }
            },
          ),
        ),
      ],
    ),
  );
}

class const _BillForm() extends StatefulWidget {
  @override
  State<_BillForm> createState() => _BillFormState();
}

class _BillFormState extends State<_BillForm> {
  final _bill = TextEditingController();
  final _amount = TextEditingController();

  @override
  void dispose() {
    _bill.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CheckInCubit>();
    final state = context.watch<CheckInCubit>().state;
    final l10n = context.homeL10n.loyalty;
    final locked = state.busy || state.uncertain;
    return ListView(
      padding: EdgeInsets.all(context.spacing.lg),
      children: [
        if (state.shopName != null)
          Text(state.shopName!, style: context.typography.heading.h3),
        Text(
          state.customerName!.isEmpty ? l10n.customer : state.customerName!,
          style: context.typography.heading.h5,
        ),
        SizedBox(height: context.spacing.lg),
        TextField(
          key: const ValueKey('bill-number'),
          controller: _bill,
          enabled: !locked,
          maxLength: 128,
          decoration: InputDecoration(labelText: l10n.billNumber),
        ),
        TextField(
          key: const ValueKey('bill-amount'),
          controller: _amount,
          enabled: !locked,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l10n.billAmount,
            prefixText: '₹ ',
          ),
        ),
        SizedBox(height: context.spacing.md),
        if (state.error != null)
          Text(switch (state.error) {
            'invalid_bill' => l10n.invalidBill,
            'duplicate_bill' => l10n.duplicateBill,
            'duplicate_day' => l10n.duplicateDay,
            'invalid_customer' => l10n.invalidCustomer,
            'uncertain' => l10n.uncertain,
            _ => l10n.actionError,
          }),
        if (state.busy) const LinearProgressIndicator(),
        FilledButton(
          onPressed: state.busy
              ? null
              : state.uncertain
              ? cubit.retry
              : () => cubit.confirm(_bill.text, _amount.text),
          child: Text(
            state.uncertain ? context.homeL10n.identity.retry : l10n.confirm,
          ),
        ),
        OutlinedButton(
          onPressed: locked ? null : cubit.reset,
          child: Text(l10n.scanAnother),
        ),
      ],
    );
  }
}

class const _CheckInSuccess({
  required final Map<String, dynamic> result,
  required final String shopId,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n.loyalty;
    final earned = (result['earned'] as List).cast<Map<Object?, Object?>>();
    return ListView(
      padding: EdgeInsets.all(context.spacing.lg),
      children: [
        const Icon(Icons.check_circle_outline),
        Text(l10n.credited, style: context.typography.heading.h3),
        Text(l10n.visitCount(visits: result['eligibleVisitCount'].toString())),
        if (earned.isNotEmpty) ...[
          SizedBox(height: context.spacing.lg),
          Text(l10n.milestoneEarned, style: context.typography.heading.h3),
          for (final milestone in earned)
            BlocProvider(
              key: ValueKey(milestone['id']),
              create: (_) => LoyaltyPageCubit(
                HomeScope.of(context).loyalty,
                context.read<IdentityCubit>().service,
                {
                  'section': 'buckets',
                  'shopId': shopId,
                  'entitlementId': milestone['id']! as String,
                },
              ),
              child: _MilestoneBuckets(visits: milestone['visits'].toString()),
            ),
        ],
        SizedBox(height: context.spacing.lg),
        FilledButton(
          onPressed: context.read<CheckInCubit>().reset,
          child: Text(l10n.scanAnother),
        ),
      ],
    );
  }
}

class const _MilestoneBuckets({required final String visits})
    extends StatefulWidget {
  @override
  State<_MilestoneBuckets> createState() => _MilestoneBucketsState();
}

class _MilestoneBucketsState extends State<_MilestoneBuckets> {
  bool _completed = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LoyaltyPageCubit>().state;
    final cubit = context.read<LoyaltyPageCubit>();
    final l10n = context.homeL10n.loyalty;
    if (!state.authorized) return Text(context.homeL10n.identity.unavailable);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.earnedTarget(visits: widget.visits)),
        if (_completed)
          Text(
            context.watch<IdentityCubit>().state.session?.role ==
                    IdentityRole.owner
                ? context.homeL10n.gifts.allocated
                : context.homeL10n.gifts.selectionPrepared,
          )
        else ...[
          Text(l10n.pendingReward),
          Text(l10n.availableBuckets, style: context.typography.heading.h5),
          if (state.loading) const LinearProgressIndicator(),
          if (state.failed) ...[
            Text(l10n.actionError),
            TextButton(
              onPressed: cubit.load,
              child: Text(context.homeL10n.identity.retry),
            ),
          ],
          if (!state.loading && !state.failed && state.items.isEmpty)
            Text(l10n.noBuckets),
          for (final bucket in state.items)
            Card(
              child: ListTile(
                leading: const Icon(Icons.card_giftcard),
                title: Text(bucket['name'] as String),
                onTap: () async {
                  final success = await context.router.push<bool>(
                    GiftPickerRoute(
                      shopId: cubit.query['shopId'] as String,
                      entitlementId: cubit.query['entitlementId'] as String,
                      bucketId: bucket['id'] as String,
                    ),
                  );
                  if (!mounted) return;
                  if (success == true) {
                    setState(() => _completed = true);
                  } else if (!cubit.isClosed) {
                    await cubit.load();
                  }
                },
              ),
            ),
          if (state.cursor != null)
            TextButton(
              onPressed: state.loading ? null : () => cubit.load(more: true),
              child: Text(context.homeL10n.catalog.more),
            ),
        ],
      ],
    );
  }
}
