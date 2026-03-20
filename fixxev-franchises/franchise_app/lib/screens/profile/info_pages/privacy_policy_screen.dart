import 'package:flutter/material.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:franchise_app/core/app_text_styles.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text('Privacy Policy', style: AppTextStyles.heading2),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Last Updated: January 2026',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
              const SizedBox(height: 20),
              _buildSection(
                '1. Information Collection',
                'We collect information you provide directly to us when you create an account, update your center profile, or communicate with us. This includes name, email, phone number, and workshop location data.',
              ),
              _buildSection(
                '2. How We Use Information',
                'We use the information we collect to provide, maintain, and improve our services, including displaying your center on the customer app map and managing technician assignments.',
              ),
              _buildSection(
                '3. Location Data',
                'The app collects precise location coordinates to allow customers to find your workshop. This data is only stored after you explicitly click "Save" on the profile page.',
              ),
              _buildSection(
                '4. Data Security',
                'We implement industry-standard security measures to protect your data from unauthorized access, disclosure, or destruction.',
              ),
              _buildSection(
                '5. Contact Us',
                'If you have any questions about this Privacy Policy, please contact us at privacy@fixxev.com.',
              ),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  'Your privacy is important to us.',
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        Text(
          content,
          style: TextStyle(color: Colors.grey[800], fontSize: 14, height: 1.5),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
