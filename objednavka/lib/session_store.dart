import 'package:shared_preferences/shared_preferences.dart';

class SessionStore {
  static const _kToken = 'auth_token';
  static const _kUserId = 'auth_user_id';
  static const _kName = 'auth_name';
  static const _kRole = 'auth_role';
  static const _kPrimaryHex = 'auth_primary_hex';

  static Future<void> save({
    required String token,
    required int userId,
    required String name,
    required String role,
    required String primaryHex,
  }) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kToken, token);
    await p.setInt(_kUserId, userId);
    await p.setString(_kName, name);
    await p.setString(_kRole, role);
    await p.setString(_kPrimaryHex, primaryHex);
  }

  static Future<Session?> load() async {
    final p = await SharedPreferences.getInstance();
    final token = p.getString(_kToken);
    final userId = p.getInt(_kUserId);

    if (token == null || token.isEmpty || userId == null) return null;

    return Session(
      token: token,
      userId: userId,
      name: p.getString(_kName) ?? '',
      role: p.getString(_kRole) ?? '',
      primaryHex: p.getString(_kPrimaryHex) ?? '#6366F1',
    );
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kToken);
    await p.remove(_kUserId);
    await p.remove(_kName);
    await p.remove(_kRole);
    await p.remove(_kPrimaryHex);
  }
}

class Session {
  final String token;
  final int userId;
  final String name;
  final String role;
  final String primaryHex;

  Session({
    required this.token,
    required this.userId,
    required this.name,
    required this.role,
    required this.primaryHex,
  });
}
