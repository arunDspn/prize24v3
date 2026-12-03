/// The transport layer's view of the installation's device identifier.
///
/// Many backends bind a session to a device and expect it on every request.
/// The app registers one implementation in the global service locator; a
/// client that supports it attaches the value as a header (`network_sdk_dio`
/// does, under `DioConfig.deviceIdHeader`). Resolved lazily and optionally,
/// like [AuthTokenProvider]: with nothing registered, no header is sent.
abstract interface class DeviceIdProvider() {
  /// A stable id for this installation, or `null` when none is available yet.
  Future<String?> get deviceId;
}
