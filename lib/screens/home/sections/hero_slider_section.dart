import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:fixxev/widgets/buttons/primary_button.dart';
import 'package:fixxev/core/providers/theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

/// Hero Carousel section with high-quality 4K background images - Ken Burns Zoom Effect
class HeroSliderSection extends StatefulWidget {
  final Map<String, dynamic> content;
  const HeroSliderSection({super.key, required this.content});

  @override
  State<HeroSliderSection> createState() => _HeroSliderSectionState();
}

class _HeroSliderSectionState extends State<HeroSliderSection>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  Timer? _autoPlayTimer;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  late AnimationController _zoomController;
  late Animation<double> _zoomAnimation;

  List<Map<String, String>> _slides = [];

  void _parseSlides() {
    final dynamic dynamicSlides = widget.content['heroSlides'];
    if (dynamicSlides != null &&
        dynamicSlides is List &&
        dynamicSlides.isNotEmpty) {
      _slides = dynamicSlides
          .map(
            (s) => {
              'image': (s['image'] ?? '').toString(),
              'tagline': (s['tagline'] ?? '').toString(),
              'title': (s['title'] ?? '').toString(),
              'subtitle': (s['subtitle'] ?? '').toString(),
              'buttonText': (s['buttonText'] ?? '').toString(),
            },
          )
          .toList();
    } else {
      _slides = [
        {
          'image':
              'https://images.unsplash.com/photo-1593941707882-a5bba14938c7?ixlib=rb-4.0.3&auto=format&fit=crop&w=2000&q=80',
          'tagline': 'LAUNCH ANNOUNCEMENT',
          'title': widget.content['heroTitle'] ?? 'Driving India’s EV Future ⚡',
          'subtitle':
              widget.content['heroSubtitle'] ??
              'Fixx EV is solving the biggest barriers to electric vehicle adoption in India — reliable after-sales service and spares availability.',
          'buttonText': 'JOIN THE MISSION',
        },
        {
          'image':
              'https://images.unsplash.com/photo-1619642751034-765dfdf7c58e?ixlib=rb-4.0.3&auto=format&fit=crop&w=2000&q=80',
          'tagline': 'SERVICE ECOSYSTEM',
          'title': '500+ Authorized Service Centres',
          'subtitle':
              'We are building a nationwide, standardized EV after-sales network across key cities and towns in India.',
          'buttonText': 'FRANCHISE OPPORTUNITY',
        },
      ];
    }
  }

  @override
  void initState() {
    super.initState();
    _parseSlides();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));

    _zoomController = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    );
    _zoomAnimation = Tween<double>(
      begin: 1.0,
      end: 1.15,
    ).animate(CurvedAnimation(parent: _zoomController, curve: Curves.linear));

    _fadeController.forward();
    _zoomController.repeat(reverse: true);
    _startAutoPlay();
  }

  void _startAutoPlay() {
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 6), (timer) {
      if (mounted) {
        final nextIndex = (_currentIndex + 1) % _slides.length;
        _pageController.animateToPage(
          nextIndex,
          duration: const Duration(milliseconds: 1000),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    _fadeController.dispose();
    _zoomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final screenHeight = MediaQuery.of(
          context,
        ).size.height; // Use full height

        // precise breakpoints
        final isMobile = screenWidth < 600;
        final isTablet = screenWidth >= 600 && screenWidth < 1200;
        final isDesktop = screenWidth >= 1200;

        // Dynamic Height calculation
        double heroHeight = screenHeight * 0.95;
        if (isMobile) heroHeight = screenHeight * 0.85;
        if (screenWidth > 1600)
          heroHeight = screenHeight * 0.90; // Large screens

        return SizedBox(
          height: heroHeight,
          width: double.infinity,
          child: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                  if (!isMobile) {
                    _fadeController.reset();
                    _fadeController.forward();
                  }
                },
                itemCount: _slides.length,
                itemBuilder: (context, index) {
                  if (isMobile) return _buildSlideBackground(index);
                  return ScaleTransition(
                    scale: _zoomAnimation,
                    child: _buildSlideBackground(index),
                  );
                },
              ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withOpacity(0.6),
                        Colors.black.withOpacity(0.3),
                        Colors.black.withOpacity(0.1),
                      ],
                      stops: const [0.0, 0.6, 1.0],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Consumer<ThemeProvider>(
                  builder: (context, themeProvider, child) {
                    return ClipPath(
                      clipper: _DiagonalClipper(),
                      child: Container(
                        height: isMobile ? 60 : 120,
                        decoration: BoxDecoration(
                          gradient: themeProvider.primaryGradient,
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (isDesktop)
                Positioned(
                  right: screenWidth * 0.05,
                  top: screenHeight * 0.15,
                  child: _buildFloatingIcons(),
                ),
              Positioned.fill(
                child: isMobile
                    ? _buildContent(isMobile, isTablet, screenWidth)
                    : FadeTransition(
                        opacity: _fadeAnimation,
                        child: _buildContent(isMobile, isTablet, screenWidth),
                      ),
              ),
              if (!isMobile)
                Positioned(
                  left: isTablet ? 20 : 30,
                  top: screenHeight * 0.35,
                  child: _buildSocialLinks(),
                ),
              Positioned(
                bottom: isMobile ? 80 : 150,
                left: isMobile ? 24 : (isTablet ? 60 : 80),
                child: _buildCarouselIndicators(),
              ),
              if (!isMobile)
                Positioned(
                  right: isTablet ? 40 : 80,
                  bottom: isTablet ? 80 : 110,
                  child: Row(
                    children: [
                      _buildNavButton(Icons.arrow_back_ios_new, _previousSlide),
                      const SizedBox(width: 12),
                      _buildNavButton(Icons.arrow_forward_ios, _nextSlide),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSlideBackground(int index) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.network(
          _slides[index]['image']!,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(color: AppColors.primaryNavy);
          },
        ),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 1.5, sigmaY: 1.5),
          child: Container(color: Colors.transparent),
        ),
      ],
    );
  }

  Widget _buildContent(bool isMobile, bool isTablet, double screenWidth) {
    final slide = _slides[_currentIndex];

    // Responsive Dimensions
    double horizontalPadding = isMobile ? 24 : (isTablet ? 60 : 80);
    double titleSize = isMobile ? 32 : (isTablet ? 42 : 56);
    double subtitleSize = isMobile ? 14 : (isTablet ? 15 : 18);
    double taglineLetterSpacing = isMobile ? 1.5 : 2;
    double maxContentWidth = isMobile
        ? double.infinity
        : (isTablet ? 500 : 700);
    double maxSubtitleWidth = isMobile
        ? double.infinity
        : (isTablet ? 450 : 550);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: isMobile ? 18 : 24,
                decoration: BoxDecoration(
                  color: AppColors.accentBlue,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(width: isMobile ? 10 : 14),
              Text(
                slide['tagline']!.toUpperCase(),
                style: AppTextStyles.heroTagline.copyWith(
                  color: AppColors.textLight.withAlpha(200),
                  letterSpacing: taglineLetterSpacing,
                  fontSize: isMobile ? 12 : 14,
                ),
              ),
            ],
          ),
          SizedBox(height: isMobile ? 16 : 28),
          if (isMobile)
            SizedBox(
              width: double.infinity,
              child: Text(
                slide['title']!,
                style: AppTextStyles.heroTitle.copyWith(
                  fontSize: titleSize,
                  height: 1.1,
                ),
              ),
            )
          else
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.2),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: SizedBox(
                key: ValueKey(_currentIndex),
                width: maxContentWidth,
                child: Text(
                  slide['title']!,
                  style: AppTextStyles.heroTitle.copyWith(
                    fontSize: titleSize,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          SizedBox(height: isMobile ? 16 : 24),
          SizedBox(
            width: maxSubtitleWidth,
            child: Text(
              slide['subtitle']!,
              style: AppTextStyles.heroSubtitle.copyWith(
                fontSize: subtitleSize,
                height: 1.5,
              ),
            ),
          ),
          SizedBox(height: isMobile ? 30 : 40),
          PrimaryButton(
            text: slide['buttonText']!,
            icon: Icons.arrow_forward,
            onPressed: () => context.go('/contact'),
            height: isMobile ? 44 : 50,
            fontSize: isMobile ? 14 : 16,
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingIcons() {
    return Column(
      children: [
        _floatingIconItem(Icons.settings_suggest, 'Diagnostics'),
        const SizedBox(height: 20),
        _floatingIconItem(Icons.battery_charging_full, 'Battery'),
        const SizedBox(height: 20),
        _floatingIconItem(Icons.build_circle, 'Repairs'),
        const SizedBox(height: 20),
        _floatingIconItem(Icons.inventory_2, 'Spare Parts'),
      ],
    );
  }

  Widget _floatingIconItem(IconData icon, String label) {
    return Container(
      width: 130,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(50),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.secondary.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.secondary, size: 30),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSocialLinks() {
    return Column(
      children: [
        _socialIcon(Icons.facebook),
        const SizedBox(height: 14),
        _socialIcon(Icons.camera_alt_outlined),
        const SizedBox(height: 14),
        _socialIcon(Icons.link),
      ],
    );
  }

  Widget _socialIcon(IconData icon) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.textLight.withAlpha(15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.textLight.withAlpha(25)),
      ),
      child: Icon(icon, color: AppColors.textLight, size: 20),
    );
  }

  Widget _buildCarouselIndicators() {
    return Row(
      children: List.generate(
        _slides.length,
        (index) => GestureDetector(
          onTap: () {
            _pageController.animateToPage(
              index,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
            );
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: _currentIndex == index ? 48 : 16,
            height: 5,
            margin: const EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              color: _currentIndex == index
                  ? AppColors.secondary
                  : AppColors.textLight.withAlpha(60),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavButton(IconData icon, VoidCallback onPressed) {
    return Material(
      color: AppColors.accentRed.withAlpha(200),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 52,
          height: 52,
          child: Icon(icon, color: AppColors.textLight, size: 20),
        ),
      ),
    );
  }

  void _previousSlide() {
    final prevIndex = (_currentIndex - 1 + _slides.length) % _slides.length;
    _pageController.animateToPage(
      prevIndex,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOutCubic,
    );
  }

  void _nextSlide() {
    final nextIndex = (_currentIndex + 1) % _slides.length;
    _pageController.animateToPage(
      nextIndex,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOutCubic,
    );
  }
}

class _DiagonalClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(size.width, size.height);
    path.lineTo(size.width, 0);
    path.lineTo(0, size.height * 0.65);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
