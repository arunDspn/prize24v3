import 'dart:convert';
import 'dart:typed_data';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/home/home_page.dart';
import 'package:home_impl/src/presentation/home_shell_page.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:home_impl/src/presentation/messaging/bloc/audit_cubit.dart';
import 'package:home_impl/src/presentation/messaging/bloc/messaging_action_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:share_plus/share_plus.dart';

@RoutePage()
class const AuditPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => AuditCubit(
          HomeScope.of(context).loyalty,
          context.read<IdentityCubit>().service,
        ),
      ),
      BlocProvider(
        create: (_) => MessagingActionCubit(
          HomeScope.of(context).loyalty,
          context.read<IdentityCubit>().service,
          'exportAudit',
          IdentityRole.owner,
        ),
      ),
    ],
    child: const _AuditView(),
  );
}

const _indiaOffset = Duration(hours: 5, minutes: 30);

class const _AuditView() extends StatefulWidget {
  @override
  State<_AuditView> createState() => _AuditViewState();
}

class _AuditViewState extends State<_AuditView> {
  final _actor = TextEditingController();
  final _event = TextEditingController();
  String? _shopId;
  DateTimeRange? _dates;

  @override
  void dispose() {
    _actor.dispose();
    _event.dispose();
    super.dispose();
  }

  int _indiaDay(DateTime date) => DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).subtract(_indiaOffset).millisecondsSinceEpoch;

  Future<void> _chooseDates() async {
    final now = DateTime.now().toUtc().add(_indiaOffset);
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: _dates,
    );
    if (selected != null && mounted) setState(() => _dates = selected);
  }

  Future<void> _share(Map<String, dynamic> result) async {
    if (!mounted ||
        context.read<IdentityCubit>().state.session?.role !=
            IdentityRole.owner) {
      return;
    }
    final cubit = context.read<MessagingActionCubit>();
    try {
      final box = context.findRenderObject();
      final origin = box is RenderBox
          ? box.localToGlobal(Offset.zero) & box.size
          : null;
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              Uint8List.fromList(utf8.encode(result['csv'] as String)),
              mimeType: 'text/csv',
            ),
          ],
          fileNameOverrides: [result['filename'] as String],
          sharePositionOrigin: origin,
        ),
      );
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.homeL10n.audit.exportError)),
        );
      }
    }
    if (mounted) cubit.reset();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AuditCubit>().state;
    final cubit = context.read<AuditCubit>();
    final export = context.watch<MessagingActionCubit>().state;
    final exporter = context.read<MessagingActionCubit>();
    final shops = context.watch<IdentityCubit>().state.shops;
    final l10n = context.homeL10n.audit;
    final locked = export.busy || export.uncertain;
    return BlocListener<MessagingActionCubit, MessagingActionState>(
      listenWhen: (previous, next) =>
          previous.result != next.result && next.result != null,
      listener: (_, state) => _share(state.result!),
      child: PopScope(
        canPop: !state.authorized || !locked,
        child: Scaffold(
          appBar: AppBar(title: Text(l10n.title)),
          body: !state.authorized
              ? const IdentityUnavailable()
              : RefreshIndicator(
                  onRefresh: cubit.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.all(context.spacing.lg),
                    children: [
                      OutlinedButton.icon(
                        onPressed: locked ? null : _chooseDates,
                        icon: const Icon(Icons.date_range),
                        label: Text(
                          _dates == null
                              ? l10n.allDates
                              : '${MaterialLocalizations.of(context).formatShortDate(_dates!.start)} – ${MaterialLocalizations.of(context).formatShortDate(_dates!.end)}',
                        ),
                      ),
                      DropdownButtonFormField<String>(
                        key: ValueKey(_shopId),
                        initialValue: _shopId ?? '',
                        decoration: InputDecoration(labelText: l10n.shop),
                        items: [
                          DropdownMenuItem(
                            value: '',
                            child: Text(l10n.allShops),
                          ),
                          if (_shopId != null &&
                              !shops.any((shop) => shop['id'] == _shopId))
                            DropdownMenuItem(
                              value: _shopId,
                              child: Text(_shopId!),
                            ),
                          for (final shop in shops)
                            DropdownMenuItem(
                              value: shop['id'] as String,
                              child: Text(
                                shop['name'] as String? ?? shop['id'] as String,
                              ),
                            ),
                        ],
                        onChanged: locked
                            ? null
                            : (value) => setState(
                                () => _shopId = value == '' ? null : value,
                              ),
                      ),
                      TextField(
                        controller: _actor,
                        enabled: !locked,
                        decoration: InputDecoration(labelText: l10n.actor),
                      ),
                      TextField(
                        controller: _event,
                        enabled: !locked,
                        decoration: InputDecoration(labelText: l10n.event),
                      ),
                      SizedBox(height: context.spacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: locked
                                  ? null
                                  : () => cubit.apply({
                                      if (_dates != null)
                                        'from': _indiaDay(_dates!.start),
                                      if (_dates != null)
                                        'to':
                                            _indiaDay(_dates!.end) +
                                            const Duration(days: 1)
                                                .inMilliseconds,
                                      'shopId': ?_shopId,
                                      if (_actor.text.trim().isNotEmpty)
                                        'actorUid': _actor.text.trim(),
                                      if (_event.text.trim().isNotEmpty)
                                        'event': _event.text.trim(),
                                    }),
                              child: Text(l10n.apply),
                            ),
                          ),
                          SizedBox(width: context.spacing.sm),
                          OutlinedButton(
                            onPressed: locked
                                ? null
                                : () async {
                                    setState(() {
                                      _dates = null;
                                      _shopId = null;
                                      _actor.clear();
                                      _event.clear();
                                    });
                                    await cubit.apply({});
                                  },
                            child: Text(l10n.clear),
                          ),
                        ],
                      ),
                      OutlinedButton.icon(
                        onPressed: export.busy
                            ? null
                            : export.uncertain
                            ? exporter.retry
                            : () => exporter.submit(state.filters),
                        icon: const Icon(Icons.file_download_outlined),
                        label: Text(
                          export.uncertain
                              ? context.homeL10n.identity.retry
                              : l10n.exportCsv,
                        ),
                      ),
                      if (export.error != null)
                        Text(
                          export.uncertain
                              ? context.homeL10n.messaging.uncertain
                              : export.error == 'export_too_large'
                              ? l10n.exportLimit
                              : l10n.exportError,
                        ),
                      if (state.loading || export.busy)
                        const LinearProgressIndicator(),
                      if (state.failed)
                        TextButton(
                          onPressed: cubit.load,
                          child: Text(context.homeL10n.identity.retry),
                        ),
                      if (!state.loading &&
                          !state.failed &&
                          state.items.isEmpty)
                        Text(l10n.empty),
                      for (final item in state.items) _AuditRecord(item: item),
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
        ),
      ),
    );
  }
}

class const _AuditRecord({required final Map<String, dynamic> item})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final date = DateTime.fromMillisecondsSinceEpoch(
      item['timestamp'] as int,
      isUtc: true,
    ).add(_indiaOffset);
    final local = MaterialLocalizations.of(context);
    final event = item['event'] as String? ?? '';
    return Card(
      child: ExpansionTile(
        title: Text(
          event.replaceAll('_', ' '),
          style: context.typography.heading.h5,
        ),
        subtitle: Text(
          '${local.formatMediumDate(date)} ${local.formatTimeOfDay(TimeOfDay.fromDateTime(date))} · ${item['outcome'] ?? ''}',
        ),
        children: [
          for (final entry in item.entries.where(
            (entry) => entry.key != 'timestamp' && entry.key != 'event',
          ))
            ListTile(
              dense: true,
              title: Text(
                entry.key.replaceAllMapped(
                  RegExp('[A-Z]'),
                  (m) => ' ${m[0]!.toLowerCase()}',
                ),
              ),
              subtitle: SelectableText(entry.value.toString()),
            ),
        ],
      ),
    );
  }
}
