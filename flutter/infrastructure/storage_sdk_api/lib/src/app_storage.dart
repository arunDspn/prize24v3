/// A scoped key-value store.
///
/// Each [AppStorage] instance is logically isolated from every other one
/// obtained via `StorageProvider.forNamespace` — writes made through one
/// namespace's instance are never visible through another's, and [clear]
/// never removes another namespace's data.
abstract interface class AppStorage() {
  /// Reads the string stored at [key], or `null` if absent.
  Future<String?> getString(String key);

  /// Writes [value] at [key].
  Future<void> setString(String key, String value);

  /// Reads the bool stored at [key], or `null` if absent.
  Future<bool?> getBool(String key);

  /// Writes [value] at [key].
  Future<void> setBool(String key, bool value);

  /// Reads the int stored at [key], or `null` if absent.
  Future<int?> getInt(String key);

  /// Writes [value] at [key].
  Future<void> setInt(String key, int value);

  /// Reads the double stored at [key], or `null` if absent.
  Future<double?> getDouble(String key);

  /// Writes [value] at [key].
  Future<void> setDouble(String key, double value);

  /// Reads the string list stored at [key], or `null` if absent.
  Future<List<String>?> getStringList(String key);

  /// Writes [value] at [key].
  Future<void> setStringList(String key, List<String> value);

  /// Removes the value stored at [key], if any.
  Future<void> remove(String key);

  /// Removes every value in this namespace.
  Future<void> clear();

  /// Returns every key currently set in this namespace.
  Future<Set<String>> getKeys();
}
