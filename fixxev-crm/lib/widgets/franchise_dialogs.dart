import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/colors.dart';

class FranchiseDialogs {
  static void showFranchiseDialog(
    BuildContext context, {
    Map<String, dynamic>? franchise,
    required Function(Map<String, dynamic>) onSave,
  }) {
    final bool isEdit = franchise != null;
    final businessNameController =
        TextEditingController(text: franchise?['name'] ?? '');
    final ownerNameController =
        TextEditingController(text: franchise?['ownerName'] ?? '');
    final emailController =
        TextEditingController(text: franchise?['email'] ?? '');
    final passwordController = TextEditingController();
    final mobileController = TextEditingController(
        text: (franchise?['mobile'] ?? '')
            .toString()
            .replaceFirst('+91 ', '')
            .replaceFirst('+91', ''));
    final cityController =
        TextEditingController(text: franchise?['city'] ?? '');
    final addressController =
        TextEditingController(text: franchise?['address'] ?? '');
    final pincodeController =
        TextEditingController(text: franchise?['pincode'] ?? '');
    final gstController =
        TextEditingController(text: franchise?['gstNumber'] ?? '');

    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        bool obscurePassword = true;
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: Row(
              children: [
                Icon(isEdit ? Icons.edit_note : Icons.add_business_outlined,
                    color: AppColors.primary),
                const SizedBox(width: 12),
                Text(isEdit ? 'Update Franchise' : 'Register New Franchise'),
              ],
            ),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isEdit
                            ? 'Modify the details below to update the franchise information.'
                            : 'Provide the following details to create a new franchise account.',
                        style: const TextStyle(
                            color: AppColors.textGray, fontSize: 13),
                      ),
                      const SizedBox(height: 24),
                      _buildTextField(
                        controller: businessNameController,
                        label: 'Business Name',
                        hint: 'e.g. Fixxev Mumbai East',
                        icon: Icons.business,
                        required: true,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: ownerNameController,
                              label: 'Owner Name',
                              hint: 'Full Name',
                              icon: Icons.person_outline,
                              required: true,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              controller: mobileController,
                              label: 'Mobile Number',
                              hint: '10-digit number',
                              icon: Icons.phone_android,
                              keyboardType: TextInputType.phone,
                              prefixText: '+91 ',
                              maxLength: 10,
                              isMobile: true,
                              required: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 16),
                      const Text(
                        'Admin Credentials (Required)',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppColors.textBlack),
                      ),
                      const SizedBox(height: 12),
                      _buildTextField(
                        controller: emailController,
                        label: 'Admin Email *',
                        hint: 'owner@example.com',
                        icon: Icons.alternate_email,
                        required: true,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 16),
                      if (!isEdit)
                        _buildTextField(
                          controller: passwordController,
                          label: 'Admin Password *',
                          hint: 'Minimum 6 characters',
                          icon: Icons.lock_outline,
                          required: true,
                          isPassword: true,
                          obscureText: obscurePassword,
                          suffixIcon: IconButton(
                            icon: Icon(
                                obscurePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                size: 20),
                            onPressed: () => setState(
                                () => obscurePassword = !obscurePassword),
                          ),
                        ),
                      if (!isEdit) const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: cityController,
                              label: 'City',
                              hint: 'Operation city',
                              icon: Icons.location_city,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              controller: pincodeController,
                              label: 'Pincode',
                              hint: '6-digit',
                              icon: Icons.pin_drop_outlined,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              isPincode: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: addressController,
                        label: 'Full Address',
                        hint: 'Store location details',
                        icon: Icons.map_outlined,
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: gstController,
                        label: 'GST Number (Optional)',
                        hint: '27AAAAA0000A1Z5',
                        icon: Icons.receipt_long_outlined,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel',
                    style: TextStyle(color: AppColors.textGray)),
              ),
              ElevatedButton(
                onPressed: () {
                  if (formKey.currentState!.validate()) {
                    final Map<String, dynamic> data = {
                      'name': businessNameController.text.trim(),
                      'ownerName': ownerNameController.text.trim(),
                      'email': emailController.text.trim(),
                      'mobile': mobileController.text.trim().startsWith('+91')
                          ? mobileController.text.trim()
                          : '+91 ${mobileController.text.trim()}',
                      'city': cityController.text.trim(),
                      'address': addressController.text.trim(),
                      'pincode': pincodeController.text.trim(),
                      'gstNumber': gstController.text.trim(),
                    };

                    if (!isEdit) {
                      data['adminEmail'] = emailController.text.trim();
                      data['adminPassword'] = passwordController.text;
                      data['status'] = 'Active';
                      data['role'] = 'franchise_admin';
                    }

                    onSave(data);
                    Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: Text(isEdit ? 'Update Details' : 'Create Franchise'),
              ),
            ],
          );
        });
      },
    );
  }

  static Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool required = false,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? prefixText,
    int? maxLength,
    bool isMobile = false,
    bool isPincode = false,
    bool? obscureText,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword ? (obscureText ?? true) : false,
      keyboardType: keyboardType,
      maxLines: maxLines,
      maxLength: maxLength,
      inputFormatters: (isMobile || isPincode)
          ? [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(maxLength ?? (isMobile ? 10 : 6))
            ]
          : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 12),
            Icon(icon, size: 20),
            if (prefixText != null) ...[
              const SizedBox(width: 8),
              Text(prefixText,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textBlack)),
              const SizedBox(width: 4),
            ],
          ],
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        counterText: "",
        suffixIcon: suffixIcon,
      ),
      validator: (value) {
        if (required && (value == null || value.isEmpty)) {
          return '$label is required';
        }
        if (required && isPassword && value!.length < 6) {
          return 'Password must be at least 6 characters';
        }
        if (isMobile &&
            value != null &&
            value.isNotEmpty &&
            value.length != 10) {
          return 'Enter valid 10-digit number';
        }
        if (isPincode &&
            value != null &&
            value.isNotEmpty &&
            value.length != 6) {
          return 'Enter valid 6-digit pincode';
        }
        return null;
      },
    );
  }
}
