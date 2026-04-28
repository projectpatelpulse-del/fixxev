import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:fixxev/core/constants/app_constants.dart';
import 'package:fixxev/core/services/api_service.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

/// Footer widget with hover effects and animations
class FooterWidget extends StatefulWidget {
  const FooterWidget({super.key});

  @override
  State<FooterWidget> createState() => _FooterWidgetState();
}

class _FooterWidgetState extends State<FooterWidget> {
  final ApiService _apiService = ApiService();
  Map<String, dynamic> _footerData = {};

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    try {
      final results = await Future.wait([
        _apiService.getPageContent('footer'),
        _apiService.getSettings(),
      ]);
      if (mounted) {
        setState(() {
          _footerData = results[0];
        });
      }
    } catch (e) {
      // Keep existing footer defaults when API call fails.
    }
  }

  Future<void> _launchUrl(String url) async {
    if (url.isEmpty) return;
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      debugPrint('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(color: AppColors.primaryNavy),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 20 : 80,
              vertical: 30,
            ),
            child: isMobile ? _buildMobileLayout() : _buildDesktopLayout(),
          ),
          // Bottom bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 40),
            decoration: const BoxDecoration(color: AppColors.backgroundDark),
            child: Center(
              child: Text(
                '© ${DateTime.now().year} FIXXEV. All Rights Reserved.',
                style: AppTextStyles.footerText.copyWith(
                  fontSize: 12,
                  color: Colors.white70,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 4, child: _buildCompanyInfo()),
        const SizedBox(width: 60),
        Expanded(
          flex: 2,
          child: _FooterLinksColumn(
            title: 'EXPLORE',
            links: const [
              {'label': 'About FIXXEV', 'path': '/about'},
              {'label': 'Spare Parts', 'path': '/products'},
              {'label': 'Dealership', 'path': '/ckd-dealership'},
              {'label': 'Blog', 'path': '/blog'},
              {'label': 'Team Experts', 'path': '/team'},
              {'label': 'Get in Touch', 'path': '/contact'},
            ],
          ),
        ),
        const SizedBox(width: 60),
        Expanded(flex: 5, child: _buildGiantContactIcons()),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCompanyInfo(),
        const SizedBox(height: 60),
        _FooterLinksColumn(
          title: 'QUICK LINKS',
          links: const [
            {'label': 'Home', 'path': '/'},
            {'label': 'About Us', 'path': '/about'},
            {'label': 'Spare Parts', 'path': '/products'},
            {'label': 'Dealership', 'path': '/ckd-dealership'},
            {'label': 'Blog', 'path': '/blog'},
            {'label': 'Team', 'path': '/team'},
            {'label': 'Contact', 'path': '/contact'},
          ],
        ),
        const SizedBox(height: 60),
        _buildGiantContactIcons(),
      ],
    );
  }

  Widget _buildCompanyInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AnimatedLogo(logoUrl: _footerData['logo']),
        const SizedBox(height: 16),
        Text(
          _footerData['tagline'] ??
              'Fixx EV Technologies Pvt. Ltd. is building India’s largest, nationwide standardized EV after-sales service and spares network.',
          style: AppTextStyles.footerText.copyWith(
            height: 1.5,
            color: Colors.white70,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 16),
        _buildSocialLinks(),
      ],
    );
  }

  Widget _buildSocialLinks() {
    return Row(
      children: [
        if (_footerData['facebook']?.isNotEmpty == true)
          _AnimatedSocialButton(
            icon: FontAwesomeIcons.facebookF,
            onTap: () => _launchUrl(_footerData['facebook']),
          ),
        if (_footerData['instagram']?.isNotEmpty == true ||
            _footerData['instagram'] == null)
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: _AnimatedSocialButton(
              icon: FontAwesomeIcons.instagram,
              onTap: () => _launchUrl(
                _footerData['instagram'] ?? AppConstants.instagramUrl,
              ),
            ),
          ),
        if (_footerData['linkedin']?.isNotEmpty == true ||
            _footerData['linkedin'] == null)
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: _AnimatedSocialButton(
              icon: FontAwesomeIcons.linkedinIn,
              onTap: () => _launchUrl(
                _footerData['linkedin'] ?? AppConstants.linkedinUrl,
              ),
            ),
          ),
        if (_footerData['whatsapp']?.isNotEmpty == true ||
            _footerData['whatsapp'] == null)
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: _AnimatedSocialButton(
              icon: FontAwesomeIcons.whatsapp,
              onTap: () => _launchUrl(
                _footerData['whatsapp'] ?? AppConstants.whatsappUrl,
              ),
            ),
          ),
        if (_footerData['youtube']?.isNotEmpty == true)
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: _AnimatedSocialButton(
              icon: FontAwesomeIcons.youtube,
              onTap: () => _launchUrl(_footerData['youtube']),
            ),
          ),
      ],
    );
  }

  Widget _buildGiantContactIcons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _GiantIconRow(
          icon: Icons.phone_in_talk,
          text: _footerData['phone'] ?? AppConstants.phoneNumber,
          onTap: () => _launchUrl(
            'tel:${_footerData['phone'] ?? AppConstants.phoneNumber}',
          ),
        ),
        const SizedBox(height: 12),
        _GiantIconRow(
          icon: Icons.alternate_email,
          text: _footerData['email'] ?? AppConstants.email,
          onTap: () => _launchUrl(
            'mailto:${_footerData['email'] ?? AppConstants.email}',
          ),
        ),
        const SizedBox(height: 12),
        _GiantIconRow(
          icon: Icons.location_on_outlined,
          text: _footerData['address'] ?? AppConstants.address,
        ),
      ],
    );
  }
}

class _GiantIconRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onTap;
  const _GiantIconRow({required this.icon, required this.text, this.onTap});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(right: 40),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.white.withAlpha(40),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.white.withAlpha(100),
                    width: 1,
                  ),
                ),
                child: Icon(icon, color: AppColors.white, size: 24),
              ),
              const SizedBox(width: 16),
              Flexible(
                child: Text(
                  text,
                  style: AppTextStyles.footerText.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedLogo extends StatelessWidget {
  final String? logoUrl;
  const _AnimatedLogo({this.logoUrl});

  @override
  Widget build(BuildContext context) {
    return logoUrl != null && logoUrl!.isNotEmpty
        ? SizedBox(
            height: 60,
            child: Image.network(
              logoUrl!,
              fit: BoxFit.contain,
              alignment: Alignment.topLeft,
              errorBuilder: (context, error, stackTrace) => _buildDefaultLogo(),
            ),
          )
        : _buildDefaultLogo();
  }

  Widget _buildDefaultLogo() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Center(
            child: Text(
              'F',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: AppColors.electricBlue,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: 'FIXX',
                style: AppTextStyles.sectionTitleLight.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textLight,
                ),
              ),
              TextSpan(
                text: 'EV',
                style: AppTextStyles.sectionTitleLight.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.accentTeal,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AnimatedSocialButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _AnimatedSocialButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.textLight.withAlpha(15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppColors.textLight, size: 20),
        ),
      ),
    );
  }
}

class _FooterLinksColumn extends StatelessWidget {
  final String title;
  final List<Map<String, String>> links;
  const _FooterLinksColumn({required this.title, required this.links});
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTextStyles.sectionTitleLight.copyWith(fontSize: 16),
        ),
        const SizedBox(height: 4),
        Container(width: 30, height: 3, color: AppColors.accentTeal),
        const SizedBox(height: 20),
        ...links.map(
          (link) => _AnimatedFooterLink(
            text: link['label']!,
            onTap: () => context.go(link['path']!),
          ),
        ),
      ],
    );
  }
}

class _AnimatedFooterLink extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const _AnimatedFooterLink({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Icon(Icons.chevron_right, color: AppColors.secondary, size: 16),
              const SizedBox(width: 8),
              DefaultTextStyle(
                style: AppTextStyles.footerLink.copyWith(
                  color: AppColors.textLight,
                ),
                child: Text(text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
