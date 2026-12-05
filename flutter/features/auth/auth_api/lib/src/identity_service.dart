import 'package:dependencies/equality.dart';

enum IdentityRole { customer, staff, owner }

enum IdentityProvider { google, apple }

/// Server-validated authorization; unavailable data is represented by null.
class IdentitySession extends Equatable {
  const new({
    required this.uid,
    required this.role,
    required this.revision,
    this.shopIds = const [],
    this.displayName = '',
    this.phone = '',
  });

  final String uid;
  final IdentityRole role;
  final int revision;
  final List<String> shopIds;
  final String displayName;
  final String phone;

  @override
  List<Object?> get props => [uid, role, revision, shopIds, displayName, phone];
}

/// Shared identity/authorization port. Provider credentials stay in the impl.
abstract interface class IdentityService {
  IdentitySession? get current;
  Stream<IdentitySession?> get changes;
  Future<bool> restore();
  Future<bool> signIn(IdentityProvider provider);
  Future<void> refresh();
  Future<void> signOut();
  Future<Map<String, dynamic>> execute(
    String operation,
    Map<String, dynamic> data,
  );
  Future<Map<String, dynamic>> directory({
    String? cursor,
    bool members = false,
  });
  Future<void> dispose();
}
