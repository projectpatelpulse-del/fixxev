import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixxev/core/services/api_service.dart';

class AuthProvider with ChangeNotifier {
  final _apiService = ApiService();
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId:
        '440998529994-gj7gfdv7j1frbfrjt76v3k1v641aigfh.apps.googleusercontent.com',
    scopes: ['email', 'profile'],
  );

  bool _isAuthenticated = false;
  bool _isAutoLoggingIn = true; // Start true to check session
  Map<String, dynamic>? _user;
  String? _token;

  bool get isAuthenticated => _isAuthenticated;
  bool get isAutoLoggingIn => _isAutoLoggingIn;
  Map<String, dynamic>? get user => _user;
  String? get token => _token;

  AuthProvider() {
    _tryAutoLogin();
  }

  Future<void> _tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey('userData')) {
      _isAutoLoggingIn = false;
      notifyListeners();
      return;
    }

    final extractedUserData =
        json.decode(prefs.getString('userData')!) as Map<String, dynamic>;

    // Check if token is present
    if (extractedUserData['token'] == null) {
      _isAutoLoggingIn = false;
      notifyListeners();
      return;
    }

    // Optionally: Check expiry if you saved it

    _token = extractedUserData['token'];
    _user = extractedUserData['user'];
    _isAuthenticated = true;
    _isAutoLoggingIn = false;
    notifyListeners();
  }

  Future<void> _saveSession(Map<String, dynamic> user, String token) async {
    final prefs = await SharedPreferences.getInstance();
    final userData = json.encode({'token': token, 'user': user});
    await prefs.setString('userData', userData);
  }

  Future<void> loginWithEmail(String email, String password) async {
    try {
      final res = await _apiService.login(email, password);
      _user = res['user'];
      _token = res['token'];
      _isAuthenticated = true;
      _saveSession(_user!, _token!);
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
        'name': (googleUser.displayName?.isNotEmpty ?? false)
            ? googleUser.displayName!
            : (googleUser.email.split('@').first.isNotEmpty
                  ? googleUser.email.split('@').first
                  : 'FixxEV User'),
        'googleId': googleUser.id,
        'profileImage': googleUser.photoUrl,
      });

      _user = res['user'];
      _token = res['token'];
      _isAuthenticated = true;
      _saveSession(_user!, _token!);
      notifyListeners();
      return _user;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateUserProfile(Map<String, dynamic> data) async {
    try {
      final res = await _apiService.updateProfile(data);
      _user = res['user'];
      _token = res['token'];
      _saveSession(
        _user!,
        _token!,
      ); // Update stored session with new profile data
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signUp(
    String email,
    String password, {
    bool isGoogle = false,
    String? googleId,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final data = {
        'name': email.split('@')[0],
        'email': email,
        'password': password,
        'isGoogleUser': isGoogle,
        'googleId': googleId,
        ...?additionalData,
      };
      final res = await _apiService.signup(data);
      _user = res['user'];
      _token = res['token'];
      _isAuthenticated = true;
      _saveSession(_user!, _token!);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> logout() async {
    await _googleSignIn.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear(); // Clear all data

    _isAuthenticated = false;
    _user = null;
    _token = null;
    notifyListeners();
  }
}
