import 'package:flutter/material.dart';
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
    final mobileController =
        TextEditingController(text: franchise?['mobile'] ?? '');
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
      builder: (context) => AlertDialog(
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
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: emailController,
                    label: 'Email Address',
                    hint: 'owner@example.com',
                    icon: Icons.alternate_email,
                    required: true,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),
                  if (!isEdit)
                    _buildTextField(
                      controller: passwordController,
                      label: 'Initial Password',
                      hint: 'Minimum 6 characters',
                      icon: Icons.lock_outline,
                      required: true,
                      isPassword: true,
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
                  'name': businessNameController.text,
                  'ownerName': ownerNameController.text,
                  'email': emailController.text,
                  'mobile': mobileController.text,
                  'city': cityController.text,
                  'address': addressController.text,
                  'pincode': pincodeController.text,
                  'gstNumber': gstController.text,
                };

                if (!isEdit) {
                  data['password'] = passwordController.text;
                  data['status'] = 'Active';
                }

                onSave(data);
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(isEdit ? 'Update Details' : 'Create Franchise'),
          ),
        ],
      ),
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
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      validator: (value) {
        if (required && (value == null || value.isEmpty)) {
          return '$label is required';
        }
        if (required && isPassword && value!.length < 6) {
          return 'Password must be at least 6 characters';
        }
        return null;
      },
    );
  }
}
