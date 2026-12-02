import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Persiste la sesión de Supabase (el JWT del usuario, como JSON) en el
/// almacenamiento seguro del sistema (Keychain / EncryptedSharedPreferences)
/// en lugar de SharedPreferences.
///
/// Se pasa a `Supabase.initialize(authOptions: ...)`; el token nunca queda en
/// texto plano ni en el almacén por defecto de la librería.
class AlmacenSeguro extends LocalStorage {
  const AlmacenSeguro();

  static const _storage = FlutterSecureStorage();
  static const _clave = 'supabase_sesion';

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async =>
      await _storage.read(key: _clave) != null;

  @override
  Future<String?> accessToken() => _storage.read(key: _clave);

  @override
  Future<void> removePersistedSession() => _storage.delete(key: _clave);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _storage.write(key: _clave, value: persistSessionString);
}
