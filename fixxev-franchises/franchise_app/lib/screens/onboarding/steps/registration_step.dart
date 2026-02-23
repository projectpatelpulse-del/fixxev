part of '../onboarding_screen.dart';

class RegistrationStep extends StatefulWidget {
  final VoidCallback onNext;

  const RegistrationStep({super.key, required this.onNext});

  @override
  State<RegistrationStep> createState() => _RegistrationStepState();
}

class _RegistrationStepState extends State<RegistrationStep> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _businessNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _pincodeController = TextEditingController();
  final _gstController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _selectedCategory;
  String? _yearsInBusiness;
  bool _isLoading = false;
  bool _isGoogleSignedIn = false;

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    try {
      final googleService = GoogleAuthService();
      final account = await googleService.signIn();

      if (account != null) {
        final apiData = {
          'email': account.email,
          'googleId': account.id,
          'name': account.displayName,
          'profileImage': account.photoUrl,
        };

        final result = await _apiService.googleLogin(apiData);

        if (mounted) {
          setState(() {
            _isGoogleSignedIn = true;
            _emailController.text = account.email;
            _ownerNameController.text = account.displayName ?? '';
            _isLoading = false;
          });

          if (result['franchise']['status'] == 'Approved' ||
              result['franchise']['status'] == 'Active') {
            context.go('/dashboard');
          }
        }
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  final ApiService _apiService = ApiService();

  @override
  void dispose() {
    _businessNameController.dispose();
    _ownerNameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    _gstController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedCategory == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please select a category")),
        );
        return;
      }
      if (_yearsInBusiness == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please select years in business")),
        );
        return;
      }

      setState(() => _isLoading = true);

      try {
        final data = {
          'name': _businessNameController.text.trim(),
          'ownerName': _ownerNameController.text.trim(),
          'mobile': _mobileController.text.trim(),
          'email': _emailController.text.trim(),
          'address': _addressController.text.trim(),
          'city': _cityController.text.trim(),
          'pincode': _pincodeController.text.trim(),
          'gstNumber': _gstController.text.trim(),
          'yearsInBusiness': _yearsInBusiness,
          'category': _selectedCategory,
          'password': _passwordController.text.isNotEmpty
              ? _passwordController.text
              : 'Password@123',
        };

        if (_isGoogleSignedIn) {
          final prefs = await SharedPreferences.getInstance();
          final id = prefs.getString('franchise_id');
          if (id != null) {
            await _apiService.updateFranchise(id, data);
          } else {
            throw Exception("Session expired. Please sign in again.");
          }
        } else {
          await _apiService.registerFranchise(data);
        }

        // On success, proceed to next step
        widget.onNext();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception:', '').trim()),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Partner Registration', style: AppTextStyles.heading1),
            const SizedBox(height: 24),
            _buildTextField(
              controller: _businessNameController,
              label: 'Business Name',
              hint: 'e.g. Noida EV Hub',
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _ownerNameController,
              label: 'Owner Name',
              hint: 'Full Legal Name',
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  flex: 2,
                  child: _buildTextField(
                    controller: _mobileController,
                    label: 'Mobile',
                    hint: '+91 9876543210',
                    keyboardType: TextInputType.phone,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 3,
                  child: !_isGoogleSignedIn
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Email'),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 54,
                              child: OutlinedButton.icon(
                                onPressed: _isLoading
                                    ? null
                                    : _handleGoogleSignIn,
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppColors.primaryBlack,
                                  side: const BorderSide(
                                    color: AppColors.inputBorder,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                ),
                                icon: Image.network(
                                  'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/1024px-Google_%22G%22_logo.svg.png',
                                  height: 18,
                                ),
                                label: const Text(
                                  'Google Sign-Up',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : _buildTextField(
                          controller: _emailController,
                          label: 'Email',
                          hint: 'name@work.com',
                          keyboardType: TextInputType.emailAddress,
                          readOnly: true,
                        ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _addressController,
              label: 'Workshop Address',
              hint: 'Building, Street',
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    controller: _cityController,
                    label: 'City',
                    hint: 'City',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField(
                    controller: _pincodeController,
                    label: 'Pincode',
                    hint: '1100XX',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _gstController,
              label: 'GST / License No.',
              hint: 'GSTIN12345',
            ),
            const SizedBox(height: 16),

            // Added Password Field minimally for registration to work
            _buildTextField(
              controller: _passwordController,
              label: 'Create Password',
              hint: 'Min 6 characters',
              isObscure: true,
            ),
            const SizedBox(height: 16),

            // Dropdowns
            _buildLabel('Years in Business'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.inputFill,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.inputBorder),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _yearsInBusiness,
                  isExpanded: true,
                  hint: Text('Select Years', style: AppTextStyles.bodyMedium),
                  items: ['0-1 Year', '1-5 Years', '5+ Years']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => _yearsInBusiness = v),
                ),
              ),
            ),
            const SizedBox(height: 16),

            _buildLabel('Category'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildSelectableCard(
                    'EV Only',
                    _selectedCategory == 'EV Only',
                    () => setState(() => _selectedCategory = 'EV Only'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildSelectableCard(
                    'Mixed (ICE+EV)',
                    _selectedCategory == 'Mixed',
                    () => setState(() => _selectedCategory = 'Mixed'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlack,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text('Next Step', style: AppTextStyles.buttonLarge),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType? keyboardType,
    bool isObscure = false,
    bool readOnly = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: isObscure,
          readOnly: readOnly,
          validator: (val) {
            final trimmedVal = val?.trim();
            if (trimmedVal == null || trimmedVal.isEmpty) return 'Required';

            if (label == 'Mobile') {
              final phoneRegex = RegExp(r'^[0-9]{10}$');
              if (!phoneRegex.hasMatch(trimmedVal))
                return 'Enter valid 10-digit number';
            }
            if (label == 'Email') {
              final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
              if (!emailRegex.hasMatch(trimmedVal))
                return 'Enter valid email address';
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.bodyMedium.copyWith(
              color: Colors.grey[400],
            ),
            suffixIcon: readOnly
                ? const Icon(
                    Icons.check_circle,
                    color: AppColors.primaryGreen,
                    size: 20,
                  )
                : null,
            filled: true,
            fillColor: readOnly ? Colors.grey[100] : AppColors.inputFill,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.inputBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.inputBorder),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: AppTextStyles.bodyMedium.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.secondaryGrey,
      ),
    );
  }

  Widget _buildSelectableCard(
    String text,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryGreen.withOpacity(0.1)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primaryGreen : AppColors.inputBorder,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isSelected
                ? AppColors.primaryGreen
                : AppColors.secondaryGrey,
          ),
        ),
      ),
    );
  }
}
