import 'package:dependencies/equality.dart';

enum IdentityRole { customer, staff, owner }

enum IdentityProvider { google, apple }

/// Server-validated authorization; unavailable data is represented by null.
class IdentitySession extends Equatable {
  const new({
    required this.uid,
    required this.role,
    this.shopIds = const [],
    this.displayName = '',
    this.phone = '',
    this.marketingEnabled = false,
  });

  final String uid;
  final IdentityRole role;
  final List<String> shopIds;
  final String displayName;
  final String phone;
  final bool marketingEnabled;

  @override
  List<Object?> get props => [
    uid,
    role,
    shopIds,
    displayName,
    phone,
    marketingEnabled,
  ];
}

/// A public shop announcement, delivered through FCM. No device token is exposed.
class const ShopAnnouncement({
  required final String shopId,
  required final String broadcastId,
  final bool opened = false,
});

/// Shared identity/authorization port. Provider credentials stay in the impl.
abstract interface class IdentityService {
  IdentitySession? get current;
  Stream<IdentitySession?> get changes;
  Future<bool> restore();
  Future<bool> signIn(IdentityProvider provider);
  Future<void> refresh();
  Future<void> signOut();
  Stream<ShopAnnouncement> get announcements;
  Future<ShopAnnouncement?> initialAnnouncement();
  Future<bool> syncNotifications({bool requestPermission = false});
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
