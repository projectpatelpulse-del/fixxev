import 'package:flutter/material.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:franchise_app/core/app_text_styles.dart';
import 'package:franchise_app/core/api_service.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final ApiService _apiService = ApiService();
  Map<String, dynamic>? _settings;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final settings = await _apiService.getSettings();
      setState(() {
        _settings = settings;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    final String email = _settings?['contactEmail'] ?? 'support@fixxev.com';
    final String phone = _settings?['contactPhone'] ?? '+91 XXXXX XXXXX';
    final String website = _settings?['siteName'] != null
        ? 'www.${_settings!['siteName'].toString().toLowerCase()}.com'
        : 'www.fixxev.com';

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text('Help & Support', style: AppTextStyles.heading2),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildContactCard(
                    context,
                    'Customer Care',
                    phone,
                    Icons.phone_in_talk,
                    Colors.blue,
                    () => _launchUrl('tel:$phone'),
                  ),
                  const SizedBox(height: 16),
                  _buildContactCard(
                    context,
                    'Email Support',
                    email,
                    Icons.email_outlined,
                    Colors.orange,
                    () => _launchUrl('mailto:$email'),
                  ),
                  const SizedBox(height: 16),
                  _buildContactCard(
                    context,
                    'Main Website',
                    website,
                    Icons.language,
                    Colors.green,
                    () => _launchUrl('https://$website'),
                  ),
                  const SizedBox(height: 30),
                  Text('FAQs', style: AppTextStyles.heading3),
                  const SizedBox(height: 16),
                  _buildFaqItem(
                    'How to update my location?',
                    'Go to Franchise Details and tap "Use Current Location" or pinpoint on the map.',
                  ),
                  _buildFaqItem(
                    'How to add technicians?',
                    'Navigate to Franchise Details, scroll to the bottom, and click "Add New" in the Technicians section.',
                  ),
                  _buildFaqItem(
                    'Issues with image upload?',
                    'Ensure you have a stable internet connection and the image size is under 10MB.',
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildContactCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildFaqItem(String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        title: Text(
          question,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              answer,
              style: TextStyle(color: Colors.grey[700], fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
