import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/services/api_service.dart';
import 'package:fixxev/widgets/buttons/primary_button.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class CompleteProfileModal extends StatefulWidget {
  final Map<String, dynamic> userData;
  final Function(Map<String, dynamic>) onSubmit;
  final bool showEmailField;
  final bool showPasswordFields;

  const CompleteProfileModal({
    super.key,
    this.userData = const {},
    required this.onSubmit,
    this.showEmailField = false,
    this.showPasswordFields = true,
  });

  @override
  State<CompleteProfileModal> createState() => _CompleteProfileModalState();
}

class _CompleteProfileModalState extends State<CompleteProfileModal> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService();

  late TextEditingController _nameController;
  late TextEditingController _emailController;
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _businessNameController = TextEditingController();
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
    _nameController = TextEditingController(text: widget.userData['name'] ?? '');
    _emailController = TextEditingController(text: widget.userData['email'] ?? '');
    _uploadedImageUrl = widget.userData['profileImage'];
    
    // Prefill from userData if available
    _phoneController.text = (widget.userData['phone'] ?? '').toString().replaceAll('+91 ', '');
    _businessNameController.text = widget.userData['businessName'] ?? '';
    _gstinController.text = widget.userData['gstin'] ?? '';
    _designationController.text = widget.userData['designation'] ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _businessNameController.dispose();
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
      final url = await _apiService.uploadImage(image);
      if (mounted) {
        setState(() {
          _uploadedImageUrl = url;
          _isUploadingImage = false;
        });
      }
    }
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Min 8 characters';
    if (!value.contains(RegExp(r'[A-Z]'))) return '1 Uppercase required';
    if (!value.contains(RegExp(r'[0-9]'))) return '1 Number required';
    return null;
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      widget.onSubmit({
        ...widget.userData,
        'email': _emailController.text,
        'name': _nameController.text,
        'phone': '+91 ${_phoneController.text}',
        'password': _passwordController.text,
        'profileImage': _uploadedImageUrl,
        'businessName': _businessNameController.text,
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
    return LayoutBuilder(builder: (context, constraints) {
      final isMobile = constraints.maxWidth < 650;
      final dialogWidth = isMobile ? constraints.maxWidth * 0.95 : 850.0;

      return Dialog(
        elevation: 10,
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: dialogWidth,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.white,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.showEmailField ? 'Create account' : 'Complete Your Profile',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryNavy,
                      letterSpacing: -0.5,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Scrollable Content area (Form)
              Flexible(
                child: SingleChildScrollView(
                  physics: isMobile ? const BouncingScrollPhysics() : const NeverScrollableScrollPhysics(),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Responsive 2-Column Section
                        if (isMobile) 
                          _buildMobileLayout()
                        else 
                          _buildDesktopLayout(),
                          
                        const SizedBox(height: 20),
                        const Divider(height: 1),
                        const SizedBox(height: 16),
                        
                        // Address Sections
                        _buildAddressSections(),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom Actions
              const SizedBox(height: 24),
              PrimaryButton(
                text: 'SAVE & CONTINUE',
                width: double.infinity,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildDesktopLayout() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column: Personal Info
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Personal Info'),
              const SizedBox(height: 12),
              _buildProfileImagePicker(),
              const SizedBox(height: 12),
              _buildTextField(_nameController, 'Full Name', Icons.person_outline),
              if (widget.showEmailField) ...[
                const SizedBox(height: 12),
                _buildTextField(_emailController, 'Email Address', Icons.email_outlined, keyboardType: TextInputType.emailAddress),
              ],
              const SizedBox(height: 12),
              _buildTextField(_phoneController, 'Phone Number', Icons.phone_android, 
                prefixText: '+91 ', 
                keyboardType: TextInputType.phone,
                formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)]),
              
              if (widget.showPasswordFields) ...[
                const SizedBox(height: 12),
                _buildPasswordField(_passwordController, 'Password'),
                const SizedBox(height: 12),
                _buildPasswordField(_confirmPasswordController, 'Confirm Password', isConfirm: true),
              ],
            ],
          ),
        ),
        const SizedBox(width: 32),
        // Right Column: Business Info
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Business Info'),
              const SizedBox(height: 12),
              _buildTextField(_designationController, 'Designation (e.g. Owner)', Icons.work_outline),
              const SizedBox(height: 12),
              _buildTextField(_gstinController, 'GSTIN', Icons.assignment_outlined),
              const SizedBox(height: 12),
              _buildTextField(_businessNameController, 'Business Name', Icons.business_outlined),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildSectionTitle('Personal Info'),
        const SizedBox(height: 12),
        _buildProfileImagePicker(),
        const SizedBox(height: 16),
        _buildTextField(_nameController, 'Full Name', Icons.person_outline),
        if (widget.showEmailField) ...[
          const SizedBox(height: 12),
          _buildTextField(_emailController, 'Email Address', Icons.email_outlined, keyboardType: TextInputType.emailAddress),
        ],
        const SizedBox(height: 12),
        _buildTextField(_phoneController, 'Phone Number', Icons.phone_android, 
          prefixText: '+91 ', 
          keyboardType: TextInputType.phone,
          formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)]),
        
        if (widget.showPasswordFields) ...[
          const SizedBox(height: 12),
          _buildPasswordField(_passwordController, 'Password'),
          const SizedBox(height: 12),
          _buildPasswordField(_confirmPasswordController, 'Confirm Password', isConfirm: true),
        ],
        const SizedBox(height: 24),
        _buildSectionTitle('Business Info'),
        const SizedBox(height: 12),
        _buildTextField(_designationController, 'Designation', Icons.work_outline),
        const SizedBox(height: 12),
        _buildTextField(_gstinController, 'GSTIN', Icons.assignment_outlined),
        const SizedBox(height: 12),
        _buildTextField(_businessNameController, 'Business Name', Icons.business_outlined),
      ],
    );
  }

  Widget _buildAddressSections() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.receipt_long_outlined, size: 20, color: AppColors.primaryNavy),
            const SizedBox(width: 8),
            _buildSectionTitle('Billing Address'),
          ],
        ),
        const SizedBox(height: 12),
        _buildTextField(_billingAddressController, 'Billing Street Address', Icons.location_on_outlined, 
          onChanged: (v) { if (_sameAsBilling) _shippingAddressController.text = v; }),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildTextField(_zipController, 'Pin Code', Icons.pin_drop_outlined, 
                keyboardType: TextInputType.number, 
                maxLength: 6,
                onChanged: (v) {
                  if (v.length == 6) _lookupPincode(v);
                  if (_sameAsBilling) _shippingZipController.text = v;
                },
                isLoading: _isLookingUpPincode
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(_cityController, 'City', null, 
                onChanged: (v) { if (_sameAsBilling) _shippingCityController.text = v; }),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildTextField(_stateController, 'State', null, 
          onChanged: (v) { if (_sameAsBilling) _shippingStateController.text = v; }),
        
        const SizedBox(height: 24),
        
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.local_shipping_outlined, size: 20, color: AppColors.primaryNavy),
                const SizedBox(width: 8),
                _buildSectionTitle('Shipping Address'),
              ],
            ),
            Row(
              children: [
                Checkbox(
                  value: _sameAsBilling,
                  activeColor: AppColors.primaryNavy,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  onChanged: (v) => setState(() {
                    _sameAsBilling = v ?? true;
                    if (_sameAsBilling) {
                      _shippingAddressController.text = _billingAddressController.text;
                      _shippingCityController.text = _cityController.text;
                      _shippingStateController.text = _stateController.text;
                      _shippingZipController.text = _zipController.text;
                    }
                  }),
                ),
                const Text('Same as Billing', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              ],
            ),
          ],
        ),
        
        if (!_sameAsBilling) ...[
          const SizedBox(height: 12),
          _buildTextField(_shippingAddressController, 'Shipping Street Address', Icons.location_on_outlined),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildTextField(_shippingZipController, 'Pin Code', Icons.pin_drop_outlined, keyboardType: TextInputType.number, maxLength: 6),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(_shippingCityController, 'City', null),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildTextField(_shippingStateController, 'State', null),
        ],
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: Colors.blueGrey,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildProfileImagePicker() {
    return Center(
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryNavy.withOpacity(0.2), width: 3),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: CircleAvatar(
              radius: 42,
              backgroundColor: Colors.grey[100],
              backgroundImage: (_uploadedImageUrl != null && _uploadedImageUrl!.isNotEmpty)
                  ? NetworkImage(_uploadedImageUrl!) : null,
              child: _isUploadingImage
                  ? const CircularProgressIndicator(strokeWidth: 2)
                  : ((_uploadedImageUrl == null || _uploadedImageUrl!.isEmpty)
                      ? Icon(Icons.person, size: 40, color: Colors.grey[400]) : null),
            ),
          ),
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: AppColors.primaryNavy,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData? icon, {
    String? prefixText,
    TextInputType? keyboardType,
    List<TextInputFormatter>? formatters,
    int? maxLength,
    Function(String)? onChanged,
    bool isLoading = false,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: 14, color: Colors.blueGrey[400]),
        prefixText: prefixText,
        prefixIcon: icon != null ? Icon(icon, size: 20, color: AppColors.primaryNavy.withOpacity(0.7)) : null,
        suffixIcon: isLoading ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))) : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primaryNavy, width: 2)),
        filled: true,
        fillColor: Colors.grey.shade50,
        counterText: '',
      ),
      keyboardType: keyboardType,
      inputFormatters: formatters,
      maxLength: maxLength,
      onChanged: onChanged,
      validator: (val) => val!.isEmpty && label.contains('Required') ? '$label is required' : null,
      style: const TextStyle(fontSize: 14),
    );
  }

  Widget _buildPasswordField(TextEditingController controller, String label, {bool isConfirm = false}) {
    bool obscure = isConfirm ? _obscureConfirmPassword : _obscurePassword;
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: 14, color: Colors.blueGrey[400]),
        prefixIcon: Icon(isConfirm ? Icons.lock_reset_outlined : Icons.lock_outline, size: 20, color: AppColors.primaryNavy.withOpacity(0.7)),
        suffixIcon: IconButton(
          icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
          onPressed: () => setState(() {
            if (isConfirm) _obscureConfirmPassword = !_obscureConfirmPassword;
            else _obscurePassword = !_obscurePassword;
          }),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primaryNavy, width: 2)),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
      validator: isConfirm 
        ? (val) => val != _passwordController.text ? 'Passwords do not match' : null
        : _validatePassword,
      style: const TextStyle(fontSize: 14),
    );
  }
}
