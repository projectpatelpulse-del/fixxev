import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fixxev/core/providers/auth_provider.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/services/api_service.dart';
import 'package:fixxev/widgets/buttons/primary_button.dart';
import 'package:fixxev/widgets/custom_app_bar.dart';
import 'package:fixxev/widgets/footer_widget.dart';
import 'package:go_router/go_router.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _apiService = ApiService();
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController; // Read-only
  late TextEditingController _passwordController;

  bool _isEditing = false;
  bool _isLoading = false;
  String? _uploadedImageUrl;

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    _nameController = TextEditingController(text: user?['name'] ?? '');
    _phoneController = TextEditingController(text: user?['phone'] ?? '');
    _emailController = TextEditingController(text: user?['email'] ?? '');
    _passwordController = TextEditingController();
    _uploadedImageUrl = user?['profileImage'];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthProvider>(context);
    // Sync controllers with user data if not editing
    if (!auth.isAutoLoggingIn && auth.user != null && !_isEditing) {
      final user = auth.user!;
      if (_nameController.text != (user['name'] ?? '')) {
        _nameController.text = user['name'] ?? '';
      }
      if (_phoneController.text != (user['phone'] ?? '')) {
        _phoneController.text = user['phone'] ?? '';
      }
      if (_emailController.text != (user['email'] ?? '')) {
        _emailController.text = user['email'] ?? '';
      }
      if (_uploadedImageUrl != user['profileImage']) {
        _uploadedImageUrl = user['profileImage'];
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (!_isEditing) return; // Only allow picking in edit mode

    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() => _isLoading = true);

      // Upload immediately to get URL
      final url = await _apiService.uploadImage(image);

      if (mounted) {
        setState(() {
          _uploadedImageUrl = url;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    try {
      final profileData = {
        'email': _emailController.text,
        'name': _nameController.text,
        'phone': _phoneController.text,
        'profileImage': _uploadedImageUrl,
      };

      // Only include password if user entered a new one
      if (_passwordController.text.isNotEmpty) {
        profileData['password'] = _passwordController.text;
      }

      await auth.updateUserProfile(profileData);

      setState(() {
        _isEditing = false;
        _passwordController.clear();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile Updated Successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Update Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;

    if (auth.isAutoLoggingIn) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Redirect if not logged in
    if (!auth.isAuthenticated || user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => context.go('/'));
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: const CustomAppBar(backgroundColor: Colors.white),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 40),
            Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 800),
                padding: const EdgeInsets.all(32),
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      // Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'My Profile',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryNavy,
                            ),
                          ),
                          if (!_isEditing)
                            IconButton(
                              icon: const Icon(
                                Icons.edit,
                                color: AppColors.primaryNavy,
                              ),
                              onPressed: () =>
                                  setState(() => _isEditing = true),
                              tooltip: 'Edit Profile',
                            ),
                        ],
                      ),
                      const SizedBox(height: 32),

                      // Profile Image
                      Stack(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _isEditing
                                    ? AppColors.accentTeal
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 60,
                              backgroundColor: AppColors.primary,
                              backgroundImage:
                                  (_uploadedImageUrl != null &&
                                      _uploadedImageUrl!.isNotEmpty)
                                  ? NetworkImage(_uploadedImageUrl!)
                                  : null,
                              child:
                                  (_uploadedImageUrl == null ||
                                      _uploadedImageUrl!.isEmpty)
                                  ? Text(
                                      (_nameController.text.isNotEmpty
                                          ? _nameController.text[0]
                                                .toUpperCase()
                                          : 'U'),
                                      style: const TextStyle(
                                        fontSize: 40,
                                        color: Colors.white,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                          if (_isEditing)
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: InkWell(
                                onTap: _pickImage,
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(
                                    color: AppColors.primaryNavy,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (_isEditing)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'Tap to change photo',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ),
                      const SizedBox(height: 32),

                      // User Info Fields
                      _buildField(
                        label: 'Full Name',
                        controller: _nameController,
                        icon: Icons.person,
                        isEditable: _isEditing,
                        validator: (v) => v!.isEmpty ? 'Name required' : null,
                      ),
                      const SizedBox(height: 24),

                      _buildField(
                        label: 'Email Address',
                        controller: _emailController,
                        icon: Icons.email,
                        isEditable: _isEditing, // Consistent UI but disabled
                        readOnlyNote: _isEditing,
                      ),
                      const SizedBox(height: 24),

                      _buildField(
                        label: 'Phone Number',
                        controller: _phoneController,
                        icon: Icons.phone,
                        isEditable: _isEditing,
                        isPhone: true,
                        validator: (v) => (v != null && v.length != 10)
                            ? 'Must be 10 digits'
                            : null,
                      ),

                      // Change Password Field (only in edit mode)
                      if (_isEditing) ...[
                        const SizedBox(height: 24),
                        _buildPasswordField(),
                      ],

                      const SizedBox(height: 48),

                      // Action Buttons
                      if (_isEditing)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedButton(
                              onPressed: () {
                                // Cancel Edit: Reset fields
                                setState(() {
                                  _isEditing = false;
                                  _nameController.text = user['name'] ?? '';
                                  _phoneController.text = user['phone'] ?? '';
                                  _passwordController.clear();
                                  _uploadedImageUrl = user['profileImage'];
                                });
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 32,
                                  vertical: 16,
                                ),
                                side: const BorderSide(color: Colors.grey),
                              ),
                              child: const Text(
                                'CANCEL',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
                            const SizedBox(width: 16),
                            PrimaryButton(
                              text: 'SAVE CHANGES',
                              onPressed: _isLoading ? null : _saveProfile,
                              isLoading: _isLoading,
                              width: 200,
                            ),
                          ],
                        )
                      else
                        PrimaryButton(
                          text: 'LOGOUT',
                          width: 200,
                          backgroundColor: Colors.redAccent,
                          onPressed: () {
                            auth.logout();
                            context.go('/');
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 80),
            const FooterWidget(),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required bool isEditable,
    bool isPhone = false,
    bool readOnlyNote = false,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isEditable)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
          ),
        isEditable
            ? TextFormField(
                controller: controller,
                decoration: InputDecoration(
                  prefixIcon: Icon(icon, color: AppColors.primaryNavy),
                  prefixText: isPhone ? '+91 ' : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: readOnlyNote ? Colors.grey[100] : Colors.white,
                  hintText: isPhone ? 'Enter phone number' : null,
                  enabled: !readOnlyNote,
                ),
                keyboardType: isPhone
                    ? TextInputType.phone
                    : TextInputType.text,
                inputFormatters: isPhone
                    ? [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ]
                    : null,
                validator: validator,
              )
            : Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryNavy.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, color: AppColors.primaryNavy, size: 20),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          controller.text.isEmpty
                              ? 'Not Provided'
                              : controller.text,
                          style: const TextStyle(
                            color: AppColors.primaryNavy,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ],
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Change Password',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
        ),
        TextFormField(
          controller: _passwordController,
          obscureText: true,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.lock, color: AppColors.primaryNavy),
            hintText: 'Enter new password',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: Colors.white,
          ),
          validator: (v) {
            if (v != null && v.isNotEmpty && v.length < 6) {
              return 'Password must be at least 6 characters';
            }
            return null;
          },
        ),
      ],
    );
  }
}
