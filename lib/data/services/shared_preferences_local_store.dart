import 'package:growthmd/data/services/local_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [LocalStore] backed by `shared_preferences`.
///
/// The plugin is the MVP's local store: the data is small (a patient roster and
/// one JSON document per saved round), it works offline on every target the app
/// runs on, and it needs no database migration while the schema is still one
/// version. A store that outgrows it can replace this class without the
/// repositories noticing.
class SharedPreferencesLocalStore implements LocalStore {
  @override
  Future<String?> read(String key) async {
    final preferences = await SharedPreferences.getInstance();

    return preferences.getString(key);
  }

  @override
  Future<void> write(String key, String value) async {
    final preferences = await SharedPreferences.getInstance();

    final saved = await preferences.setString(key, value);

    if (!saved) {
      throw StateError('Could not persist the value under "$key".');
    }
  }
}
