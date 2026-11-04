import 'package:growthmd/core/storage/local_store.dart';

/// An in-memory [LocalStore] that keeps whatever the repositories write.
///
/// The persistence tests need the real repository logic without a platform
/// plugin, and the asset tests need the real bundle with a store that does not
/// leak between tests.
class FakeLocalStore implements LocalStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}
