part of '../onboarding_screen.dart';

class DocumentUploadStep extends StatefulWidget {
  final VoidCallback onNext;

  const DocumentUploadStep({super.key, required this.onNext});

  @override
  State<DocumentUploadStep> createState() => _DocumentUploadStepState();
}

class _DocumentUploadStepState extends State<DocumentUploadStep> {
  final ApiService _apiService = ApiService();
  bool _isLoading = false;

  // Store uploaded URLs
  final Map<String, String> _uploadedDocs = {};
  // Store loading state for each doc
  final Map<String, bool> _uploadingState = {};

  final Map<String, String> _docLabels = {
    'businessLicense': 'Business License / Shop Act',
    'gstCertificate': 'GST Certificate',
    'ownerId': 'Owner ID (Aadhar/PAN)',
    'workshopImages': 'Workshop Images (Front/Inside)',
    'bankDetails': 'Bank Details (Cancelled Cheque)',
  };

  Future<void> _pickAndUpload(String key) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70, // Optimize for Cloudinary
      );

      if (image != null) {
        setState(() => _uploadingState[key] = true);

        final bytes = await image.readAsBytes();
        final name = image.name;

        // Upload
        final url = await _apiService.uploadFile(bytes.toList(), name);
        setState(() {
          _uploadedDocs[key] = url;
          _uploadingState[key] = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Uploaded $name")));
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _uploadingState[key] = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Upload failed: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleNext() async {
    // Validate required docs?
    // Let's require at least Business License and Owner ID
    if (!_uploadedDocs.containsKey('businessLicense') ||
        !_uploadedDocs.containsKey('ownerId')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please upload at least Business License and Owner ID"),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('franchise_id');
      if (id == null) throw Exception("Session expired. Please restart.");

      final List<Map<String, String>> docsArray = _uploadedDocs.entries
          .map(
            (e) => {
              'name': _docLabels[e.key] ?? e.key,
              'url': e.value,
              'type': e.key,
            },
          )
          .toList();

      await _apiService.updateFranchise(id, {'documents': docsArray});

      widget.onNext();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Upload Documents', style: AppTextStyles.heading1),
          const SizedBox(height: 8),
          Text(
            'We need these to verify your business.',
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(height: 24),

          _buildUploadCard('businessLicense', Icons.store),
          _buildUploadCard('gstCertificate', Icons.receipt_long),
          _buildUploadCard('ownerId', Icons.badge),
          _buildUploadCard('workshopImages', Icons.image),
          _buildUploadCard('bankDetails', Icons.account_balance), // Optional

          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleNext,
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
        ],
      ),
    );
  }

  Widget _buildUploadCard(String key, IconData icon) {
    final title = _docLabels[key]!;
    final isUploaded = _uploadedDocs.containsKey(key);
    final isUploading = _uploadingState[key] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isUploaded ? AppColors.primaryGreen : AppColors.inputBorder,
          width: isUploaded ? 1.5 : 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isUploaded
                ? AppColors.primaryGreen.withOpacity(0.1)
                : AppColors.lightGrey,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isUploaded ? Icons.check : icon,
            color: isUploaded ? AppColors.primaryGreen : AppColors.primaryBlack,
          ),
        ),
        title: Text(
          title,
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.primaryBlack,
          ),
        ),
        subtitle: Text(
          isUploaded
              ? 'Uploaded Successfully'
              : (isUploading ? 'Uploading...' : 'Tap to upload'),
          style: AppTextStyles.bodyMedium.copyWith(
            fontSize: 12,
            color: isUploaded ? AppColors.primaryGreen : Colors.grey,
          ),
        ),
        trailing: isUploading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(
                Icons.cloud_upload_outlined,
                color: isUploaded
                    ? AppColors.primaryGreen
                    : AppColors.primaryGreen,
              ),
        onTap: () => _pickAndUpload(key),
      ),
    );
  }
}
