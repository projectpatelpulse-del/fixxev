import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:fixxev/core/services/api_service.dart';
import 'package:fixxev/core/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'dart:developer' as developer;

class GoogleAuthScreen extends StatefulWidget {
  final bool isSignUp;
  const GoogleAuthScreen({super.key, this.isSignUp = true});

  @override
  State<GoogleAuthScreen> createState() => _GoogleAuthScreenState();
}

class _GoogleAuthScreenState extends State<GoogleAuthScreen> {
  late bool _isSignUp;
  late VideoPlayerController _videoController;
  bool _isLoading = false;
  final ApiService _apiService = ApiService();

  // --- NEW GOOGLE CLOUD CONFIGURATION ---
  // For Android, we don't need to specify clientId here.
  // The plugin matches the app using SHA-1 and Package Name from Cloud Console.
  // Note: if you need a server token, use 'serverClientId' with a WEB Client ID.
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.isSignUp;
    _initializeVideo();
  }

  void _initializeVideo() {
    _videoController = VideoPlayerController.asset('assets/videos/signup.mp4')
      ..initialize().then((_) {
        _videoController.setLooping(true);
        _videoController.setVolume(0);
        _videoController.play();
        setState(() {});
      });
  }

  @override
  void dispose() {
    _videoController.dispose();
    super.dispose();
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        // The user canceled the sign-in
        setState(() => _isLoading = false);
        return;
      }

      // 1. Sync with MongoDB Backend directly using Google User data
      final response = await _syncWithBackend(googleUser);

      // 2. Update AuthProvider state
      if (mounted) {
        final userData = UserData(
          uid: googleUser.id,
          email: googleUser.email,
          displayName:
              response['user']['displayName'] ?? googleUser.displayName,
          photoURL: response['user']['photoURL'] ?? googleUser.photoUrl,
          phoneNumber: response['user']['phoneNumber'] ?? '',
          profileSetupCompleted:
              response['user']['profileSetupCompleted'] ?? false,
        );

        Provider.of<AuthProvider>(context, listen: false).setUser(userData);

        if (_isSignUp) {
          context.go('/auth/profile-setup');
        } else {
          context.go('/app/home');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Authentication failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<Map<String, dynamic>> _syncWithBackend(
    GoogleSignInAccount user,
  ) async {
    try {
      final response = await _apiService.syncUser({
        'uid': user.id,
        'email': user.email,
        'displayName': user.displayName,
        'photoURL': user.photoUrl,
      });
      developer.log('User synced with MongoDB backend successfully');
      return response;
    } catch (e) {
      developer.log('Error syncing user with backend: $e');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Column(
            children: [
              // Video Header
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.5,
                width: double.infinity,
                child: _videoController.value.isInitialized
                    ? VideoPlayer(_videoController)
                    : Container(color: Colors.white),
              ),
              Expanded(child: Container(color: Colors.white)),
            ],
          ),

          // Content Overlay
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: MediaQuery.of(context).size.height * 0.55,
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 20,
                    offset: Offset(0, -5),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _isSignUp ? 'Create Account' : 'Welcome Back',
                    style: AppTextStyles.heading1.copyWith(
                      fontWeight: FontWeight.w900,
                      color: AppColors.textDark,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isSignUp
                        ? 'Join the future of EV charging and services'
                        : 'Great to see you again! Please sign in.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textGrey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),

                  // Google Button
                  GestureDetector(
                    onTap: _isLoading ? null : _signInWithGoogle,
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: Colors.grey[300]!),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: _isLoading
                          ? const Center(child: CircularProgressIndicator())
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const FaIcon(
                                  FontAwesomeIcons.google,
                                  color: Colors.blue,
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  _isSignUp
                                      ? 'Sign up with Google'
                                      : 'Sign in with Google',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Toggle
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _isSignUp
                            ? "Already have an account? "
                            : "Don't have an account? ",
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                      GestureDetector(
                        onTap: () {
                          if (!_isLoading) {
                            setState(() => _isSignUp = !_isSignUp);
                          }
                        },
                        child: Text(
                          _isSignUp ? "Sign In" : "Sign Up",
                          style: const TextStyle(
                            color: AppColors.primaryBlue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
