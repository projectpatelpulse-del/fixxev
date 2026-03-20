part of '../onboarding_screen.dart';

class EligibilityStep extends StatelessWidget {
  final VoidCallback onNext;

  const EligibilityStep({super.key, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Who Can Become\na Partner?', style: AppTextStyles.heading1),
          const SizedBox(height: 8),
          Text(
            'Ensure you meet the following requirements before proceeding.',
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(height: 32),
          _buildRequirementCard(
            '1',
            'Business Registration',
            'Must be a registered EV or automotive workshop entity.',
          ),
          _buildRequirementCard(
            '2',
            'Certified Technicians',
            'At least 1-2 technicians available for EV service.',
          ),
          _buildRequirementCard(
            '3',
            'Diagnostic Tools',
            'Availability of basic EV diagnostic hardware/software.',
          ),
          _buildRequirementCard(
            '4',
            'Safety Compliance',
            'Adherence to standard fire and electrical safety norms.',
          ),
          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: onNext,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: Text('Proceed', style: AppTextStyles.buttonLarge),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequirementCard(
    String number,
    String title,
    String description,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightGrey),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primaryBlack,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.heading2.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(description, style: AppTextStyles.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
