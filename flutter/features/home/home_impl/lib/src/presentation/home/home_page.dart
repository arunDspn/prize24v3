import 'package:auth_api/auth_api.dart';
import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/home_shell_page.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:home_impl/src/router/home_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

@RoutePage()
class const HomePage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<IdentityCubit>().state;
    final l10n = context.homeL10n.identity;
    final session = state.session;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          session == null
              ? l10n.title
              : switch (session.role) {
                  IdentityRole.owner => l10n.owner,
                  IdentityRole.staff => l10n.staff,
                  IdentityRole.customer => l10n.customer,
                },
        ),
        actions: [
          IconButton(
            onPressed: () => context.router.push(const SettingsRoute()),
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.settings,
          ),
          IconButton(
            onPressed: () => HomeScope.of(context).authSDK.logout(),
            icon: const Icon(Icons.logout),
            tooltip: l10n.signOut,
          ),
        ],
      ),
      body: session == null
          ? const IdentityUnavailable()
          : RefreshIndicator(
              onRefresh: context.read<IdentityCubit>().retry,
              child: ListView(
                padding: EdgeInsets.all(context.spacing.lg),
                children: [
                  if (session.role == IdentityRole.customer) ...[
                    Text(
                      session.displayName,
                      style: context.typography.heading.h3,
                    ),
                    SizedBox(height: context.spacing.md),
                    FilledButton.icon(
                      onPressed: () =>
                          context.router.push(const ProfileRoute()),
                      icon: const Icon(Icons.qr_code),
                      label: Text(l10n.myProfile),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.router.push(const ProgressRoute()),
                      icon: const Icon(Icons.loyalty_outlined),
                      label: Text(context.homeL10n.loyalty.myVisits),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.router.push(RewardsRoute()),
                      icon: const Icon(Icons.card_giftcard),
                      label: Text(context.homeL10n.gifts.myGifts),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.router.push(const FollowingRoute()),
                      icon: const Icon(Icons.favorite_border),
                      label: Text(context.homeL10n.messaging.following),
                    ),
                  ] else ...[
                    Text(l10n.shops, style: context.typography.heading.h3),
                    if (session.role == IdentityRole.owner) ...[
                      FilledButton(
                        onPressed: () => _openCatalog(context, 'shops'),
                        child: Text(context.homeL10n.catalog.manageShops),
                      ),
                      OutlinedButton(
                        onPressed: () => _openCatalog(context, 'libraries'),
                        child: Text(context.homeL10n.catalog.libraries),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            context.router.push(const AuditRoute()),
                        icon: const Icon(Icons.history),
                        label: Text(context.homeL10n.audit.title),
                      ),
                    ],
                    if (state.loading) const LinearProgressIndicator(),
                    if (state.failed) Text(l10n.actionError),
                    if (!state.loading && state.shops.isEmpty)
                      Text(l10n.noShops),
                    for (final shop in state.shops)
                      Card(
                        child: Padding(
                          padding: EdgeInsets.all(context.spacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                shop['name'] as String? ?? shop['id'] as String,
                                style: context.typography.heading.h5,
                              ),
                              OutlinedButton(
                                onPressed: () => _openCatalog(
                                  context,
                                  'shops',
                                  shopId: shop['id'] as String,
                                ),
                                child: Text(context.homeL10n.catalog.open),
                              ),
                              if (shop['status'] == 'active')
                                FilledButton.icon(
                                  onPressed: () => context.router.push(
                                    CheckInRoute(shopId: shop['id'] as String),
                                  ),
                                  icon: const Icon(Icons.qr_code_scanner),
                                  label: Text(context.homeL10n.loyalty.checkIn),
                                ),
                              if (session.role == IdentityRole.owner &&
                                  shop['status'] == 'active')
                                OutlinedButton.icon(
                                  onPressed: () => context.router.push(
                                    RewardsRoute(shopId: shop['id'] as String),
                                  ),
                                  icon: const Icon(Icons.card_giftcard),
                                  label: Text(
                                    context.homeL10n.gifts.shopRewards,
                                  ),
                                ),
                              if (session.role == IdentityRole.owner &&
                                  shop['status'] == 'active')
                                OutlinedButton.icon(
                                  onPressed: () => context.router.push(
                                    ShopMessagingRoute(
                                      shopId: shop['id'] as String,
                                      shopName: shop['name'] as String?,
                                    ),
                                  ),
                                  icon: const Icon(Icons.campaign_outlined),
                                  label: Text(
                                    context.homeL10n.messaging.shopMessaging,
                                  ),
                                ),
                              if (session.role == IdentityRole.owner &&
                                  shop['status'] != 'archived')
                                FilledButton.icon(
                                  onPressed: state.loading
                                      ? null
                                      : () async {
                                          await context.router.push(
                                            AddStaffScannerRoute(
                                              shopId: shop['id'] as String,
                                            ),
                                          );
                                          if (context.mounted) {
                                            await context
                                                .read<IdentityCubit>()
                                                .load();
                                          }
                                        },
                                  icon: const Icon(Icons.person_add_alt),
                                  label: Text(l10n.addStaff),
                                ),
                            ],
                          ),
                        ),
                      ),
                    if (state.shopCursor != null)
                      TextButton(
                        onPressed: state.loading
                            ? null
                            : () => context.read<IdentityCubit>().load(
                                moreShops: true,
                              ),
                        child: Text(l10n.moreShops),
                      ),
                    if (session.role == IdentityRole.owner) ...[
                      SizedBox(height: context.spacing.lg),
                      Text(l10n.staff, style: context.typography.heading.h3),
                      if (!state.loading &&
                          state.members.every((m) => m['status'] != 'active'))
                        Text(l10n.noStaff),
                      for (final member in state.members.where(
                        (m) => m['status'] == 'active',
                      ))
                        _StaffMember(member: member, state: state),
                      if (state.memberCursor != null)
                        TextButton(
                          onPressed: state.loading
                              ? null
                              : () => context.read<IdentityCubit>().load(
                                  moreMembers: true,
                                ),
                          child: Text(l10n.moreStaff),
                        ),
                    ],
                  ],
                ],
              ),
            ),
    );
  }

  Future<void> _openCatalog(
    BuildContext context,
    String section, {
    String? shopId,
  }) async {
    await context.router.push(CatalogRoute(section: section, shopId: shopId));
    if (context.mounted) await context.read<IdentityCubit>().load();
  }
}

class const IdentityUnavailable({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n.identity;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(context.spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.unavailable, textAlign: TextAlign.center),
            TextButton(
              onPressed: context.read<IdentityCubit>().retry,
              child: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}

class const _StaffMember({
  required final Map<String, dynamic> member,
  required final IdentityViewState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n.identity;
    final shopIds = List<String>.from(member['shopIds'] as List);
    final uid = member['uid'] as String;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(context.spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(uid),
            for (final shopId in shopIds)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  state.shops
                              .where((s) => s['id'] == shopId)
                              .firstOrNull?['name']
                          as String? ??
                      shopId,
                ),
                trailing: IconButton(
                  tooltip: l10n.removeShop,
                  onPressed: state.loading
                      ? null
                      : () => _change(
                          context,
                          uid,
                          shopIds.where((id) => id != shopId).toList(),
                        ),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ),
            PopupMenuButton<String>(
              enabled: !state.loading,
              tooltip: l10n.assignShop,
              onSelected: (shopId) =>
                  _change(context, uid, [...shopIds, shopId]..sort()),
              itemBuilder: (_) => [
                for (final shop in state.shops.where(
                  (s) =>
                      s['status'] != 'archived' && !shopIds.contains(s['id']),
                ))
                  PopupMenuItem(
                    value: shop['id'] as String,
                    child: Text(
                      shop['name'] as String? ?? shop['id'] as String,
                    ),
                  ),
              ],
              child: Padding(
                padding: EdgeInsets.all(context.spacing.sm),
                child: Text(l10n.assignShop),
              ),
            ),
            TextButton(
              onPressed: state.loading ? null : () => _change(context, uid, []),
              child: Text(l10n.removeStaff),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _change(
    BuildContext context,
    String uid,
    List<String> shopIds,
  ) async {
    final success = await context.read<IdentityCubit>().updateStaff(
      uid,
      shopIds,
    );
    if (!success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.homeL10n.identity.actionError)),
      );
    }
  }
}
