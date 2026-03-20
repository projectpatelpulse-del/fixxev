import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import '../services/profile_manager.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ApiService _apiService = ApiService();
  final ProfileManager _profileManager = ProfileManager();
  final ImagePicker _picker = ImagePicker();

  late TextEditingController _nameController;
  late TextEditingController _roleController;
  late TextEditingController _designationController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _gstController;
  late TextEditingController _bankNameController;
  late TextEditingController _accountNumberController;
  late TextEditingController _ifscController;
  late TextEditingController _accountHolderController;

  // Password Controllers
  late TextEditingController _oldPasswordController;
  late TextEditingController _newPasswordController;
  late TextEditingController _confirmPasswordController;

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isChangingPassword = false;

  bool _isEditingName = false;
  bool _isEditingRole = false;
  bool _isEditingPhone = false;
  bool _isEditingAddress = false;
  bool _isEditingGST = false;
  bool _isEditingBankName = false;
  bool _isEditingAccountNumber = false;
  bool _isEditingIFSC = false;
  bool _isEditingAccountHolder = false;

  bool _obscureOldPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  String _activeSection = 'details'; // 'details' or 'security'

  Uint8List? _previewImageBytes;
  Uint8List? _signaturePreviewBytes;
  bool _isUploadingSignature = false;

  List<dynamic> _invoiceTemplates = [];
  bool _isLoadingTemplates = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _roleController = TextEditingController();
    _designationController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
    _gstController = TextEditingController();
    _bankNameController = TextEditingController();
    _accountNumberController = TextEditingController();
    _ifscController = TextEditingController();
    _accountHolderController = TextEditingController();

    _oldPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();

    _fetchProfile();
    _fetchTemplates();
  }

  Future<void> _fetchTemplates() async {
    setState(() => _isLoadingTemplates = true);
    try {
      final templates = await _apiService.getInvoiceTemplates();
      setState(() {
        _invoiceTemplates = templates;
        _isLoadingTemplates = false;
      });
    } catch (e) {
      debugPrint('Error fetching templates: $e');
      setState(() => _isLoadingTemplates = false);
    }
  }

  Future<void> _pickAndUploadTemplate() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;

    final nameController = TextEditingController(text: file.name);
    bool isDefault = false;

    final uploadData = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Template'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration:
                    const InputDecoration(hintText: 'Enter template name'),
                autofocus: true,
              ),
              const SizedBox(height: 16),
              CheckboxListTile(
                title: const Text('Set as default template'),
                value: isDefault,
                onChanged: (val) {
                  setDialogState(() => isDefault = val ?? false);
                },
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, {
                'name': nameController.text,
                'isDefault': isDefault,
              }),
              style:
                  ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              child: const Text('Upload'),
            ),
          ],
        ),
      ),
    );

    if (uploadData == null) return;

    setState(() => _isSaving = true);
    try {
      Uint8List? bytes = file.bytes;
      if (bytes == null) {
        throw Exception('Could not read file bytes');
      }

      await _apiService.uploadInvoiceTemplate(
        bytes: bytes,
        fileName: file.name,
        name: uploadData['name'],
        isDefault: uploadData['isDefault'],
      );

      await _fetchTemplates();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Template uploaded successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteTemplate(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Template'),
        content: const Text('Are you sure you want to delete this template?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isSaving = true);
    try {
      await _apiService.deleteInvoiceTemplate(id);
      await _fetchTemplates();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Template deleted')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildTemplatesSection(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.grey[100]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.description_outlined,
                          color: AppColors.primary),
                      SizedBox(width: 12),
                      Text(
                        'PDF Invoice Templates',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textBlack,
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: _pickAndUploadTemplate,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Template'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Upload your custom letterheads or background designs (A4 size images). These templates can be selected when generating Invoices or Proformas.',
                style: TextStyle(fontSize: 14, color: AppColors.textGray),
              ),
              const SizedBox(height: 32),
              if (_isLoadingTemplates)
                const Center(child: CircularProgressIndicator())
              else if (_invoiceTemplates.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(48.0),
                    child: Column(
                      children: [
                        Icon(Icons.style_outlined,
                            size: 64, color: Colors.grey[200]),
                        const SizedBox(height: 16),
                        const Text(
                          'No custom templates uploaded yet',
                          style:
                              TextStyle(color: AppColors.textGray, fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isMobile ? 1 : 3,
                    crossAxisSpacing: 20,
                    mainAxisSpacing: 20,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: _invoiceTemplates.length,
                  itemBuilder: (context, index) {
                    final template = _invoiceTemplates[index];
                    return _buildTemplateCard(template, index);
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTemplateCard(Map<String, dynamic> template, int index) {
    final bool isDefault = template['isDefault'] ?? false;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDefault ? AppColors.primary : Colors.grey[200]!,
            width: isDefault ? 2 : 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: template['fileType'] == 'pdf'
                      ? Container(
                          color: Colors.grey[50],
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.picture_as_pdf,
                                  size: 48, color: Colors.red),
                              SizedBox(height: 8),
                              Text('PDF Document',
                                  style: TextStyle(
                                      fontSize: 12, color: AppColors.textGray)),
                            ],
                          ),
                        )
                      : Image.network(
                          template['fileUrl'],
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(
                              child: Icon(Icons.broken_image_outlined,
                                  size: 40, color: Colors.grey)),
                        ),
                ),
                if (isDefault)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'DEFAULT',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _deleteTemplate(template['_id']),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.all(4),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.image_outlined,
                    size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    template['name'] ?? 'Untitled Template',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.textBlack,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(child: Sidebar(activePage: '', isDrawer: true))
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: '')),
          Expanded(
            child: Container(
              color: AppColors.mainBackground,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DashboardHeader(),
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.arrow_back),
                              onPressed: () => Navigator.pop(context),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Admin Profile',
                              style: (isMobile
                                      ? Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                      : Theme.of(context)
                                          .textTheme
                                          .headlineMedium)
                                  ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textBlack,
                              ),
                            ),
                          ],
                        ),
                        if (!_isLoading && _activeSection == 'details')
                          ElevatedButton.icon(
                            onPressed: _isSaving ? null : _saveProfile,
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.save, size: 18),
                            label: const Text('Save Changes'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 24, vertical: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    if (_isLoading)
                      const Center(child: CircularProgressIndicator())
                    else
                      ListenableBuilder(
                        listenable: _profileManager,
                        builder: (context, _) => Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isDesktop) ...[
                              _buildSectionSelector(isMobile),
                              const SizedBox(width: 32),
                            ],
                            Expanded(
                                child: _buildProfileContent(context, isMobile)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionSelector(bool isMobile) {
    return Container(
      width: 300,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Profile Information',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textBlack,
            ),
          ),
          const SizedBox(height: 24),
          _buildSelectorItem(
            'Personal Details',
            'Update your name and profile picture',
            Icons.person_outline,
            'details',
          ),
          const SizedBox(height: 12),
          _buildSelectorItem(
            'Security',
            'Change password and 2FA',
            Icons.lock_outline,
            'security',
          ),
          const SizedBox(height: 12),
          _buildSelectorItem(
            'Invoicing Templates',
            'Upload custom invoice designs',
            Icons.description_outlined,
            'templates',
          ),
        ],
      ),
    );
  }

  Widget _buildSelectorItem(
      String title, String subtitle, IconData icon, String section) {
    final bool isActive = _activeSection == section;
    return InkWell(
      onTap: () => setState(() => _activeSection = section),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primary.withOpacity(0.05)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive
                ? AppColors.primary.withOpacity(0.1)
                : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primary
                    : AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isActive ? Colors.white : AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isActive ? AppColors.primary : AppColors.textBlack,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileContent(BuildContext context, bool isMobile) {
    return Column(
      children: [
        if (isMobile) ...[
          _buildSectionSelector(isMobile),
          const SizedBox(height: 32),
        ],
        if (_activeSection == 'details') ...[
          _buildHeroSection(isMobile),
          const SizedBox(height: 32),
          _buildDetailsSection(isMobile),
          const SizedBox(height: 32),
          _buildAccountingSection(isMobile),
        ] else if (_activeSection == 'templates') ...[
          _buildTemplatesSection(isMobile),
        ] else ...[
          _buildSecuritySection(isMobile),
        ],
      ],
    );
  }

  Widget _buildHeroSection(bool isMobile) {
    final profile = _profileManager.profile;
    final profileImage = profile?['profileImage'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(48),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Column(
        children: [
          // Profile Image Upload Container
          GestureDetector(
            onTap: _isSaving ? null : _pickImage,
            child: Stack(
              children: [
                Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: _previewImageBytes != null
                        ? Image.memory(_previewImageBytes!, fit: BoxFit.cover)
                        : (profileImage != null
                            ? Image.network(profileImage,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                    Icons.person,
                                    size: 80,
                                    color: AppColors.primary))
                            : const Icon(Icons.person,
                                size: 80, color: AppColors.primary)),
                  ),
                ),
                if (_isSaving && _previewImageBytes != null)
                  Positioned.fill(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.black26,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 5,
                  right: 5,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.camera_alt,
                        size: 22, color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Name Row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isEditingName)
                SizedBox(
                  width: 300,
                  child: TextField(
                    controller: _nameController,
                    textAlign: TextAlign.center,
                    autofocus: true,
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Admin Name',
                      hintStyle: TextStyle(color: Colors.white54),
                    ),
                    onSubmitted: (_) => setState(() => _isEditingName = false),
                  ),
                )
              else
                Text(
                  _nameController.text.isEmpty ? 'Admin' : _nameController.text,
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              const SizedBox(width: 12),
              InkWell(
                onTap: () => setState(() => _isEditingName = !_isEditingName),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _isEditingName ? Icons.check : Icons.edit,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Role Row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isEditingRole)
                SizedBox(
                  width: 250,
                  child: TextField(
                    controller: _designationController,
                    textAlign: TextAlign.center,
                    autofocus: true,
                    style: TextStyle(
                      fontSize: 22,
                      color: Colors.white.withOpacity(0.9),
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Designation',
                      hintStyle: TextStyle(color: Colors.white54),
                    ),
                    onSubmitted: (_) => setState(() => _isEditingRole = false),
                  ),
                )
              else
                Text(
                  _designationController.text.isEmpty
                      ? 'Administrator'
                      : _designationController.text,
                  style: TextStyle(
                    fontSize: 22,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              const SizedBox(width: 12),
              InkWell(
                onTap: () => setState(() => _isEditingRole = !_isEditingRole),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    _isEditingRole ? Icons.check : Icons.edit_note,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsSection(bool isMobile) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.contact_mail_outlined, color: AppColors.primary),
              const SizedBox(width: 12),
              const Text(
                'Personal Details',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textBlack,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          _buildEditableInfoRow(
              Icons.phone_enabled_outlined, 'Phone', _phoneController,
              isEditing: _isEditingPhone,
              onToggleEdit: () =>
                  setState(() => _isEditingPhone = !_isEditingPhone)),
          const Divider(height: 32),
          _buildEditableInfoRow(
              Icons.map_outlined, 'Location', _addressController,
              isEditing: _isEditingAddress,
              onToggleEdit: () =>
                  setState(() => _isEditingAddress = !_isEditingAddress)),
          const Divider(height: 32),
          _buildStaticInfoRow(Icons.verified_user_outlined, 'Account Type',
              _roleController.text),
        ],
      ),
    );
  }

  Widget _buildSecuritySection(bool isMobile) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.security_outlined, color: AppColors.primary),
              SizedBox(width: 12),
              Text(
                'Security Settings',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textBlack,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          const Text(
            'Change Password',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textBlack,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Ensure your account is using a long, random password to stay secure.',
            style: TextStyle(fontSize: 14, color: AppColors.textGray),
          ),
          const SizedBox(height: 24),
          _buildPasswordField(
            'Current Password',
            _oldPasswordController,
            obscureText: _obscureOldPassword,
            onToggleVisibility: () =>
                setState(() => _obscureOldPassword = !_obscureOldPassword),
          ),
          const SizedBox(height: 20),
          _buildPasswordField(
            'New Password',
            _newPasswordController,
            obscureText: _obscureNewPassword,
            onToggleVisibility: () =>
                setState(() => _obscureNewPassword = !_obscureNewPassword),
          ),
          const SizedBox(height: 20),
          _buildPasswordField(
            'Confirm New Password',
            _confirmPasswordController,
            obscureText: _obscureConfirmPassword,
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isChangingPassword ? null : _changePassword,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _isChangingPassword
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Update Password',
                      style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordField(String label, TextEditingController controller,
      {bool obscureText = true, VoidCallback? onToggleVisibility}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textGray),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscureText,
          decoration: InputDecoration(
            hintText: 'Enter $label',
            filled: true,
            fillColor: Colors.grey[50],
            suffixIcon: onToggleVisibility != null
                ? IconButton(
                    icon: Icon(
                      obscureText ? Icons.visibility_off : Icons.visibility,
                      color: AppColors.textGray,
                      size: 20,
                    ),
                    onPressed: onToggleVisibility,
                  )
                : null,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditableInfoRow(
      IconData icon, String label, TextEditingController controller,
      {bool isEditing = false,
      VoidCallback? onToggleEdit,
      Color? accentColor}) {
    final Color actualAccent = accentColor ?? AppColors.primary;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isEditing
                ? actualAccent.withOpacity(0.15)
                : actualAccent.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: actualAccent, size: 22),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: isEditing
                      ? actualAccent
                      : AppColors.textGray.withOpacity(0.8),
                  fontWeight: isEditing ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              const SizedBox(height: 4),
              isEditing
                  ? TextField(
                      controller: controller,
                      autofocus: true,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textBlack,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 0, vertical: 8),
                        border: UnderlineInputBorder(
                          borderSide: BorderSide(color: actualAccent, width: 2),
                        ),
                        enabledBorder: UnderlineInputBorder(
                          borderSide:
                              BorderSide(color: actualAccent, width: 1.5),
                        ),
                        focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: actualAccent, width: 2),
                        ),
                      ),
                      onSubmitted: (_) => onToggleEdit?.call(),
                    )
                  : Text(
                      controller.text.isEmpty
                          ? 'Not provided'
                          : controller.text,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textBlack,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onToggleEdit,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isEditing
                  ? actualAccent.withOpacity(0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isEditing ? Icons.check : Icons.edit_outlined,
              size: 16,
              color: isEditing
                  ? actualAccent
                  : AppColors.textGray.withOpacity(0.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAccountingSection(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Taxation Info Group
        _buildGroupHeader('Taxation Information', Icons.receipt_long_outlined),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double itemWidth = isMobile
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 24) / 2;
              return Wrap(
                runSpacing: 24,
                spacing: 24,
                children: [
                  SizedBox(
                    width: itemWidth,
                    child: _buildEditableInfoRow(
                      Icons.assignment_ind_outlined,
                      'GST Number',
                      _gstController,
                      isEditing: _isEditingGST,
                      accentColor: Colors.blue.shade600,
                      onToggleEdit: () =>
                          setState(() => _isEditingGST = !_isEditingGST),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 32),

        // Banking Info Group
        _buildGroupHeader('Banking Details', Icons.account_balance_outlined),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double itemWidth = isMobile
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 24) / 2;
              return Wrap(
                runSpacing: 24,
                spacing: 24,
                children: [
                  SizedBox(
                    width: itemWidth,
                    child: _buildEditableInfoRow(
                      Icons.person_pin_outlined,
                      'Account Holder',
                      _accountHolderController,
                      isEditing: _isEditingAccountHolder,
                      accentColor: Colors.green.shade600,
                      onToggleEdit: () => setState(() =>
                          _isEditingAccountHolder = !_isEditingAccountHolder),
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _buildEditableInfoRow(
                      Icons.account_balance_outlined,
                      'Bank Name',
                      _bankNameController,
                      isEditing: _isEditingBankName,
                      accentColor: Colors.green.shade600,
                      onToggleEdit: () => setState(
                          () => _isEditingBankName = !_isEditingBankName),
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _buildEditableInfoRow(
                      Icons.numbers_outlined,
                      'Account Number',
                      _accountNumberController,
                      isEditing: _isEditingAccountNumber,
                      accentColor: Colors.green.shade600,
                      onToggleEdit: () => setState(() =>
                          _isEditingAccountNumber = !_isEditingAccountNumber),
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _buildEditableInfoRow(
                      Icons.code_outlined,
                      'IFSC Code',
                      _ifscController,
                      isEditing: _isEditingIFSC,
                      accentColor: Colors.green.shade600,
                      onToggleEdit: () =>
                          setState(() => _isEditingIFSC = !_isEditingIFSC),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 32),

        // Digital Signature Group
        _buildGroupHeader('Authorized Signature', Icons.draw_outlined),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This signature will be appearing on all Invoices and Proformas.',
                style: TextStyle(fontSize: 14, color: AppColors.textGray),
              ),
              const SizedBox(height: 24),
              Center(
                child: Column(
                  children: [
                    Container(
                      height: 120,
                      width: 300,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (_profileManager.profile?['signatureUrl'] != null)
                            Image.network(
                              _profileManager.profile!['signatureUrl'],
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                  Icons.error_outline,
                                  color: Colors.red),
                            )
                          else if (_signaturePreviewBytes != null)
                            Image.memory(_signaturePreviewBytes!,
                                fit: BoxFit.contain)
                          else
                            const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.draw_outlined,
                                    size: 40, color: AppColors.textGray),
                                SizedBox(height: 8),
                                Text('No signature uploaded',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textGray)),
                              ],
                            ),
                          if (_isUploadingSignature)
                            Container(
                              color: Colors.white70,
                              child: const CircularProgressIndicator(),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      onPressed: _isUploadingSignature ? null : _pickSignature,
                      icon: const Icon(Icons.upload_file),
                      label: Text(
                          _profileManager.profile?['signatureUrl'] == null
                              ? 'Upload Signature'
                              : 'Change Signature'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGroupHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppColors.textGray.withOpacity(0.8), size: 18),
        const SizedBox(width: 8),
        Text(
          title.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
            color: AppColors.textGray.withOpacity(0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildStaticInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primary, size: 24),
        ),
        const SizedBox(width: 20),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 14, color: AppColors.textGray),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textBlack,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _fetchProfile() async {
    try {
      final profile = await _apiService.getProfile();
      if (mounted) {
        if (profile != null) {
          _profileManager.setProfile(profile);
          _nameController.text = profile['name'] ?? '';
          _designationController.text =
              profile['designation'] ?? 'Administrator';
          final String rawRole = profile['role'] ?? 'super_admin';
          _roleController.text = rawRole.replaceAll('_', ' ').toUpperCase();

          // Handle Role-based details
          if (rawRole == 'warehouse_admin' && profile['warehouseId'] != null) {
            final w = profile['warehouseId'];
            _phoneController.text = w['phone'] ?? '';
            _addressController.text = w['location']?['address'] ?? '';
            _gstController.text = w['gstNumber'] ?? '';
          } else if (rawRole == 'franchise_admin' &&
              profile['storeId'] != null) {
            final f = profile['storeId'];
            _phoneController.text = f['mobile'] ?? '';
            _addressController.text = f['address'] ?? f['location'] ?? '';
            _gstController.text = f['gstNumber'] ?? '';
          } else {
            _phoneController.text = profile['phone'] ?? '+91 98765 43210';
            _addressController.text =
                profile['address'] ?? 'Sector 44, Gurugram, Haryana, India';
          }

          // Fetch Accounting Details (Nested in Admin)
          final acc = profile['accountingDetails'] ?? {};
          if (acc.isNotEmpty ||
              (rawRole == 'super_admin' &&
                  profile['accountingDetails'] != null)) {
            _gstController.text = acc['gstNumber'] ?? _gstController.text;
            _bankNameController.text = acc['bankName'] ?? '';
            _accountNumberController.text = acc['accountNumber'] ?? '';
            _ifscController.text = acc['ifscCode'] ?? '';
            _accountHolderController.text = acc['accountHolderName'] ?? '';
          }
        }
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _previewImageBytes = bytes;
          _isSaving = true;
        });

        try {
          final imageUrl =
              await _apiService.uploadProfileImage(bytes, image.name);
          if (imageUrl != null) {
            await _profileManager.updateProfile(profileImage: imageUrl);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Profile image updated successfully!')),
              );
            }
          }
        } catch (e) {
          debugPrint('Error uploading image: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Upload failed: $e')),
            );
          }
        } finally {
          if (mounted) {
            setState(() {
              _isSaving = false;
              _previewImageBytes = null;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  Future<void> _pickSignature() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _signaturePreviewBytes = bytes;
          _isUploadingSignature = true;
        });

        try {
          final imageUrl = await _apiService.uploadProfileImage(
              bytes, 'signature_${image.name}');
          if (imageUrl != null) {
            await _profileManager.updateProfile(signatureUrl: imageUrl);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Signature updated successfully!')),
              );
            }
          }
        } catch (e) {
          debugPrint('Error uploading signature: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Signature upload failed: $e')),
            );
          }
        } finally {
          if (mounted) {
            setState(() {
              _isUploadingSignature = false;
              _signaturePreviewBytes = null;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error picking signature: $e');
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isSaving = true);
    try {
      // Get the raw role from original profile to avoid issues with capitalized display text
      final rawRole = _profileManager.profile?['role'] ?? 'super_admin';

      await _profileManager.updateProfile(
        name: _nameController.text,
        designation: _designationController.text,
        role: rawRole,
        phone: _phoneController.text,
        address: _addressController.text,
        accountingDetails: {
          'gstNumber': _gstController.text,
          'bankName': _bankNameController.text,
          'accountNumber': _accountNumberController.text,
          'ifscCode': _ifscController.text,
          'accountHolderName': _accountHolderController.text,
        },
      );

      setState(() {
        _isEditingName = false;
        _isEditingRole = false;
        _isEditingPhone = false;
        _isEditingAddress = false;
        _isEditingGST = false;
        _isEditingBankName = false;
        _isEditingAccountNumber = false;
        _isEditingIFSC = false;
        _isEditingAccountHolder = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Profile details updated successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating profile: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _changePassword() async {
    if (_newPasswordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('New passwords do not match!')),
      );
      return;
    }

    if (_newPasswordController.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Password must be at least 6 characters!')),
      );
      return;
    }

    setState(() => _isChangingPassword = true);
    try {
      await _apiService.changePassword(
        _oldPasswordController.text,
        _newPasswordController.text,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password updated successfully!')),
        );
        _oldPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating password: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isChangingPassword = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _designationController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _gstController.dispose();
    _bankNameController.dispose();
    _accountNumberController.dispose();
    _ifscController.dispose();
    _accountHolderController.dispose();

    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
}
