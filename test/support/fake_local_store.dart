import 'package:growthmd/data/services/local_store.dart';

/// An in-memory [LocalStore] that keeps whatever the repositories write.
///
/// Persistence tests exercise the real repository logic without a platform
/// plugin or state leaking between tests.
class FakeLocalStore implements LocalStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}
