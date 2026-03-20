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
import 'dart:convert';
import 'package:http/http.dart' as http;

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

  final _gstinController = TextEditingController();
  final _designationController = TextEditingController();
  final _billingAddressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _zipController = TextEditingController();
  final _shippingAddressController = TextEditingController();
  final _shippingCityController = TextEditingController();
  final _shippingStateController = TextEditingController();
  final _shippingZipController = TextEditingController();

  bool _isEditing = false;
  bool _isLoading = false;
  bool _isLookingUpPincode = false;
  bool _sameAsBilling = true;
  String? _uploadedImageUrl;

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    _nameController = TextEditingController(text: user?['name'] ?? '');

    // Strip +91 for internal controller state
    String rawPhone = user?['phone'] ?? '';
    if (rawPhone.startsWith('+91 ')) rawPhone = rawPhone.substring(4);
    _phoneController = TextEditingController(text: rawPhone);

    _emailController = TextEditingController(text: user?['email'] ?? '');
    _passwordController = TextEditingController();
    _uploadedImageUrl = user?['profileImage'];

    _gstinController.text = user?['gstin'] ?? '';
    _designationController.text = user?['designation'] ?? '';
    _billingAddressController.text = user?['billingAddress'] ?? '';
    _cityController.text = user?['city'] ?? '';
    _stateController.text = user?['state'] ?? '';
    _zipController.text = user?['zipCode'] ?? '';
    _shippingAddressController.text = user?['shippingAddress'] ?? '';
    _shippingCityController.text = user?['shippingCity'] ?? '';
    _shippingStateController.text = user?['shippingState'] ?? '';
    _shippingZipController.text = user?['shippingZip'] ?? '';
    _sameAsBilling = user?['sameAsBilling'] ?? true;
  }

  void _syncControllers(Map<String, dynamic> user) {
    if (_nameController.text != (user['name'] ?? '')) {
      _nameController.text = user['name'] ?? '';
    }
    String rawPhone = user['phone'] ?? '';
    if (rawPhone.startsWith('+91 ')) rawPhone = rawPhone.substring(4);
    if (_phoneController.text != rawPhone) {
      _phoneController.text = rawPhone;
    }
    if (_emailController.text != (user['email'] ?? '')) {
      _emailController.text = user['email'] ?? '';
    }
    if (_uploadedImageUrl != user['profileImage']) {
      _uploadedImageUrl = user['profileImage'];
    }
    _gstinController.text = user['gstin'] ?? '';
    _designationController.text = user['designation'] ?? '';
    _billingAddressController.text = user['billingAddress'] ?? '';
    _cityController.text = user['city'] ?? '';
    _stateController.text = user['state'] ?? '';
    _zipController.text = user['zipCode'] ?? '';
    _shippingAddressController.text = user['shippingAddress'] ?? '';
    _shippingCityController.text = user['shippingCity'] ?? '';
    _shippingStateController.text = user['shippingState'] ?? '';
    _shippingZipController.text = user['shippingZip'] ?? '';
    _sameAsBilling = user['sameAsBilling'] ?? true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthProvider>(context);
    // Sync controllers with user data if not editing
    if (!auth.isAutoLoggingIn && auth.user != null && !_isEditing) {
      _syncControllers(auth.user!);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _gstinController.dispose();
    _designationController.dispose();
    _billingAddressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _zipController.dispose();
    _shippingAddressController.dispose();
    _shippingCityController.dispose();
    _shippingStateController.dispose();
    _shippingZipController.dispose();
    super.dispose();
  }

  Future<void> _lookupPincode(String pincode) async {
    setState(() => _isLookingUpPincode = true);
    try {
      final response = await http
          .get(Uri.parse('https://api.postalpincode.in/pincode/$pincode'))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List && data.isNotEmpty) {
          final first = data[0];
          if (first['Status'] == 'Success' &&
              first['PostOffice'] != null &&
              (first['PostOffice'] as List).isNotEmpty) {
            final po = first['PostOffice'][0];
            if (mounted) {
              setState(() {
                if (_cityController.text.isEmpty) {
                  _cityController.text = po['District'] ?? po['Block'] ?? '';
                }
                _stateController.text = po['State'] ?? '';
                if (_sameAsBilling) {
                  _shippingCityController.text = _cityController.text;
                  _shippingStateController.text = _stateController.text;
                }
              });
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Pincode lookup failed: $e');
    } finally {
      if (mounted) setState(() => _isLookingUpPincode = false);
    }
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
        'phone': '+91 ${_phoneController.text}',
        'profileImage': _uploadedImageUrl,
        'designation': _designationController.text,
        'gstin': _gstinController.text,
        'billingAddress': _billingAddressController.text,
        'city': _cityController.text,
        'state': _stateController.text,
        'zipCode': _zipController.text,
        'shippingAddress': _sameAsBilling
            ? _billingAddressController.text
            : _shippingAddressController.text,
        'shippingCity': _sameAsBilling
            ? _cityController.text
            : _shippingCityController.text,
        'shippingState': _sameAsBilling
            ? _stateController.text
            : _shippingStateController.text,
        'shippingZip': _sameAsBilling
            ? _zipController.text
            : _shippingZipController.text,
        'sameAsBilling': _sameAsBilling,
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

                      const SizedBox(height: 32),
                      const Divider(),
                      const SizedBox(height: 16),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Business Details',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryNavy,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildField(
                              label: 'Designation',
                              controller: _designationController,
                              icon: Icons.work,
                              isEditable: _isEditing,
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            child: _buildField(
                              label: 'GSTIN',
                              controller: _gstinController,
                              icon: Icons.assignment,
                              isEditable: _isEditing,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),
                      const Divider(),
                      const SizedBox(height: 16),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Billing Address',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryNavy,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildField(
                        label: 'Street Address',
                        controller: _billingAddressController,
                        icon: Icons.location_on,
                        isEditable: _isEditing,
                        maxLines: 2,
                        onChanged: (v) {
                          if (_sameAsBilling)
                            _shippingAddressController.text = v;
                        },
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_isEditing)
                                  const Padding(
                                    padding: EdgeInsets.only(bottom: 8),
                                    child: Text(
                                      'Pin Code',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                TextFormField(
                                  controller: _zipController,
                                  enabled: _isEditing,
                                  decoration: InputDecoration(
                                    prefixIcon: const Icon(
                                      Icons.pin_drop,
                                      color: AppColors.primaryNavy,
                                    ),
                                    suffixIcon: _isLookingUpPincode
                                        ? const Padding(
                                            padding: EdgeInsets.all(12),
                                            child: SizedBox(
                                              width: 12,
                                              height: 12,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            ),
                                          )
                                        : null,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    filled: true,
                                    fillColor: _isEditing
                                        ? Colors.white
                                        : Colors.grey[50],
                                    counterText: '',
                                  ),
                                  keyboardType: TextInputType.number,
                                  maxLength: 6,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  onChanged: (val) {
                                    if (val.length == 6) _lookupPincode(val);
                                    if (_sameAsBilling)
                                      _shippingZipController.text = val;
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 3,
                            child: _buildField(
                              label: 'City',
                              controller: _cityController,
                              icon: Icons.location_city,
                              isEditable: _isEditing,
                              onChanged: (v) {
                                if (_sameAsBilling)
                                  _shippingCityController.text = v;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 3,
                            child: _buildField(
                              label: 'State',
                              controller: _stateController,
                              icon: Icons.map,
                              isEditable: _isEditing,
                              onChanged: (v) {
                                if (_sameAsBilling)
                                  _shippingStateController.text = v;
                              },
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),
                      const Divider(),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Shipping Address',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryNavy,
                            ),
                          ),
                          if (_isEditing)
                            Row(
                              children: [
                                Checkbox(
                                  value: _sameAsBilling,
                                  onChanged: (v) => setState(() {
                                    _sameAsBilling = v ?? true;
                                    if (_sameAsBilling) {
                                      _shippingAddressController.text =
                                          _billingAddressController.text;
                                      _shippingCityController.text =
                                          _cityController.text;
                                      _shippingStateController.text =
                                          _stateController.text;
                                      _shippingZipController.text =
                                          _zipController.text;
                                    }
                                  }),
                                ),
                                const Text('Same as Billing'),
                              ],
                            ),
                        ],
                      ),

                      if (!_sameAsBilling || !_isEditing) ...[
                        const SizedBox(height: 16),
                        _buildField(
                          label: 'Shipping Street Address',
                          controller: _shippingAddressController,
                          icon: Icons.local_shipping,
                          isEditable: _isEditing,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: _buildField(
                                label: 'Zip',
                                controller: _shippingZipController,
                                icon: Icons.pin_drop,
                                isEditable: _isEditing,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 3,
                              child: _buildField(
                                label: 'City',
                                controller: _shippingCityController,
                                icon: Icons.location_city,
                                isEditable: _isEditing,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 3,
                              child: _buildField(
                                label: 'State',
                                controller: _shippingStateController,
                                icon: Icons.map,
                                isEditable: _isEditing,
                              ),
                            ),
                          ],
                        ),
                      ],

                      // Change Password Field (only in edit mode)
                      if (_isEditing) ...[
                        const SizedBox(height: 24),
                        const Divider(),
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
    int maxLines = 1,
    Function(String)? onChanged,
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
                maxLines: maxLines,
                onChanged: onChanged,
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
