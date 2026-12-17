// lib/cloud/auth_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';

/// Мизоҷи умумии Supabase барои тамоми барнома.
SupabaseClient get supabase => Supabase.instance.client;

const _domain = 'rohnamoi.app';
final _usernamePattern = RegExp(r'^[a-z0-9_.]{3,30}$');

String _email(String username) => '${username.trim().toLowerCase()}@$_domain';

/// Санҷиши номи корбар. Хато бошад — матни хато, вагарна null.
String? checkUsername(String? value) {
  final name = (value ?? '').trim().toLowerCase();
  if (name.isEmpty) return 'Номи корбарро ворид кунед';
  if (!_usernamePattern.hasMatch(name)) {
    return 'Танҳо ҳарфҳои лотинӣ, рақам, _ ва . (3–30 аломат)';
  }
  return null;
}

/// Санҷиши парол.
String? checkPassword(String? value) {
  if ((value ?? '').length < 6) return 'Парол на камтар аз 6 аломат бошад';
  return null;
}

/// Профили корбар аз ҷадвали profiles.
class Profile {
  const Profile({
    required this.id,
    required this.username,
    required this.fullName,
    required this.school,
    required this.role,
  });

  final String id, username, fullName, school, role;
  bool get isAdmin => role == 'admin';

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    id: json['id'] as String,
    username: json['username'] as String? ?? '',
    fullName: json['full_name'] as String? ?? '',
    school: json['school'] as String? ?? '',
    role: json['role'] as String? ?? 'teacher',
  );
}

class AuthService {
  static User? get user => supabase.auth.currentUser;
  static bool get signedIn => user != null;
  static Stream<AuthState> get changes => supabase.auth.onAuthStateChange;

  static Future<void> signUp({
    required String username,
    required String password,
    required String fullName,
    required String school,
  }) => _guard(() async {
    final name = username.trim().toLowerCase();
    await supabase.auth.signUp(
      email: _email(name),
      password: password,
      data: {
        'username': name,
        'full_name': fullName.trim(),
        'school': school.trim(),
      },
    );
  });

  static Future<void> signIn(String username, String password) =>
      _guard(() async {
        await supabase.auth.signInWithPassword(
          email: _email(username),
          password: password,
        );
      });

  static Future<void> signOut() => _guard(() => supabase.auth.signOut());

  static Future<Profile?> profile() async {
    final id = user?.id;
    if (id == null) return null;
    final row = await supabase
        .from('profiles')
        .select()
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  }

  /// Хатоҳои Supabase-ро ба паёми фаҳмои тоҷикӣ табдил медиҳад.
  static Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on AuthException catch (error) {
      throw FormatException(_message(error));
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Пайваст нашуд. Интернетро санҷед.');
    }
  }

  static String _message(AuthException error) {
    final text = error.message.toLowerCase();
    if (text.contains('invalid login')) return 'Ном ё парол нодуруст аст.';
    if (text.contains('already')) return 'Ин ном аллакай банд аст.';
    if (text.contains('password')) {
      return 'Парол на камтар аз 6 аломат бошад.';
    }
    if (text.contains('confirm')) {
      return 'Дар Supabase «Confirm email»-ро хомӯш кунед.';
    }
    return 'Хато: ${error.message}';
  }
}
