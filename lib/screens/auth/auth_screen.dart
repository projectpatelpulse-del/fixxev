import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:fixxev/widgets/buttons/primary_button.dart';
import 'package:fixxev/core/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:fixxev/screens/auth/widgets/google_details_form.dart';

class AuthScreen extends StatefulWidget {
  final bool isSignUp;
  const AuthScreen({super.key, this.isSignUp = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  late bool _isSignUp;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isGoogleUser = false;
  String? _googleId;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.isSignUp;
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    try {
      // Direct Login/Signup via Google (One-click)
      final user = await auth.loginWithGoogle();

      if (mounted && auth.isAuthenticated && user != null) {
        // Check if phone number is missing (New Google User)
        if (user['phone'] == null || user['phone'].toString().isEmpty) {
          if (!mounted) return;

          await showDialog(
            context: context,
            barrierDismissible: false, // Force completion
            builder: (context) => GoogleDetailsForm(
              googleData: user,
              onSubmit: (data) async {
                try {
                  // user already logged in, so just update profile
                  await auth.updateUserProfile({
                    'email': user['email'],
                    'name': data['name'], // Ensure name is passed
                    'phone': data['phone'],
                    'password': data['password'],
                    'profileImage': data['profileImage'],
                  });
                  if (mounted) {
                    Navigator.pop(context); // Close Form
                    context.pop(true); // Close Auth Screen
                  }
                } catch (e) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Update failed: $e')));
                }
              },
            ),
          );
        } else {
          context.pop(true);
        }
      }
    } catch (e) {
      if (mounted) {
        // If it fails on web because of missing Client ID or other issues in debug mode,
        // offer a mock login to allow testing the flow.
        if (kDebugMode) {
          final proceed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Google Sign-In Error'),
              content: Text(
                'Error: $e\n\nWould you like to simulate a successful login for testing? (Dev Only)',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('CANCEL'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('PROCEED (MOCK)'),
                ),
              ],
            ),
          );

          if (proceed == true && mounted) {
            // Mock Login
            await auth.loginWithEmail('testuser@example.com', 'password123');
            if (mounted && auth.isAuthenticated) {
              context.pop(true);
            }
          }
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Google Sign-In Error: $e')));
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    try {
      if (_isSignUp) {
        await auth.signUp(
          _emailController.text,
          _passwordController.text,
          isGoogle: _isGoogleUser,
          googleId: _googleId,
        );
      } else {
        await auth.loginWithEmail(
          _emailController.text,
          _passwordController.text,
        );
      }
      if (mounted) context.pop(true);
    } catch (e) {
      if (mounted) {
        final message = _isSignUp
            ? 'Sign up failed. This email may already be registered.'
            : 'Invalid email or password. Please try again.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 450),
        padding: const EdgeInsets.all(32),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _isSignUp ? 'Create Account' : 'Sign In',
                      style: AppTextStyles.heading2,
                    ),
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _isSignUp
                      ? 'Join Fixxev for a seamless EV experience'
                      : 'Welcome back! Please sign in to continue',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 32),

                // Google Sign In Button
                if (!_isGoogleUser) ...[
                  OutlinedButton(
                    onPressed: _isLoading ? null : _handleGoogleSignIn,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: BorderSide(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.network(
                          'https://www.gstatic.com/images/branding/product/1x/googleg_48dp.png',
                          height: 20,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                                Icons.g_mobiledata,
                                color: AppColors.electricBlue,
                                size: 24,
                              ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Continue with Google',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(child: Divider(color: Colors.grey.shade300)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'OR',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: Colors.grey.shade300)),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],

                // Email Field
                Text(
                  'Email Address',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _emailController,
                  readOnly: _isGoogleUser,
                  decoration: InputDecoration(
                    hintText: 'name@example.com',
                    filled: true,
                    fillColor: _isGoogleUser
                        ? Colors.grey.shade100
                        : Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                  validator: (v) => v!.isEmpty ? 'Email is required' : null,
                ),
                const SizedBox(height: 20),

                // Password Field
                Text(
                  _isSignUp ? 'Create Password' : 'Password',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    hintText: '••••••••',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                  validator: (v) =>
                      v!.length < 6 ? 'Minimum 6 characters' : null,
                ),
                const SizedBox(height: 32),

                PrimaryButton(
                  text: _isLoading
                      ? 'PLEASE WAIT...'
                      : (_isSignUp ? 'CREATE ACCOUNT' : 'SIGN IN'),
                  onPressed: _isLoading ? null : _handleSubmit,
                  width: double.infinity,
                ),
                const SizedBox(height: 24),

                Center(
                  child: TextButton(
                    onPressed: () => setState(() {
                      _isSignUp = !_isSignUp;
                      _isGoogleUser = false;
                      _formKey.currentState?.reset();
                      _emailController.clear();
                      _passwordController.clear();
                    }),
                    child: Text(
                      _isSignUp
                          ? 'Already have an account? Sign In'
                          : 'Don\'t have an account? Sign Up',
                      style: TextStyle(
                        color: AppColors.electricBlue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
