import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const appSecureStorage = FlutterSecureStorage(
  aOptions: AndroidOptions(encryptedSharedPreferences: true),
);

class SecureSupabaseLocalStorage extends LocalStorage {
  SecureSupabaseLocalStorage({required this.persistSessionKey});

  final String persistSessionKey;
  final SharedPreferencesLocalStorage _webStorage =
      SharedPreferencesLocalStorage(
        persistSessionKey: 'sb-bgmdndjcwkonqrzttvlb-auth-token',
      );

  @override
  Future<void> initialize() async {
    if (kIsWeb) {
      await _webStorage.initialize();
      return;
    }

    final secureSession = await appSecureStorage.read(key: persistSessionKey);
    if (secureSession != null) return;

    await _webStorage.initialize();
    final legacySession = await _webStorage.accessToken();
    if (legacySession == null) return;
    await appSecureStorage.write(key: persistSessionKey, value: legacySession);
    await _webStorage.removePersistedSession();
  }

  @override
  Future<bool> hasAccessToken() async {
    if (kIsWeb) return _webStorage.hasAccessToken();
    return await appSecureStorage.containsKey(key: persistSessionKey);
  }

  @override
  Future<String?> accessToken() {
    if (kIsWeb) return _webStorage.accessToken();
    return appSecureStorage.read(key: persistSessionKey);
  }

  @override
  Future<void> removePersistedSession() async {
    if (kIsWeb) {
      await _webStorage.removePersistedSession();
    } else {
      await appSecureStorage.delete(key: persistSessionKey);
    }
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    if (kIsWeb) {
      await _webStorage.persistSession(persistSessionString);
    } else {
      await appSecureStorage.write(
        key: persistSessionKey,
        value: persistSessionString,
      );
    }
  }
}
