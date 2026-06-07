import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final _db = Supabase.instance.client;

  // Web Client ID dari Google Cloud Console. 
  // WAJIB diganti dengan Client ID bertipe "Web application" Anda agar idToken tidak null di Android!
  static const _webClientId = '910421245019-ldmcodjfuqgr9cd8c92rf0glcqrlu9c7.apps.googleusercontent.com'; // Nanti user ganti ini

  // Cek apakah user sedang login
  User? get currentUser => _db.auth.currentUser;

  // Dapatkan stream status auth (berguna untuk update UI otomatis)
  Stream<AuthState> get authStateChanges => _db.auth.onAuthStateChange;

  // Login dengan Email & Password
  Future<AuthResponse> signInWithEmail(String email, String password) async {
    return await _db.auth.signInWithPassword(email: email, password: password);
  }

  // Register dengan Email, Password, & Nama
  Future<AuthResponse> signUpWithEmail(String email, String password, String name) async {
    final res = await _db.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': name}, // Simpan nama di metadata
    );
    return res;
  }

  // Login dengan Google secara NATIVE (Tanpa Browser)
  Future<void> signInWithGoogle() async {
    // 1. Inisialisasi GoogleSignIn dengan Web Client ID
    final GoogleSignIn googleSignIn = GoogleSignIn(
      serverClientId: _webClientId,
    );

    // 2. Trigger alur login pop-up akun Google asli Android
    final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
    if (googleUser == null) {
      // User membatalkan login
      return;
    }

    // 3. Ambil token autentikasi Google
    final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
    final accessToken = googleAuth.accessToken;
    final idToken = googleAuth.idToken;

    if (idToken == null) {
      throw 'Gagal mendapatkan Google ID Token. Pastikan _webClientId sudah benar.';
    }

    // 4. Masuk ke Supabase menggunakan ID Token
    await _db.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );
  }

  // Logout
  Future<void> signOut() async {
    await _db.auth.signOut();
  }

  // Cek role user (apakah admin?)
  Future<String> getUserRole() async {
    if (currentUser == null) return 'user';
    try {
      final data = await _db
          .from('profiles')
          .select('role')
          .eq('id', currentUser!.id)
          .maybeSingle();
      if (data != null && data['role'] != null) {
        return data['role'] as String;
      }
    } catch (_) {}
    return 'user';
  }
}
