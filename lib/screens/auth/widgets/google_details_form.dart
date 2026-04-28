import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/services/api_service.dart';
import 'package:fixxev/widgets/buttons/primary_button.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class GoogleDetailsForm extends StatefulWidget {
  final Map<String, dynamic> googleData;
  final Function(Map<String, dynamic>) onSubmit;

  const GoogleDetailsForm({
    super.key,
    required this.googleData,
    required this.onSubmit,
  });

  @override
  State<GoogleDetailsForm> createState() => _GoogleDetailsFormState();
}

class _GoogleDetailsFormState extends State<GoogleDetailsForm> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService();

  late TextEditingController _nameController;
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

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

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _uploadedImageUrl;
  bool _isUploadingImage = false;
  bool _isLookingUpPincode = false;
  bool _sameAsBilling = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.googleData['name']);
    _uploadedImageUrl = widget.googleData['profileImage'];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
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
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() => _isUploadingImage = true);

      // Upload immediately to get URL
      final url = await _apiService.uploadImage(image);

      if (mounted) {
        setState(() {
          _uploadedImageUrl = url; // Use new URL if success, else keep old
          _isUploadingImage = false;
        });
      }
    }
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Min 8 characters required';
    if (!value.contains(RegExp(r'[A-Z]'))) return 'Need 1 Uppercase Letter';
    if (!value.contains(RegExp(r'[a-z]'))) return 'Need 1 Lowercase Letter';
    if (!value.contains(RegExp(r'[0-9]'))) return 'Need 1 Number';
    if (!value.contains(RegExp(r'[!@#\$&*~]')))
      return 'Need 1 Special Char (!@#\$&*)';
    return null;
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      widget.onSubmit({
        ...widget.googleData,
        'name': _nameController.text,
        'phone': '+91 ${_phoneController.text}',
        'password': _passwordController.text,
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
      });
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Complete Profile',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryNavy,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Profile Image Picker
                Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.accentTeal,
                            width: 2,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.grey[200],
                          backgroundImage:
                              (_uploadedImageUrl != null &&
                                  _uploadedImageUrl!.isNotEmpty)
                              ? NetworkImage(_uploadedImageUrl!)
                              : null,
                          child: _isUploadingImage
                              ? const CircularProgressIndicator()
                              : ((_uploadedImageUrl == null ||
                                        _uploadedImageUrl!.isEmpty)
                                    ? const Icon(
                                        Icons.person,
                                        size: 50,
                                        color: Colors.grey,
                                      )
                                    : null),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              debugPrint('Camera icon tapped');
                              _pickImage();
                            },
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
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Center(
                  child: Text(
                    'Tap camera icon to upload photo',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 24),

                // Name Field
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: const Icon(Icons.person_outline),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (val) => val!.isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: 16),

                // Phone Field
                TextFormField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                    labelText: 'Phone Number',
                    prefixText: '+91 ',
                    prefixIcon: const Icon(Icons.phone_android),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  validator: (val) => (val == null || val.length != 10)
                      ? 'Must be 10 digits'
                      : null,
                ),
                const SizedBox(height: 16),

                // Password Field (Strict)
                TextFormField(
                  controller: _passwordController,
                  decoration: InputDecoration(
                    labelText: 'Strong Password',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  obscureText: _obscurePassword,
                  validator: _validatePassword,
                ),
                const SizedBox(height: 16),

                // Confirm Password
                TextFormField(
                  controller: _confirmPasswordController,
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () => setState(
                        () =>
                            _obscureConfirmPassword = !_obscureConfirmPassword,
                      ),
                    ),
                  ),
                  obscureText: _obscureConfirmPassword,
                  validator: (val) => val != _passwordController.text
                      ? 'Passwords do not match'
                      : null,
                ),
                const SizedBox(height: 24),

                const Divider(),
                const SizedBox(height: 16),
                const Text(
                  'BUSINESS DETAILS',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 16),

                // Designation & GSTIN
                TextFormField(
                  controller: _designationController,
                  decoration: InputDecoration(
                    labelText: 'Designation (e.g. Owner)',
                    prefixIcon: const Icon(Icons.work_outline),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _gstinController,
                  decoration: InputDecoration(
                    labelText: 'GSTIN (Optional)',
                    prefixIcon: const Icon(Icons.assignment_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                const Divider(),
                const SizedBox(height: 16),
                const Text(
                  'BILLING ADDRESS',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _billingAddressController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Billing Street Address',
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (val) {
                    if (_sameAsBilling) _shippingAddressController.text = val;
                  },
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _zipController,
                        decoration: InputDecoration(
                          labelText: 'Pin Code',
                          prefixIcon: const Icon(Icons.pin_drop_outlined),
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
                          counterText: '',
                        ),
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (val) {
                          if (val.length == 6) _lookupPincode(val);
                          if (_sameAsBilling) _shippingZipController.text = val;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _cityController,
                        decoration: InputDecoration(
                          labelText: 'City',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onChanged: (val) {
                          if (_sameAsBilling)
                            _shippingCityController.text = val;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _stateController,
                  decoration: InputDecoration(
                    labelText: 'State',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (val) {
                    if (_sameAsBilling) _shippingStateController.text = val;
                  },
                ),
                const SizedBox(height: 24),

                // Shipping Address Toggle
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Shipping Address',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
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
                              _shippingZipController.text = _zipController.text;
                            }
                          }),
                        ),
                        const Text(
                          'Same as Billing',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),

                if (!_sameAsBilling) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _shippingAddressController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Shipping Street Address',
                      prefixIcon: const Icon(Icons.local_shipping_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _shippingZipController,
                          decoration: InputDecoration(
                            labelText: 'Zip',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            counterText: '',
                          ),
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _shippingCityController,
                          decoration: InputDecoration(
                            labelText: 'City',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _shippingStateController,
                    decoration: InputDecoration(
                      labelText: 'State',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 32),

                PrimaryButton(
                  text: 'SAVE & CONTINUE',
                  width: double.infinity,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
