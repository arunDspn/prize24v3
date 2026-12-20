import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/home/home_page.dart';
import 'package:home_impl/src/presentation/home_shell_page.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:home_impl/src/presentation/loyalty/bloc/loyalty_page_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

@RoutePage()
class const ProgressPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LoyaltyPageCubit(
      HomeScope.of(context).loyalty,
      context.read<IdentityCubit>().service,
      {'section': 'progress'},
    ),
    child: const _ProgressView(),
  );
}

class const _ProgressView() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<LoyaltyPageCubit>().state;
    final cubit = context.read<LoyaltyPageCubit>();
    final l10n = context.homeL10n.loyalty;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.myVisits)),
      body: !state.authorized
          ? const IdentityUnavailable()
          : RefreshIndicator(
              onRefresh: cubit.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(context.spacing.lg),
                children: [
                  if (state.loading) const LinearProgressIndicator(),
                  if (state.failed) ...[
                    Text(l10n.actionError),
                    TextButton(
                      onPressed: cubit.load,
                      child: Text(context.homeL10n.identity.retry),
                    ),
                  ],
                  if (!state.loading && !state.failed && state.items.isEmpty)
                    Text(l10n.noVisits),
                  for (final progress in state.items)
                    _ShopProgress(progress: progress),
                  if (state.cursor != null)
                    TextButton(
                      onPressed: state.loading
                          ? null
                          : () => cubit.load(more: true),
                      child: Text(context.homeL10n.catalog.more),
                    ),
                ],
              ),
            ),
    );
  }
}

class const _ShopProgress({required final Map<String, dynamic> progress})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n.loyalty;
    final visits = progress['eligibleVisitCount'] as int;
    final next = progress['nextMilestoneVisit'] as int?;
    final earned = (progress['earned'] as List).cast<Map<Object?, Object?>>();
    return Card(
      child: Padding(
        padding: EdgeInsets.all(context.spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              progress['shopName'] as String,
              style: context.typography.heading.h5,
            ),
            Text(l10n.visitCount(visits: visits.toString())),
            if (next != null) ...[
              SizedBox(height: context.spacing.sm),
              LinearProgressIndicator(value: visits / next),
              Text(l10n.nextTarget(visits: next.toString())),
            ] else
              Text(l10n.noUpcoming),
            for (final milestone in earned) ...[
              SizedBox(height: context.spacing.sm),
              Text(l10n.earnedTarget(visits: milestone['visits'].toString())),
              if (milestone['status'] == 'PENDING_OWNER_ALLOCATION')
                Text(l10n.pendingReward),
            ],
          ],
        ),
      ),
    );
  }
}
