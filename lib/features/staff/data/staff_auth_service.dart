import 'package:supabase_flutter/supabase_flutter.dart';

class StaffAuthService {
  StaffAuthService._();

  static final SupabaseClient _client = Supabase.instance.client;

  static GoTrueClient get _auth => _client.auth;

  static Stream<AuthState> get authStateChanges => _auth.onAuthStateChange;

  static User? get currentUser => _auth.currentUser;

  static bool isStaffUser(User? user) {
    return user?.appMetadata['role'] == 'staff';
  }

  static Future<User> signInAsStaff(String email, String password) async {
    final response = await _auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    final user = response.user;

    if (user == null || !isStaffUser(user)) {
      await _auth.signOut();
      throw StateError('هذا الحساب لا يملك صلاحية دخول الموظفين.');
    }

    return user;
  }

  static Future<bool> hasValidStaffSession() async {
    final user = _auth.currentUser;

    if (user == null) return false;

    if (!isStaffUser(user)) {
      await _auth.signOut();
      return false;
    }

    return true;
  }

  static Future<void> signOut() async {
    await _auth.signOut();
  }
}
