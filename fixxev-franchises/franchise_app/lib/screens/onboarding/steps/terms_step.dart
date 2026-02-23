part of '../onboarding_screen.dart';

class TermsStep extends StatefulWidget {
  final VoidCallback onNext;

  const TermsStep({super.key, required this.onNext});

  @override
  State<TermsStep> createState() => _TermsStepState();
}

class _TermsStepState extends State<TermsStep> {
  bool _accepted = false;
  bool _isLoading = false;
  final ApiService _apiService = ApiService();

  Future<void> _handleContinue() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('franchise_id');
      if (id == null) throw Exception("Session expired");

      await _apiService.updateFranchise(id, {
        'agreedToTerms': true,
        'agreedAt': DateTime.now().toIso8601String(),
      });

      widget.onNext();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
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
          Text('Terms & Agreement', style: AppTextStyles.heading1),
          const SizedBox(height: 24),
          // ... (text content remains same)
          Container(
            height: 300,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.lightGrey,
              borderRadius: BorderRadius.circular(16),
            ),
            child: SingleChildScrollView(
              child: Text(
                '''1. FIXXev Service Standards: The Partner agrees to maintain the quality standards set by FIXXev.

2. Warranty & Safety: All repairs must comply with OEM warranty guidelines.

3. Pricing Norms: Service charges must adhere to the standardized rate card.

4. Payout Cycles: Payments will be processed weekly on Fridays.

5. Data Policy: Customer data is confidential and property of FIXXev.

... (More legal text)
                ''',
                style: AppTextStyles.bodyMedium.copyWith(height: 1.6),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: TextButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.download, color: AppColors.primaryGreen),
              label: const Text(
                'Download Agreement PDF',
                style: TextStyle(color: AppColors.primaryGreen),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Checkbox(
                value: _accepted,
                activeColor: AppColors.primaryGreen,
                onChanged: (v) => setState(() => _accepted = v == true),
              ),
              Expanded(
                child: Text(
                  'I accept the Terms & Conditions and Privacy Policy.',
                  style: AppTextStyles.bodyMedium.copyWith(fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: (_accepted && !_isLoading) ? _handleContinue : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlack,
                disabledBackgroundColor: Colors.grey[400],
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
                  : Text('Accept & Continue', style: AppTextStyles.buttonLarge),
            ),
          ),
        ],
      ),
    );
  }
}
