import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/home/home_page.dart';
import 'package:home_impl/src/presentation/home_shell_page.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:home_impl/src/presentation/loyalty/bloc/loyalty_page_cubit.dart';
import 'package:home_impl/src/presentation/rewards/gift_confirmation.dart';
import 'package:home_impl/src/router/home_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

/// Common paged list with the existing loyalty read and revocation behavior.
class const RewardList({
  required final Map<String, dynamic> query,
  required final Widget Function(
    BuildContext,
    Map<String, dynamic>,
    LoyaltyPageCubit,
  )
  recordBuilder,
  final String? emptyMessage,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LoyaltyPageCubit(
      HomeScope.of(context).loyalty,
      context.read<IdentityCubit>().service,
      query,
    ),
    child: _RewardListView(
      recordBuilder: recordBuilder,
      emptyMessage: emptyMessage,
    ),
  );
}

class const _RewardListView({
  required final Widget Function(
    BuildContext,
    Map<String, dynamic>,
    LoyaltyPageCubit,
  )
  recordBuilder,
  final String? emptyMessage,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<LoyaltyPageCubit>().state;
    final cubit = context.read<LoyaltyPageCubit>();
    return !state.authorized
        ? const IdentityUnavailable()
        : RefreshIndicator(
            onRefresh: cubit.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(context.spacing.lg),
              children: [
                if (state.loading) const LinearProgressIndicator(),
                if (state.failed) ...[
                  Text(context.homeL10n.loyalty.actionError),
                  TextButton(
                    onPressed: cubit.load,
                    child: Text(context.homeL10n.identity.retry),
                  ),
                ],
                if (!state.loading && !state.failed && state.items.isEmpty)
                  Text(emptyMessage ?? context.homeL10n.gifts.empty),
                for (final item in state.items)
                  recordBuilder(context, item, cubit),
                if (state.cursor != null)
                  TextButton(
                    onPressed: state.loading
                        ? null
                        : () => cubit.load(more: true),
                    child: Text(context.homeL10n.catalog.more),
                  ),
              ],
            ),
          );
  }
}

@RoutePage()
class const RewardsPage({@QueryParam() final String? shopId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n.gifts;
    final sections = shopId == null
        ? ['myPendingGifts', 'myAvailableGifts', 'myRedeemedGifts']
        : ['giftPending', 'giftHandovers'];
    final titles = shopId == null
        ? [l10n.pending, l10n.allocated, l10n.redeemed]
        : [l10n.pending, l10n.handovers];
    return DefaultTabController(
      length: sections.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(shopId == null ? l10n.myGifts : l10n.shopRewards),
          bottom: TabBar(
            isScrollable: true,
            tabs: [for (final title in titles) Tab(text: title)],
          ),
        ),
        body: TabBarView(
          children: [
            for (final section in sections)
              RewardList(
                key: ValueKey(section),
                query: {'section': section, 'shopId': ?shopId},
                recordBuilder: (_, item, cubit) =>
                    _RewardRecord(item: item, section: section, cubit: cubit),
              ),
          ],
        ),
      ),
    );
  }
}

class const _RewardRecord({
  required final Map<String, dynamic> item,
  required final String section,
  required final LoyaltyPageCubit cubit,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n.gifts;
    final pending = item['status'] == 'PENDING_OWNER_ALLOCATION';
    final snapshot = item['itemSnapshot'] as Map?;
    final selection = item['selection'] as Map?;
    final customer = item['customerName'] as String?;
    final shopName = item['shopName'] as String;
    final date =
        (pending
                ? item['achievedAt']
                : item['redeemedAt'] ?? item['allocatedAt'])
            as int;
    final india = DateTime.fromMillisecondsSinceEpoch(
      date,
      isUtc: true,
    ).add(const Duration(hours: 5, minutes: 30));
    return Card(
      child: Padding(
        padding: EdgeInsets.all(context.spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              pending
                  ? context.homeL10n.loyalty.earnedTarget(
                      visits: item['visits'].toString(),
                    )
                  : snapshot!['name'] as String,
              style: context.typography.heading.h5,
            ),
            Text(shopName),
            if (customer != null)
              Text(customer.isEmpty ? item['customerUid'] as String : customer),
            Text(
              item['origin'] == 'milestone'
                  ? l10n.milestoneOrigin
                  : l10n.independentOrigin,
            ),
            if (!pending && item['visits'] != null)
              Text(
                context.homeL10n.loyalty.earnedTarget(
                  visits: item['visits'].toString(),
                ),
              ),
            Text(MaterialLocalizations.of(context).formatMediumDate(india)),
            Text(switch (item['status']) {
              'ALLOCATED' => l10n.allocated,
              'REDEEMED' => l10n.redeemed,
              _ => l10n.pending,
            }),
            if (selection != null)
              Text(
                l10n.preparedItem(
                  item: (selection['itemSnapshot'] as Map)['name'] as String,
                ),
              ),
            if (section == 'giftPending')
              FilledButton(
                onPressed: () async {
                  await context.router.push(
                    GiftPickerRoute(
                      shopId: item['shopId'] as String,
                      entitlementId: item['id'] as String,
                    ),
                  );
                  if (!cubit.isClosed) await cubit.load();
                },
                child: Text(l10n.selectGift),
              ),
            if (section == 'giftHandovers')
              FilledButton(
                onPressed: () async {
                  await confirmGift(
                    context,
                    shopId: item['shopId'] as String,
                    operation: 'redeemGift',
                    data: {'allocationId': item['id']},
                    customerName: customer!.isEmpty
                        ? item['customerUid'] as String
                        : customer,
                    shopName: shopName,
                    itemName: snapshot!['name'] as String,
                    visits: item['visits'],
                  );
                  if (!cubit.isClosed) await cubit.load();
                },
                child: Text(l10n.confirmHandover),
              ),
          ],
        ),
      ),
    );
  }
}

@RoutePage()
class const GiftShopPage({
  @PathParam('libraryId') required final String libraryId,
  @PathParam('bucketId') required final String bucketId,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.homeL10n.gifts.chooseShop)),
    body: RewardList(
      query: {
        'section': 'giftShops',
        'libraryId': libraryId,
        'bucketId': bucketId,
      },
      recordBuilder: (context, shop, _) => Card(
        child: ListTile(
          title: Text(shop['name'] as String),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.router.push(
            GiftPickerRoute(shopId: shop['id'] as String, bucketId: bucketId),
          ),
        ),
      ),
    ),
  );
}
