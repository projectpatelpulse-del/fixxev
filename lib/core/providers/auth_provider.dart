import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:fixxev/core/services/api_service.dart';

class AuthProvider with ChangeNotifier {
  final _apiService = ApiService();
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);

  bool _isAuthenticated = false;
  Map<String, dynamic>? _user;
  String? _token;

  bool get isAuthenticated => _isAuthenticated;
  Map<String, dynamic>? get user => _user;
  String? get token => _token;

  Future<void> loginWithEmail(String email, String password) async {
    try {
      final res = await _apiService.login(email, password);
      _isAuthenticated = true;
      _user = res['user'];
      _token = res['token'];
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> loginWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final res = await _apiService.googleAuth({
        'email': googleUser.email,
        'name': googleUser.displayName ?? 'Google User',
        'googleId': googleUser.id,
        'profileImage': googleUser.photoUrl,
      });

      _isAuthenticated = true;
      _user = res['user'];
      _token = res['token'];
      notifyListeners();
      return _user;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signUp(
    String email,
    String password, {
    bool isGoogle = false,
    String? googleId,
  }) async {
    try {
      final res = await _apiService.signup({
        'name': email.split('@')[0],
        'email': email,
        'password': password,
        'isGoogleUser': isGoogle,
        'googleId': googleId,
      });
      _isAuthenticated = true;
      _user = res['user'];
      _token = res['token'];
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  void logout() {
    _googleSignIn.signOut();
    _isAuthenticated = false;
    _user = null;
    _token = null;
    notifyListeners();
  }
}
