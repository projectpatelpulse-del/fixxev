import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';

class LegalPoliciesScreen extends StatelessWidget {
  const LegalPoliciesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Legal & Policies'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Terms & Conditions', style: AppTextStyles.heading2),
            const SizedBox(height: 16),
            _buildSection(
              'Acceptance of Terms',
              'By accessing and using the FIXXev mobile application, you accept and agree to be bound by the terms and provisions of this agreement.',
            ),
            _buildSection(
              'Service Usage',
              'FIXXev provides a platform to book EV repair and maintenance services. Users must provide accurate information when booking services.',
            ),
            _buildSection(
              'Booking & Cancellation',
              'All bookings are subject to availability. Cancellations must be made at least 2 hours before the scheduled service time to avoid cancellation charges.',
            ),
            const SizedBox(height: 32),
            Text('Privacy Policy', style: AppTextStyles.heading2),
            const SizedBox(height: 16),
            _buildSection(
              'Information Collection',
              'We collect information that you provide directly to us, including your name, email address, phone number, and vehicle details.',
            ),
            _buildSection(
              'Use of Information',
              'We use the information we collect to provide, maintain, and improve our services, process bookings, and communicate with you.',
            ),
            _buildSection(
              'Data Security',
              'We implement appropriate security measures to protect your personal information against unauthorized access, alteration, disclosure, or destruction.',
            ),
            _buildSection(
              'Third-Party Sharing',
              'We do not sell your personal information. We may share data with service providers who assist us in operating our platform.',
            ),
            const SizedBox(height: 32),
            Text('Refund Policy', style: AppTextStyles.heading2),
            const SizedBox(height: 16),
            _buildSection(
              'Service Cancellation Refunds',
              'Cancellations made more than 2 hours before service will receive a full refund. Cancellations within 2 hours may incur a cancellation fee.',
            ),
            _buildSection(
              'Service Quality',
              'If you are not satisfied with the service quality, please contact our support team within 24 hours for resolution.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[700],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
