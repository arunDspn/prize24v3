import 'package:dependencies/state.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/home_shell_page.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:home_impl/src/presentation/rewards/bloc/gift_action_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

Future<bool> confirmGift(
  BuildContext context, {
  required String shopId,
  required String operation,
  required Map<String, dynamic> data,
  required String customerName,
  required String shopName,
  required String itemName,
  Object? visits,
}) async {
  final loyalty = HomeScope.of(context).loyalty;
  final identity = context.read<IdentityCubit>().service;
  return await showDialog<bool>(
        context: context,
        useRootNavigator: false,
        barrierDismissible: false,
        builder: (_) => BlocProvider(
          create: (_) => GiftActionCubit(loyalty, identity, shopId, operation),
          child: _GiftConfirmation(
            data: data,
            customerName: customerName,
            shopName: shopName,
            itemName: itemName,
            visits: visits,
          ),
        ),
      ) ??
      false;
}

String giftError(BuildContext context, String? reason) {
  final l10n = context.homeL10n.gifts;
  return switch (reason) {
    'invalid_customer' => context.homeL10n.loyalty.invalidCustomer,
    'bucket_disabled' => l10n.bucketDisabled,
    'duplicate_gift_day' => l10n.alreadyAllocatedToday,
    'milestone_unavailable' => l10n.milestoneUnavailable,
    'handover_unavailable' => l10n.handoverUnavailable,
    'uncertain' => l10n.uncertain,
    _ => context.homeL10n.loyalty.actionError,
  };
}

class const _GiftConfirmation({
  required final Map<String, dynamic> data,
  required final String customerName,
  required final String shopName,
  required final String itemName,
  final Object? visits,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GiftActionCubit>();
    final state = context.watch<GiftActionCubit>().state;
    final l10n = context.homeL10n.gifts;
    final label = switch (cubit.operation) {
      'redeemGift' => l10n.confirmHandover,
      'prepareMilestone' => l10n.prepareSelection,
      _ => l10n.confirmAllocation,
    };
    final success = state.result != null;
    final locked = state.authorized && (state.busy || state.uncertain);
    return PopScope(
      canPop: !locked,
      child: AlertDialog(
        title: Text(label),
        content: !state.authorized
            ? Text(context.homeL10n.identity.unavailable)
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(itemName, style: context.typography.heading.h5),
                  Text(shopName),
                  Text(customerName),
                  if (visits != null)
                    Text(
                      context.homeL10n.loyalty.earnedTarget(
                        visits: visits.toString(),
                      ),
                    ),
                  SizedBox(height: context.spacing.md),
                  if (success)
                    Text(switch (state.result!['status']) {
                      'REDEEMED' => l10n.redeemed,
                      'ALLOCATED' => l10n.allocated,
                      _ => l10n.selectionPrepared,
                    })
                  else if (state.error != null)
                    Text(giftError(context, state.error))
                  else if (cubit.operation == 'redeemGift')
                    Text(l10n.handoverHelp)
                  else if (cubit.operation == 'prepareMilestone')
                    Text(l10n.prepareHelp)
                  else
                    Text(l10n.allocateHelp),
                  if (state.busy) const LinearProgressIndicator(),
                ],
              ),
        actions: [
          if (!locked)
            TextButton(
              // Native dialog close. nav-ok: native dialog route
              onPressed: () => Navigator.of(context).pop(success),
              child: Text(
                success
                    ? context.homeL10n.identity.done
                    : context.homeL10n.catalog.close,
              ),
            ),
          if (state.authorized &&
              !success &&
              (state.error == null || state.uncertain))
            FilledButton(
              onPressed: state.busy
                  ? null
                  : state.uncertain
                  ? cubit.retry
                  : () => cubit.submit(data),
              child: Text(
                state.uncertain ? context.homeL10n.identity.retry : label,
              ),
            ),
        ],
      ),
    );
  }
}
