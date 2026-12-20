abstract interface class LoyaltyService {
  Future<Map<String, dynamic>> execute(
    String operation,
    Map<String, dynamic> data,
  );
  Future<Map<String, dynamic>> page(Map<String, dynamic> query);
}

class LoyaltyRejection implements Exception {
  const new(this.code, this.reason);
  final String code;
  final String reason;
}
