import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/catalog/bloc/catalog_cubit.dart';
import 'package:home_impl/src/presentation/home/home_page.dart';
import 'package:home_impl/src/presentation/home_shell_page.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:home_impl/src/router/home_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

@RoutePage()
class const CatalogPage({
  @PathParam('section') required final String section,
  @QueryParam() final String? shopId,
  @QueryParam() final String? libraryId,
  @QueryParam() final String? bucketId,
  @QueryParam() final int? shopRevision,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CatalogCubit(
      HomeScope.of(context).catalog,
      context.read<IdentityCubit>().service,
      {
        'section': section,
        'shopId': ?shopId,
        'libraryId': ?libraryId,
        'bucketId': ?bucketId,
      },
    ),
    child: _CatalogView(
      section: section,
      shopId: shopId,
      libraryId: libraryId,
      bucketId: bucketId,
      shopRevision: shopRevision,
    ),
  );
}

class const _CatalogView({
  required final String section,
  final String? shopId,
  final String? libraryId,
  final String? bucketId,
  final int? shopRevision,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n.catalog;
    final title = switch (section) {
      'shops' => l10n.shops,
      'libraries' => l10n.libraries,
      'buckets' => l10n.buckets,
      'items' => l10n.items,
      'milestones' => l10n.milestones,
      _ => l10n.title,
    };
    return BlocBuilder<CatalogCubit, CatalogState>(
      builder: (context, state) {
        final cubit = context.read<CatalogCubit>();
        final detail = section == 'shops' && shopId != null;
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: !state.authorized
              ? const IdentityUnavailable()
              : RefreshIndicator(
                  onRefresh: cubit.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.all(context.spacing.lg),
                    children: [
                      if (state.loading || state.saving)
                        const LinearProgressIndicator(),
                      if (state.error != null) ...[
                        Text(state.uncertain ? l10n.uncertain : l10n.loadError),
                        TextButton(
                          onPressed: state.loading || state.saving
                              ? null
                              : cubit.retry,
                          child: Text(context.homeL10n.identity.retry),
                        ),
                      ],
                      if (state.owner &&
                          !detail &&
                          shopRevision == null &&
                          (section != 'milestones' || state.items.isEmpty))
                        FilledButton.icon(
                          onPressed: state.loading || state.saving
                              ? null
                              : () => showDialog<void>(
                                  context: context,
                                  barrierDismissible: false,
                                  useRootNavigator: false,
                                  builder: (_) => _CatalogEditor(
                                    translations: context.homeL10n,
                                    cubit: cubit,
                                    section: section,
                                    libraryId: libraryId,
                                    bucketId: bucketId,
                                    shopId: shopId,
                                  ),
                                ),
                          icon: const Icon(Icons.add),
                          label: Text(l10n.add),
                        ),
                      if (section == 'milestones') Text(l10n.milestoneHelp),
                      if (shopRevision != null) Text(l10n.wholeLibraryHelp),
                      if (!state.loading && state.items.isEmpty)
                        Text(l10n.empty),
                      for (final item in state.items)
                        _CatalogRecord(
                          item: item,
                          section: section,
                          shopId: shopId,
                          libraryId: libraryId,
                          bucketId: bucketId,
                          shopRevision: shopRevision,
                          state: state,
                        ),
                      if (state.cursor != null)
                        TextButton(
                          onPressed: state.loading || state.saving
                              ? null
                              : () => cubit.load(more: true),
                          child: Text(l10n.more),
                        ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

class const _CatalogRecord({
  required final Map<String, dynamic> item,
  required final String section,
  required final CatalogState state,
  final String? shopId,
  final String? libraryId,
  final String? bucketId,
  final int? shopRevision,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n.catalog;
    final cubit = context.read<CatalogCubit>();
    final recordId = item['id'] as String;
    final enabled = !state.loading && !state.saving;
    final detail = section == 'shops' && shopId != null;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(context.spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              section == 'milestones'
                  ? l10n.visitThreshold(visits: item['visits'].toString())
                  : item['name'] as String? ?? recordId,
              style: context.typography.heading.h5,
            ),
            if (item['active'] == false) Text(l10n.inactive),
            if (section == 'buckets')
              Text(
                item['independentAllocationEnabled'] == true
                    ? l10n.independentOn
                    : l10n.independentOff,
              ),
            if (section == 'buckets' &&
                item['active'] == true &&
                item['independentAllocationEnabled'] == true &&
                (shopId != null || state.owner) &&
                shopRevision == null)
              FilledButton.icon(
                onPressed: enabled
                    ? () => context.router.push(
                        shopId == null
                            ? GiftShopRoute(
                                libraryId: libraryId!,
                                bucketId: recordId,
                              )
                            : GiftPickerRoute(
                                shopId: shopId!,
                                bucketId: recordId,
                              ),
                      )
                    : null,
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(context.homeL10n.gifts.bucketScanner),
              ),
            if (state.owner)
              TextButton.icon(
                onPressed: enabled
                    ? () => showDialog<void>(
                        context: context,
                        barrierDismissible: false,
                        useRootNavigator: false,
                        builder: (_) => _CatalogEditor(
                          translations: context.homeL10n,
                          cubit: cubit,
                          section: section,
                          item: item,
                          shopId: shopId,
                          libraryId: libraryId,
                          bucketId: bucketId,
                        ),
                      )
                    : null,
                icon: const Icon(Icons.edit_outlined),
                label: Text(l10n.edit),
              ),
            if (!detail && section != 'items' && section != 'milestones')
              OutlinedButton(
                onPressed: enabled
                    ? () async {
                        await context.router.push(
                          CatalogRoute(
                            section: switch (section) {
                              'shops' => 'shops',
                              'libraries' => 'buckets',
                              _ => 'items',
                            },
                            shopId: section == 'shops' ? recordId : shopId,
                            libraryId: section == 'libraries'
                                ? recordId
                                : libraryId,
                            bucketId: section == 'buckets' ? recordId : null,
                          ),
                        );
                        await cubit.load();
                      }
                    : null,
                child: Text(l10n.open),
              ),
            if (shopRevision != null)
              FilledButton(
                onPressed: enabled && item['active'] == true
                    ? () async {
                        final success = await cubit.save('setShopLibrary', {
                          'shopId': shopId,
                          'libraryId': recordId,
                          'revision': shopRevision,
                        });
                        if (success && context.mounted) {
                          await context.router.maybePop();
                        }
                      }
                    : null,
                child: Text(l10n.connect),
              ),
            if (detail) ...[
              if (item['status'] == 'active')
                FilledButton.icon(
                  onPressed: enabled
                      ? () =>
                            context.router.push(CheckInRoute(shopId: recordId))
                      : null,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: Text(context.homeL10n.loyalty.checkIn),
                ),
              Text(
                item['giftLibraryId'] == null
                    ? l10n.disconnected
                    : l10n.connected,
              ),
              if (state.owner)
                OutlinedButton(
                  onPressed: enabled
                      ? () async {
                          await context.router.push(
                            CatalogRoute(
                              section: 'libraries',
                              shopId: recordId,
                              shopRevision: item['revision'] as int? ?? 0,
                            ),
                          );
                          await cubit.load();
                        }
                      : null,
                  child: Text(l10n.chooseLibrary),
                ),
              if (item['giftLibraryId'] != null) ...[
                OutlinedButton(
                  onPressed: enabled
                      ? () => context.router.push(
                          CatalogRoute(
                            section: 'libraries',
                            shopId: recordId,
                            libraryId: item['giftLibraryId'] as String,
                          ),
                        )
                      : null,
                  child: Text(l10n.openLibrary),
                ),
                if (state.owner)
                  TextButton(
                    onPressed: enabled
                        ? () => cubit.save('setShopLibrary', {
                            'shopId': recordId,
                            'libraryId': null,
                            'revision': item['revision'] as int? ?? 0,
                          })
                        : null,
                    child: Text(l10n.disconnect),
                  ),
              ],
              OutlinedButton(
                onPressed: enabled
                    ? () => context.router.push(
                        CatalogRoute(section: 'milestones', shopId: recordId),
                      )
                    : null,
                child: Text(l10n.milestones),
              ),
              if (state.owner)
                FilledButton.icon(
                  onPressed: enabled
                      ? () => context.router.push(
                          AddStaffScannerRoute(shopId: recordId),
                        )
                      : null,
                  icon: const Icon(Icons.person_add_alt),
                  label: Text(context.homeL10n.identity.addStaff),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class const _CatalogEditor({
  required final HomeTranslations translations,
  required final CatalogCubit cubit,
  required final String section,
  final Map<String, dynamic>? item,
  final String? libraryId,
  final String? bucketId,
  final String? shopId,
}) extends StatefulWidget {
  @override
  State<_CatalogEditor> createState() => _CatalogEditorState();
}

class _CatalogEditorState extends State<_CatalogEditor> {
  late final TextEditingController _name;
  late bool _active;
  late bool _independent;
  bool _attempted = false;
  Map<String, dynamic>? _submitted;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: widget.section == 'milestones'
          ? (widget.item?['visits']?.toString() ?? '')
          : (widget.item?['name'] as String? ?? ''),
    );
    _active = widget.item?['active'] as bool? ?? true;
    _independent = widget.item?['independentAllocationEnabled'] == true;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.translations.catalog;
    final milestone = widget.section == 'milestones';
    return BlocBuilder<CatalogCubit, CatalogState>(
      bloc: widget.cubit,
      builder: (context, state) {
        final locked = state.saving || state.uncertain || !state.owner;
        return PopScope(
          canPop: !state.saving,
          child: AlertDialog(
            title: Text(widget.item == null ? l10n.add : l10n.edit),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!state.owner) Text(l10n.accessChanged),
                  TextField(
                    key: const ValueKey('catalog-name'),
                    controller: _name,
                    enabled: !locked,
                    maxLength: milestone ? null : 100,
                    keyboardType: milestone ? TextInputType.number : null,
                    decoration: InputDecoration(
                      labelText: milestone ? l10n.visits : l10n.name,
                      errorText: _attempted && !_valid
                          ? l10n.invalidFields
                          : null,
                    ),
                  ),
                  if (!milestone && widget.section != 'shops')
                    SwitchListTile(
                      title: Text(l10n.active),
                      value: _active,
                      onChanged: locked
                          ? null
                          : (value) => setState(() => _active = value),
                    ),
                  if (widget.section == 'buckets') ...[
                    SwitchListTile(
                      key: const ValueKey('independent-allocation-switch'),
                      title: Text(l10n.independentSwitch),
                      value: _independent,
                      onChanged: locked
                          ? null
                          : (value) => setState(() => _independent = value),
                    ),
                    Text(l10n.independentHelp),
                  ],
                  if (milestone) Text(l10n.milestoneHelp),
                  if (state.error != null)
                    Text(
                      state.uncertain
                          ? l10n.uncertain
                          : state.error == 'failed-precondition'
                          ? l10n.conflict
                          : l10n.saveError,
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: state.saving
                    ? null
                    : () => context.router.maybePop(),
                child: Text(l10n.close),
              ),
              FilledButton(
                onPressed: state.saving || !state.owner ? null : _save,
                child: Text(
                  state.uncertain
                      ? widget.translations.identity.retry
                      : widget.translations.identity.save,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  bool get _valid => widget.section == 'milestones'
      ? (int.tryParse(_name.text.trim()) ?? 0) > 0
      : _name.text.trim().isNotEmpty && _name.text.length <= 100;

  Future<void> _save() async {
    setState(() => _attempted = true);
    if (!_valid) return;
    final kind = switch (widget.section) {
      'shops' => 'Shop',
      'libraries' => 'Library',
      'buckets' => 'Bucket',
      'items' => 'Item',
      _ => 'Milestone',
    };
    _submitted ??= {
      if (widget.section == 'milestones')
        'visits': int.parse(_name.text.trim())
      else ...{
        'name': _name.text.trim(),
        if (widget.section != 'shops') 'active': _active,
      },
      if (widget.item != null) ...{
        if (widget.section == 'shops')
          'shopId': widget.item!['id']
        else
          'id': widget.item!['id'],
        'revision': widget.item!['revision'] ?? 0,
      },
      if (widget.section == 'milestones') 'shopId': widget.shopId,
      if (widget.section == 'buckets' || widget.section == 'items')
        'libraryId': widget.libraryId,
      if (widget.section == 'items') 'bucketId': widget.bucketId,
      if (widget.section == 'buckets')
        'independentAllocationEnabled': _independent,
    };
    final success = await widget.cubit.save(
      '${widget.item == null ? 'create' : 'update'}$kind',
      _submitted!,
    );
    if (!mounted) return;
    if (success) {
      await context.router.maybePop();
    } else if (!widget.cubit.state.uncertain) {
      _submitted = null;
    }
  }
}
