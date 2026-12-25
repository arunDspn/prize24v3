import 'package:auth_api/auth_api.dart';
import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/home/home_page.dart';
import 'package:home_impl/src/presentation/home_shell_page.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:home_impl/src/presentation/loyalty/bloc/loyalty_page_cubit.dart';
import 'package:home_impl/src/presentation/messaging/bloc/messaging_action_cubit.dart';
import 'package:home_impl/src/presentation/rewards/reward_lists.dart';
import 'package:home_impl/src/router/home_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

@RoutePage()
class const FollowingPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n.messaging;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.following)),
      body: Column(
        children: [
          BlocProvider(
            create: (_) => MessagingActionCubit(
              HomeScope.of(context).loyalty,
              context.read<IdentityCubit>().service,
              'setMarketingPreference',
              IdentityRole.customer,
            ),
            child: const _MarketingPreference(),
          ),
          Expanded(
            child: RewardList(
              query: const {'section': 'following'},
              emptyMessage: l10n.noFollowing,
              recordBuilder: (_, item, cubit) =>
                  _FollowedShop(item: item, cubit: cubit),
            ),
          ),
        ],
      ),
    );
  }
}

class const _MarketingPreference() extends StatefulWidget {
  @override
  State<_MarketingPreference> createState() => _MarketingPreferenceState();
}

class _MarketingPreferenceState extends State<_MarketingPreference> {
  bool _syncing = false;
  bool? _synced;

  Future<void> _sync(bool prompt) async {
    final identity = context.read<IdentityCubit>().service;
    setState(() => _syncing = true);
    final synced = await identity.syncNotifications(requestPermission: prompt);
    if (mounted) {
      setState(() {
        _syncing = false;
        _synced = synced;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final identity = context.watch<IdentityCubit>().state.session;
    final cubit = context.read<MessagingActionCubit>();
    final state = context.watch<MessagingActionCubit>().state;
    final l10n = context.homeL10n.messaging;
    final enabled = identity?.marketingEnabled == true;
    return BlocListener<MessagingActionCubit, MessagingActionState>(
      listenWhen: (before, after) =>
          before.result != after.result && after.result != null,
      listener: (context, state) async {
        final service = context.read<IdentityCubit>().service;
        final enable = state.result!['enabled'] == true;
        try {
          await service.refresh();
          if (mounted && enable) await _sync(true);
        } on Exception {
          if (mounted) setState(() => _synced = false);
        }
        if (mounted) cubit.reset();
      },
      child: !state.authorized
          ? const SizedBox.shrink()
          : Padding(
              padding: EdgeInsets.all(context.spacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    title: Text(l10n.marketing),
                    subtitle: Text(l10n.marketingHelp),
                    value: enabled,
                    onChanged:
                        !state.authorized ||
                            state.busy ||
                            state.uncertain ||
                            _syncing
                        ? null
                        : (value) => cubit.submit({'enabled': value}),
                  ),
                  if (state.busy || _syncing) const LinearProgressIndicator(),
                  if (state.error != null)
                    Text(
                      state.uncertain
                          ? l10n.uncertain
                          : context.homeL10n.loyalty.actionError,
                    ),
                  if (state.uncertain)
                    TextButton(
                      onPressed: state.busy ? null : cubit.retry,
                      child: Text(context.homeL10n.identity.retry),
                    ),
                  if (enabled) ...[
                    TextButton(
                      onPressed: _syncing ? null : () => _sync(true),
                      child: Text(l10n.enableDevice),
                    ),
                    if (_synced != null)
                      Text(_synced! ? l10n.deviceReady : l10n.devicePending),
                  ],
                ],
              ),
            ),
    );
  }
}

class const _FollowedShop({
  required final Map<String, dynamic> item,
  required final LoyaltyPageCubit cubit,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(item['shopName'] as String),
      subtitle: Text(_indiaDate(context, item['firstFollowedAt'] as int)),
      trailing: TextButton(
        onPressed: () async {
          final service = HomeScope.of(context).loyalty;
          final identity = context.read<IdentityCubit>().service;
          await showDialog<void>(
            context: context,
            useRootNavigator: false,
            barrierDismissible: false,
            builder: (_) => BlocProvider(
              create: (_) => MessagingActionCubit(
                service,
                identity,
                'unfollow',
                IdentityRole.customer,
              ),
              child: _UnfollowDialog(
                shopId: item['shopId'] as String,
                shopName: item['shopName'] as String,
              ),
            ),
          );
          if (!cubit.isClosed) await cubit.load();
        },
        child: Text(context.homeL10n.messaging.unfollow),
      ),
    ),
  );
}

class const _UnfollowDialog({
  required final String shopId,
  required final String shopName,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<MessagingActionCubit>().state;
    final cubit = context.read<MessagingActionCubit>();
    final l10n = context.homeL10n.messaging;
    final locked = state.authorized && (state.busy || state.uncertain);
    return PopScope(
      canPop: !locked,
      child: AlertDialog(
        title: Text(l10n.unfollow),
        content: !state.authorized
            ? Text(context.homeL10n.identity.unavailable)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(shopName),
                  Text(
                    state.result != null
                        ? l10n.unfollowed
                        : state.uncertain
                        ? l10n.uncertain
                        : state.error != null
                        ? context.homeL10n.loyalty.actionError
                        : l10n.unfollowHelp,
                  ),
                  if (state.busy) const LinearProgressIndicator(),
                ],
              ),
        actions: [
          if (!locked)
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                state.result != null
                    ? context.homeL10n.identity.done
                    : context.homeL10n.catalog.close,
              ),
            ),
          if (state.authorized && state.result == null)
            FilledButton(
              onPressed: state.busy
                  ? null
                  : state.uncertain
                  ? cubit.retry
                  : () => cubit.submit({'shopId': shopId}),
              child: Text(
                state.uncertain
                    ? context.homeL10n.identity.retry
                    : l10n.unfollow,
              ),
            ),
        ],
      ),
    );
  }
}

@RoutePage()
class const ShopMessagingPage({
  @PathParam('shopId') required final String shopId,
  @QueryParam() final String? shopName,
  super.key,
}) extends StatefulWidget {
  @override
  State<ShopMessagingPage> createState() => _ShopMessagingPageState();
}

class _ShopMessagingPageState extends State<ShopMessagingPage> {
  int _historyRevision = 0;
  @override
  Widget build(BuildContext context) {
    final shopId = widget.shopId;
    final shopName = widget.shopName;
    final l10n = context.homeL10n.messaging;
    final owner =
        context.watch<IdentityCubit>().state.session?.role ==
        IdentityRole.owner;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(shopName ?? l10n.shopMessaging),
          bottom: owner
              ? TabBar(
                  tabs: [
                    Tab(text: l10n.followers),
                    Tab(text: l10n.broadcasts),
                  ],
                )
              : null,
        ),
        body: !owner
            ? const IdentityUnavailable()
            : TabBarView(
                children: [
                  BlocProvider(
                    create: (_) => LoyaltyPageCubit(
                      HomeScope.of(context).loyalty,
                      context.read<IdentityCubit>().service,
                      {'section': 'followers', 'shopId': shopId},
                    ),
                    child: const _ShopFollowers(),
                  ),
                  RewardList(
                    key: ValueKey(_historyRevision),
                    emptyMessage: l10n.noBroadcasts,
                    query: {'section': 'broadcasts', 'shopId': shopId},
                    recordBuilder: (_, item, _) => _BroadcastRecord(item: item),
                  ),
                ],
              ),
        floatingActionButton: owner
            ? FloatingActionButton.extended(
                onPressed: () async {
                  await context.router.push(
                    BroadcastComposerRoute(shopId: shopId, shopName: shopName),
                  );
                  if (mounted) setState(() => _historyRevision++);
                },
                icon: const Icon(Icons.campaign_outlined),
                label: Text(l10n.compose),
              )
            : null,
      ),
    );
  }
}

class const _ShopFollowers() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<LoyaltyPageCubit>().state;
    final cubit = context.read<LoyaltyPageCubit>();
    final l10n = context.homeL10n.messaging;
    if (!state.authorized) return const IdentityUnavailable();
    return RefreshIndicator(
      onRefresh: cubit.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(context.spacing.lg),
        children: [
          if (state.count != null)
            Text(
              l10n.followerCount(count: state.count.toString()),
              style: context.typography.heading.h3,
            ),
          if (state.loading) const LinearProgressIndicator(),
          if (state.failed)
            TextButton(
              onPressed: cubit.load,
              child: Text(context.homeL10n.identity.retry),
            ),
          if (!state.loading && state.items.isEmpty) Text(l10n.noFollowers),
          for (final item in state.items)
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(
                  (item['displayName'] as String).isEmpty
                      ? item['customerUid'] as String
                      : item['displayName'] as String,
                ),
                subtitle: Text(
                  '${item['customerUid']} · ${_indiaDate(context, item['firstFollowedAt'] as int)}',
                ),
              ),
            ),
          if (state.cursor != null)
            TextButton(
              onPressed: state.loading ? null : () => cubit.load(more: true),
              child: Text(context.homeL10n.catalog.more),
            ),
          SizedBox(height: context.spacing.xl),
        ],
      ),
    );
  }
}

String broadcastStatus(BuildContext context, Object? status) =>
    switch (status) {
      'accepted_by_fcm' => context.homeL10n.messaging.accepted,
      'failed' => context.homeL10n.messaging.failed,
      'unknown' => context.homeL10n.messaging.unknown,
      _ => context.homeL10n.messaging.processing,
    };

String _indiaDate(BuildContext context, int timestamp) =>
    MaterialLocalizations.of(context).formatMediumDate(
      DateTime.fromMillisecondsSinceEpoch(
        timestamp,
        isUtc: true,
      ).add(const Duration(hours: 5, minutes: 30)),
    );

class const _BroadcastRecord({required final Map<String, dynamic> item})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(item['title'] as String),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item['body'] as String),
          Text(broadcastStatus(context, item['status'])),
          Text(_indiaDate(context, item['createdAt'] as int)),
        ],
      ),
    ),
  );
}

@RoutePage()
class const BroadcastComposerPage({
  @PathParam('shopId') required final String shopId,
  @QueryParam() final String? shopName,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MessagingActionCubit(
      HomeScope.of(context).loyalty,
      context.read<IdentityCubit>().service,
      'sendBroadcast',
      IdentityRole.owner,
    ),
    child: _BroadcastComposer(shopId: shopId, shopName: shopName),
  );
}

class const _BroadcastComposer({
  required final String shopId,
  final String? shopName,
}) extends StatefulWidget {
  @override
  State<_BroadcastComposer> createState() => _BroadcastComposerState();
}

class _BroadcastComposerState extends State<_BroadcastComposer> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MessagingActionCubit>().state;
    final cubit = context.read<MessagingActionCubit>();
    final l10n = context.homeL10n.messaging;
    final locked = state.busy || state.uncertain || state.result != null;
    return PopScope(
      canPop: !state.authorized || (!state.busy && !state.uncertain),
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.compose)),
        body: !state.authorized
            ? const IdentityUnavailable()
            : ListView(
                padding: EdgeInsets.all(context.spacing.lg),
                children: [
                  Text(
                    widget.shopName ?? widget.shopId,
                    style: context.typography.heading.h3,
                  ),
                  Text(l10n.broadcastHelp),
                  SizedBox(height: context.spacing.md),
                  TextField(
                    controller: _title,
                    enabled: !locked,
                    maxLength: 100,
                    decoration: InputDecoration(labelText: l10n.title),
                  ),
                  TextField(
                    controller: _body,
                    enabled: !locked,
                    maxLength: 1000,
                    maxLines: 5,
                    decoration: InputDecoration(labelText: l10n.body),
                  ),
                  if (state.busy) const LinearProgressIndicator(),
                  if (state.error != null)
                    Text(
                      state.uncertain
                          ? l10n.uncertain
                          : state.error == 'daily_broadcast_limit'
                          ? l10n.dailyLimit
                          : context.homeL10n.loyalty.actionError,
                    ),
                  if (state.result != null) ...[
                    Text(broadcastStatus(context, state.result!['status'])),
                    Text(l10n.deliveryHelp),
                    FilledButton(
                      onPressed: () => context.router.maybePop(),
                      child: Text(context.homeL10n.identity.done),
                    ),
                  ] else
                    FilledButton(
                      onPressed: state.busy
                          ? null
                          : state.uncertain
                          ? cubit.retry
                          : () async {
                              if (_title.text.trim().isEmpty ||
                                  _body.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(l10n.requiredText)),
                                );
                                return;
                              }
                              await cubit.submit({
                                'shopId': widget.shopId,
                                'title': _title.text,
                                'body': _body.text,
                              });
                            },
                      child: Text(
                        state.uncertain
                            ? context.homeL10n.identity.retry
                            : l10n.confirmSend,
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
