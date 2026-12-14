/// Online configuration port. No check-in, stock or reward issuance operations.
abstract interface class CatalogService {
  Future<Map<String, dynamic>> page(Map<String, dynamic> query);
  Future<Map<String, dynamic>> execute(
    String operation,
    Map<String, dynamic> data,
  );
}

/// A definitive backend rejection, distinguished from an uncertain transport error.
class CatalogRejection implements Exception {
  const new(this.code);
  final String code;
}
