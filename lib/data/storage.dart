import 'package:shared_preferences/shared_preferences.dart';

/// Where the POS document lives. Swapped out in tests so the store can be
/// exercised without a platform plugin.
abstract class StateStorage {
  Future<String?> read();
  Future<void> write(String value);
}

class SharedPreferencesStorage implements StateStorage {
  const SharedPreferencesStorage();

  static const String key = 'restaurant_pos_state_v1';

  @override
  Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  @override
  Future<void> write(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }
}

class MemoryStorage implements StateStorage {
  MemoryStorage([this._value]);

  String? _value;

  String? get value => _value;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> write(String value) async => _value = value;
}
