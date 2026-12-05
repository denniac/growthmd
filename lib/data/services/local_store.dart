/// A small key-value store for the data the app keeps on the device.
///
/// The repositories depend on this contract instead of on a concrete plugin, so
/// their persistence and recovery paths can be exercised in tests with an
/// in-memory implementation. Values are JSON strings: the store does not shape
/// the data, it only keeps it.
abstract interface class LocalStore {
  /// The value stored under [key], or null when nothing was written yet.
  Future<String?> read(String key);

  /// Replaces the value stored under [key].
  ///
  /// Throws when the device refuses to write, because a repository that
  /// silently swallowed a failed write would claim a measurement was saved when
  /// it was not.
  Future<void> write(String key, String value);
}
