import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:fixxev/widgets/custom_app_bar.dart';
import 'package:fixxev/widgets/footer_widget.dart';
import 'package:go_router/go_router.dart';

class BlogDetailScreen extends StatelessWidget {
  final Map<String, String> post;

  const BlogDetailScreen({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildModernHero(context, isMobile),
                _buildModernContent(context, isMobile),
                const SizedBox(height: 80),
                const FooterWidget(),
              ],
            ),
          ),
          ],
      ),
    );
  }

  Widget _buildModernHero(BuildContext context, bool isMobile) {
    return Container(
      height: isMobile ? 400 : 500,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.network(
              post['image'] ?? '',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.8),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: isMobile ? 24 : 80,
            right: isMobile ? 24 : 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.accentBlue,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    post['category']?.toUpperCase() ?? 'NEWS',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  post['title'] ?? '',
                  style: AppTextStyles.heroTitle.copyWith(
                    fontSize: isMobile ? 32 : 56,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernContent(BuildContext context, bool isMobile) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 800),
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 24 : 40,
          vertical: 60,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primaryNavy.withOpacity(0.1),
                  child: const Icon(Icons.person, color: AppColors.primaryNavy),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fixxev Editorial',
                      style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      post['date'] ?? '',
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.textGrey),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 48),
            Text(
              post['excerpt'] ?? '',
              style: AppTextStyles.bodyLarge.copyWith(
                fontSize: 20,
                height: 1.6,
                fontWeight: FontWeight.w500,
                color: AppColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'Electric vehicle infrastructure in India is evolving at an unprecedented pace. With the government\'s push through schemes like FAME-II and the growing awareness among consumers, the transition to sustainable mobility is no longer just a vision—it\'s a reality in progress.',
              style: AppTextStyles.bodyMedium.copyWith(
                height: 1.8,
                fontSize: 17,
                color: AppColors.textGrey,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.accentBlue.withOpacity(0.2)),
              ),
              child: Text(
                '\"The future of mobility is electric, and our mission is to make that transition seamless for every Indian citizen.\"',
                style: AppTextStyles.bodyLarge.copyWith(
                  fontStyle: FontStyle.italic,
                  color: AppColors.primaryNavy,
                  fontSize: 18,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'At FIXXEV, we are committed to supporting this revolution by providing world-class service and maintenance solutions. Our AIOT-powered diagnostics and expert technicians ensure that every EV on the road performs at its peak efficiency.',
              style: AppTextStyles.bodyMedium.copyWith(
                height: 1.8,
                fontSize: 17,
                color: AppColors.textGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
