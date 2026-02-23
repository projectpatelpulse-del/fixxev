import 'package:flutter/material.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:franchise_app/core/app_text_styles.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text('Terms & Conditions', style: AppTextStyles.heading2),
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
                '1. Acceptance of Terms',
                'By accessing or using the FIXXev Franchise App, you agree to be bound by these terms and conditions. If you do not agree to all of these terms, do not use the application.',
              ),
              _buildSection(
                '2. Use of License',
                'This app is provided for franchise management purposes only. You are permitted to manage your center details, technicians, and bookings as part of your agreement with FIXXev.',
              ),
              _buildSection(
                '3. Accuracy of Information',
                'You are responsible for ensuring all information provided (location, services, availability) is accurate and up to date for customers.',
              ),
              _buildSection(
                '4. Privacy & Data',
                'Your use of the app is also governed by our Privacy Policy. We collect data necessary to provide service center management features.',
              ),
              _buildSection(
                '5. Termination',
                'FIXXev reserves the right to terminate access to the app for violations of these terms or the primary franchise agreement.',
              ),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  '© 2026 FIXXev. All rights reserved.',
                  style: TextStyle(color: Colors.grey[400], fontSize: 11),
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
