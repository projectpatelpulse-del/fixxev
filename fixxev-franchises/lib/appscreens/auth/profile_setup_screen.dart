import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fixxev/core/services/api_service.dart';
import 'package:fixxev/core/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'dart:developer' as developer;

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  XFile? _image;
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _picker = ImagePicker();
  bool _isLoading = false;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefillData());
  }

  void _prefillData() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.user;
    if (user != null) {
      if (user.displayName != null) {
        _nameController.text = user.displayName!;
      }
      if (user.phoneNumber != null) {
        _phoneController.text = user.phoneNumber!;
      }
    }
  }

  Future<void> _pickImage() async {
    final XFile? selectedImage = await _picker.pickImage(
      source: ImageSource.gallery,
    );
    if (selectedImage != null) {
      setState(() {
        _image = selectedImage;
      });
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final user = authProvider.user;

      if (user != null) {
        String? photoURL = user.photoURL;

        // 1. Upload Image to Cloudinary if a new one is picked
        if (_image != null) {
          try {
            photoURL = await _apiService.uploadImage(_image!);
            developer.log('Image uploaded to Cloudinary: $photoURL');
          } catch (e) {
            developer.log('Error uploading image: $e');
            // Continue with old photoURL if upload fails, or handle error
          }
        }

        // 2. Sync with MongoDB Backend
        await _apiService.syncUser({
          'uid': user.uid,
          'email': user.email,
          'displayName': _nameController.text.trim(),
          'photoURL': photoURL, // Send the new or existing URL
          'phoneNumber': _phoneController.text.trim(),
          'profileSetupCompleted': true,
        });

        // 3. Update Local Auth State
        final updatedUserData = UserData(
          uid: user.uid,
          email: user.email,
          displayName: _nameController.text.trim(),
          photoURL: photoURL,
          phoneNumber: _phoneController.text.trim(),
          profileSetupCompleted: true,
        );
        authProvider.setUser(updatedUserData);

        developer.log('Profile saved and synced with MongoDB');
      }

      if (mounted) {
        context.go('/app/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error saving profile: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textDark),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Profile Setup',
          style: AppTextStyles.heading3.copyWith(color: AppColors.textDark),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),

              // Profile Photo Upload (UI only for now unless Storage/Backend configured)
              GestureDetector(
                onTap: _pickImage,
                child: Stack(
                  children: [
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.accentTeal,
                          width: 2,
                        ),
                        image: _image != null
                            ? DecorationImage(
                                image: kIsWeb
                                    ? NetworkImage(_image!.path)
                                    : FileImage(File(_image!.path))
                                          as ImageProvider,
                                fit: BoxFit.cover,
                              )
                            : (user?.photoURL != null
                                  ? DecorationImage(
                                      image: NetworkImage(user!.photoURL!),
                                      fit: BoxFit.cover,
                                    )
                                  : null),
                      ),
                      child: _image == null && user?.photoURL == null
                          ? const Icon(
                              Icons.person_outline,
                              size: 60,
                              color: Colors.grey,
                            )
                          : null,
                    ),
                    Positioned(
                      bottom: 5,
                      right: 5,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: AppColors.accentTeal,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Upload Profile Photo',
                style: AppTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 50),

              // Inputs
              _buildTextField(
                'Full Name',
                _nameController,
                Icons.person_rounded,
              ),
              const SizedBox(height: 20),
              _buildTextField(
                'Phone Number',
                _phoneController,
                Icons.phone_android_rounded,
                keyboardType: TextInputType.phone,
              ),

              const SizedBox(height: 60),

              // Done Button
              GestureDetector(
                onTap: _isLoading ? null : _saveProfile,
                child: Container(
                  height: 60,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.accentTeal,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accentTeal.withValues(alpha: 0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Center(
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            'CONTINUE TO HOME',
                            style: AppTextStyles.buttonText.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    IconData icon, {
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            style: AppTextStyles.bodyMedium,
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: AppColors.accentTeal, size: 20),
              border: InputBorder.none,
              hintText: 'Enter your $label',
              hintStyle: AppTextStyles.bodySmall.copyWith(
                color: Colors.grey[400],
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 15,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
