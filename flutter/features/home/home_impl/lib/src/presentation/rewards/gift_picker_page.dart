import 'package:auth_api/auth_api.dart';
import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/home/home_page.dart';
import 'package:home_impl/src/presentation/home_shell_page.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:home_impl/src/presentation/loyalty/bloc/loyalty_page_cubit.dart';
import 'package:home_impl/src/presentation/loyalty/check_in_page.dart';
import 'package:home_impl/src/presentation/rewards/bloc/gift_action_cubit.dart';
import 'package:home_impl/src/presentation/rewards/gift_confirmation.dart';
import 'package:home_impl/src/presentation/rewards/reward_lists.dart';
import 'package:home_impl/src/router/home_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

@RoutePage()
class const GiftPickerPage({
  @PathParam('shopId') required final String shopId,
  @QueryParam() final String? bucketId,
  @QueryParam() final String? entitlementId,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n.gifts;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          entitlementId == null ? l10n.bucketScanner : l10n.selectGift,
        ),
      ),
      body: entitlementId == null
          ? bucketId == null
                ? const IdentityUnavailable()
                : BlocProvider(
                    create: (_) => GiftActionCubit(
                      HomeScope.of(context).loyalty,
                      context.read<IdentityCubit>().service,
                      shopId,
                      'lookupGift',
                    ),
                    child: _IndependentScanner(bucketId: bucketId!),
                  )
          : bucketId == null
          ? RewardList(
              query: {
                'section': 'buckets',
                'shopId': shopId,
                'entitlementId': entitlementId,
              },
              recordBuilder: (context, bucket, cubit) => Card(
                child: ListTile(
                  title: Text(bucket['name'] as String),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final success = await context.router.push<bool>(
                      GiftPickerRoute(
                        shopId: shopId,
                        entitlementId: entitlementId,
                        bucketId: bucket['id'] as String,
                      ),
                    );
                    if (!context.mounted) return;
                    if (success == true) {
                      await context.router.maybePop(true);
                    } else if (!cubit.isClosed) {
                      await cubit.load();
                    }
                  },
                ),
              ),
            )
          : _GiftItems(
              shopId: shopId,
              bucketId: bucketId!,
              entitlementId: entitlementId,
            ),
    );
  }
}

class const _IndependentScanner({required final String bucketId})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GiftActionCubit>();
    final state = context.watch<GiftActionCubit>().state;
    final l10n = context.homeL10n.gifts;
    return PopScope(
      canPop: !state.authorized || (!state.busy && !state.uncertain),
      child: !state.authorized
          ? const IdentityUnavailable()
          : state.result != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.all(context.spacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(state.result!['shopName'] as String),
                      Text(
                        state.result!['bucketName'] as String,
                        style: context.typography.heading.h5,
                      ),
                      Text(
                        (state.result!['displayName'] as String).isEmpty
                            ? context.homeL10n.loyalty.customer
                            : state.result!['displayName'] as String,
                      ),
                      TextButton(
                        onPressed: cubit.reset,
                        child: Text(context.homeL10n.loyalty.scanAnother),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _GiftItems(
                    shopId: cubit.shopId,
                    bucketId: bucketId,
                    customerUid: state.result!['customerUid'] as String,
                  ),
                ),
              ],
            )
          : state.busy
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
          ? Center(
              child: Padding(
                padding: EdgeInsets.all(context.spacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(giftError(context, state.error)),
                    FilledButton(
                      onPressed: state.uncertain ? cubit.retry : cubit.reset,
                      child: Text(
                        state.uncertain
                            ? context.homeL10n.identity.retry
                            : context.homeL10n.loyalty.scanAnother,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : CustomerQrScanner(
              instructions: l10n.scanCustomer,
              onScan: (uid) async {
                if (uid.isNotEmpty) {
                  await cubit.submit({
                    'bucketId': bucketId,
                    'customerUid': uid,
                  });
                }
              },
            ),
    );
  }
}

class const _GiftItems({
  required final String shopId,
  required final String bucketId,
  final String? entitlementId,
  final String? customerUid,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RewardList(
    query: {
      'section': 'giftItems',
      'shopId': shopId,
      'bucketId': bucketId,
      'entitlementId': ?entitlementId,
      'customerUid': ?customerUid,
    },
    recordBuilder: (_, item, cubit) => _GiftItem(
      item: item,
      cubit: cubit,
      shopId: shopId,
      bucketId: bucketId,
      entitlementId: entitlementId,
      customerUid: customerUid,
    ),
  );
}

class const _GiftItem({
  required final Map<String, dynamic> item,
  required final LoyaltyPageCubit cubit,
  required final String shopId,
  required final String bucketId,
  final String? entitlementId,
  final String? customerUid,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n.gifts;
    final independent = entitlementId == null;
    final owner =
        context.watch<IdentityCubit>().state.session?.role ==
        IdentityRole.owner;
    final operation = independent
        ? 'allocateIndependent'
        : owner
        ? 'allocateMilestone'
        : 'prepareMilestone';
    final disabled = item['alreadyAllocated'] == true;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(context.spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(item['name'] as String, style: context.typography.heading.h5),
            Text(item['bucketName'] as String),
            if (item['prepared'] == true) Text(l10n.prepared),
            if (disabled) Text(l10n.alreadyAllocatedToday),
            FilledButton(
              onPressed: disabled
                  ? null
                  : () async {
                      final success = await confirmGift(
                        context,
                        shopId: shopId,
                        operation: operation,
                        data: {
                          'bucketId': bucketId,
                          'itemId': item['id'],
                          'entitlementId': ?entitlementId,
                          'customerUid': ?customerUid,
                        },
                        customerName: (item['customerName'] as String).isEmpty
                            ? context.homeL10n.loyalty.customer
                            : item['customerName'] as String,
                        shopName: item['shopName'] as String,
                        itemName: item['name'] as String,
                        visits: item['visits'],
                      );
                      if (!context.mounted) return;
                      if (success) {
                        await context.router.maybePop(true);
                      } else if (!cubit.isClosed) {
                        await cubit.load();
                      }
                    },
              child: Text(
                operation == 'prepareMilestone'
                    ? l10n.prepareSelection
                    : l10n.selectGift,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
