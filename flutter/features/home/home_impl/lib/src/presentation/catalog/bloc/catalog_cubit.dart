import 'dart:async';
import 'dart:convert';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/equality.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/domain/catalog_service.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';

class CatalogState extends Equatable {
  const new({
    this.session,
    this.items = const [],
    this.cursor,
    this.loading = false,
    this.saving = false,
    this.error,
    this.uncertain = false,
  });
  final IdentitySession? session;
  final List<Map<String, dynamic>> items;
  final String? cursor;
  final bool loading;
  final bool saving;
  final String? error;
  final bool uncertain;
  bool get owner => session?.role == IdentityRole.owner;
  bool get authorized =>
      session != null && session!.role != IdentityRole.customer;
  @override
  List<Object?> get props => [
    session,
    items,
    cursor,
    loading,
    saving,
    error,
    uncertain,
  ];
}

class CatalogCubit extends Cubit<CatalogState> {
  new(this.catalog, this.identity, this.query)
    : super(CatalogState(session: identity.current)) {
    _actorUid = identity.current?.uid;
    _subscription = identity.changes.listen((session) {
      _epoch++;
      if (session != null && session.uid != _actorUid) {
        _clearPending();
        _actorUid = session.uid;
      }
      emit(CatalogState(session: session));
      if (state.authorized) unawaited(load());
    });
    if (state.authorized) unawaited(load());
  }
  final CatalogService catalog;
  final IdentityService identity;
  final Map<String, dynamic> query;
  late final StreamSubscription<IdentitySession?> _subscription;
  int _epoch = 0;
  String? _pendingKey;
  String? _pendingRequest;
  String? _actorUid;
  String? _pendingOperation;
  Map<String, dynamic>? _pendingData;

  void _clearPending() {
    _pendingKey = null;
    _pendingRequest = null;
    _pendingOperation = null;
    _pendingData = null;
  }

  Future<void> retry() async {
    if (_pendingOperation != null && _pendingData != null) {
      await save(_pendingOperation!, _pendingData!);
    } else {
      await load();
    }
  }

  Future<void> load({bool more = false}) async {
    if (!state.authorized || state.loading || state.saving) return;
    final epoch = _epoch;
    final old = state;
    emit(
      CatalogState(
        session: old.session,
        items: old.items,
        cursor: old.cursor,
        loading: true,
        uncertain: _pendingKey != null,
      ),
    );
    try {
      final response = await catalog.page({
        ...query,
        if (more && old.cursor != null) 'cursor': old.cursor,
      });
      if (isClosed || epoch != _epoch) return;
      emit(
        CatalogState(
          session: old.session,
          items: [
            if (more) ...old.items,
            ...(response['items'] as List).map(
              (e) => Map<String, dynamic>.from(e as Map),
            ),
          ],
          cursor: response['nextCursor'] as String?,
          error: _pendingKey == null ? null : 'uncertain',
          uncertain: _pendingKey != null,
        ),
      );
    } on Exception catch (error) {
      if (!isClosed && epoch == _epoch) {
        // Do not display stale operational configuration after a denied refresh.
        emit(
          CatalogState(
            session: _denied(error) ? null : old.session,
            error: 'load',
          ),
        );
      }
    }
  }

  Future<bool> save(String operation, Map<String, dynamic> data) async {
    if (!state.owner || state.loading || state.saving) return false;
    final old = state;
    final epoch = _epoch;
    final key = jsonEncode([old.session!.uid, operation, data]);
    if (_pendingKey != null && _pendingKey != key) {
      emit(
        CatalogState(
          session: old.session,
          items: old.items,
          cursor: old.cursor,
          error: 'uncertain',
          uncertain: true,
        ),
      );
      return false;
    }
    if (_pendingKey != key) {
      _pendingKey = key;
      _pendingRequest = identityRequestId();
      _pendingOperation = operation;
      _pendingData = Map<String, dynamic>.from(data);
    }
    emit(
      CatalogState(
        session: old.session,
        items: old.items,
        cursor: old.cursor,
        saving: true,
      ),
    );
    try {
      await catalog.execute(operation, {...data, 'requestId': _pendingRequest});
      if (_pendingKey == key) _clearPending();
      if (isClosed || epoch != _epoch) return false;
      emit(CatalogState(session: old.session, items: old.items));
      await load();
      return true;
    } on Exception catch (error) {
      if (error is CatalogRejection) {
        if (_pendingKey == key) _clearPending();
      }
      if (!isClosed && epoch == _epoch) {
        emit(
          CatalogState(
            session: _denied(error) ? null : old.session,
            items: _denied(error) ? const [] : old.items,
            cursor: old.cursor,
            error: error is CatalogRejection ? error.code : 'uncertain',
            uncertain: error is! CatalogRejection,
          ),
        );
      }
      return false;
    }
  }

  bool _denied(Exception error) =>
      error is CatalogRejection &&
      ['permission-denied', 'unauthenticated'].contains(error.code);

  @override
  Future<void> close() async {
    _epoch++;
    await _subscription.cancel();
    await super.close();
  }
}
