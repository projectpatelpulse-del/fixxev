part of '../onboarding_screen.dart';

class SubmissionStep extends StatefulWidget {
  final VoidCallback onNext;

  const SubmissionStep({super.key, required this.onNext});

  @override
  State<SubmissionStep> createState() => _SubmissionStepState();
}

class _SubmissionStepState extends State<SubmissionStep> {
  bool _isLoading = false;
  final ApiService _apiService = ApiService();

  Future<void> _handleFinalSubmit() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('franchise_id');
      if (id == null) throw Exception("Session expired. Please sign in again.");

      // Finalize application status to 'Pending' (Under Review)
      await _apiService.updateFranchise(id, {
        'status': 'Pending',
        'applicationSubmittedAt': DateTime.now().toIso8601String(),
      });

      widget.onNext();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Submission failed: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle,
              color: AppColors.primaryGreen,
              size: 64,
            ),
          ),
          const SizedBox(height: 24),
          Text('Ready to Submit?', style: AppTextStyles.heading1),
          const SizedBox(height: 12),
          Text(
            'Your application is complete. Once submitted, our team will review your details.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(height: 32),
          _buildInfoRow('Timeline', 'Approval takes 24-72 hours'),
          const Divider(height: 32),
          _buildInfoRow('Support', 'support@fixxev.com'),
          const Divider(height: 32),
          _buildInfoRow('App ID', '#PARTNER-2024-X92'),

          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleFinalSubmit,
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
                  : Text('Submit for Review', style: AppTextStyles.buttonLarge),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.secondaryGrey,
          ),
        ),
        Text(
          value,
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.primaryBlack,
          ),
        ),
      ],
    );
  }
}
