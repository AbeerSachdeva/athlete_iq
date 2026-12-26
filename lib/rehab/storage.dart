import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Where the app keeps the user's saved choices and history.
///
/// The app only ever reads and writes one JSON document, so moving to a cloud
/// database means writing one new class that implements this interface (for
/// example a `FirestoreRehabStorage` keyed by the signed-in user's id) and
/// passing it to `RehabStore(storage: ...)`. Nothing else needs to change.
abstract class RehabStorage {
  /// The saved document, or null if nothing has been saved yet.
  Future<Map<String, dynamic>?> read();

  Future<void> write(Map<String, dynamic> data);

  Future<void> clear();
}

/// Saves on this device (browser local storage on the web).
class LocalRehabStorage implements RehabStorage {
  final String key;
  const LocalRehabStorage({this.key = 'athleteiq_state_v1'});

  @override
  Future<Map<String, dynamic>?> read() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(Map<String, dynamic> data) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(key, jsonEncode(data));
  }

  @override
  Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(key);
  }
}

/// Keeps everything in memory. Used by tests.
class MemoryRehabStorage implements RehabStorage {
  Map<String, dynamic>? data;
  @override
  Future<Map<String, dynamic>?> read() async => data;
  @override
  Future<void> write(Map<String, dynamic> d) async =>
      data = jsonDecode(jsonEncode(d)) as Map<String, dynamic>;
  @override
  Future<void> clear() async => data = null;
}
