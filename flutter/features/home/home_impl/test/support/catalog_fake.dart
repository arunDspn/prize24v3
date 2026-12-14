import 'dart:async';

import 'package:home_impl/src/domain/catalog_service.dart';

class CatalogFake implements CatalogService {
  final calls = <Map<String, dynamic>>[];
  final queries = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> items = [];
  String? cursor;
  Completer<Map<String, dynamic>>? pendingPage;
  Completer<Map<String, dynamic>>? pendingAction;
  Exception? error;

  @override
  Future<Map<String, dynamic>> execute(
    String operation,
    Map<String, dynamic> data,
  ) async {
    calls.add({'operation': operation, ...data});
    if (error != null) throw error!;
    return pendingAction == null
        ? {'id': 'created'}
        : await pendingAction!.future;
  }

  @override
  Future<Map<String, dynamic>> page(Map<String, dynamic> query) async {
    queries.add(query);
    return pendingPage == null
        ? {'items': items, 'nextCursor': cursor}
        : await pendingPage!.future;
  }
}
