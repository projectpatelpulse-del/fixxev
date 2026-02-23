import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';
import 'onboarding_web.dart' if (dart.library.io) 'onboarding_stub.dart';
import 'rotation_helper_web.dart'
    if (dart.library.io) 'rotation_helper_stub.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:video_player/video_player.dart';

import '../splash/splash_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  int _currentPage = 0;
  bool _showSplash = true;
  bool _isReady = false;

  late AnimationController _fadeController;
  late AnimationController _slideController;

  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late AnimationController _dropController;
  late Animation<Offset> _dropAnimation;
  late PageController _pageController;
  final Map<int, VideoPlayerController> _videoControllers = {};

  String _viewId = 'sketchfab-viewer-${DateTime.now().millisecondsSinceEpoch}';

  final List<OnboardingPage> _pages = [
    OnboardingPage(
      title: 'Expert EV Service',
      description:
          'Professional maintenance and repair services for all electric vehicles with certified technicians',
      color: AppColors.accentBlue,
      vehicleType: VehicleType.scooter,
      rotation: -math.pi / 2, // Left side view (matching -90deg on web)
      videoAsset: 'assets/videos/screen1.mp4',
    ),
    OnboardingPage(
      title: 'Genuine EV Parts',
      description:
          'Access to authentic spare parts and accessories for your electric vehicle at competitive prices',
      color: AppColors.accentTeal,
      vehicleType: VehicleType.scooter, // Use scooter for all pages
      rotation: 0.0, // Front view (matching 0deg on web)
      videoAsset: 'assets/videos/screen2.mp4',
    ),
    OnboardingPage(
      title: 'Franchise Opportunities',
      description:
          'Join India\'s fastest growing EV service network and be part of the electric revolution',
      color: AppColors.primaryNavy,
      vehicleType: VehicleType.scooter, // Use scooter for all pages
      rotation: math.pi / 2, // Right side view (matching 90deg on web)
      videoAsset: 'assets/videos/screen3.mp4',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    if (kIsWeb) {
      registerWebView(_viewId);
    }

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeIn));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _dropController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _dropAnimation =
        Tween<Offset>(begin: const Offset(0, -2.0), end: Offset.zero).animate(
          CurvedAnimation(parent: _dropController, curve: Curves.elasticOut),
        );

    _fadeController.forward();
    _slideController.forward();
    _dropController.forward();

    _initVideo();

    // Splash Timer + Asset Preloading
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        _checkReadiness();
      }
    });
  }

  void _checkReadiness() {
    // We are ready if:
    // 1. Current page video is initialized (if any)
    // 2. 5 seconds has passed (guaranteed by the delayed call above)
    bool videoReady = true;
    if (_videoControllers.containsKey(0)) {
      if (!_videoControllers[0]!.value.isInitialized) videoReady = false;
    }

    if (videoReady) {
      setState(() => _isReady = true);
    } else {
      // If video still not ready, check again in 500ms
      Future.delayed(const Duration(milliseconds: 500), _checkReadiness);
    }
  }

  void _initVideo() {
    for (int i = 0; i < _pages.length; i++) {
      final asset = _pages[i].videoAsset;
      if (asset != null) {
        final controller = VideoPlayerController.asset(asset);
        _videoControllers[i] = controller;
        controller.initialize().then((_) {
          controller.setLooping(true);
          controller.setVolume(0); // Muted
          if (i == _currentPage) {
            controller.play();
          }
          if (mounted) {
            setState(() {}); // Rebuild to show video
            _checkReadiness();
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    _dropController.dispose();
    for (var controller in _videoControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });

    // Handle video play/pause
    _videoControllers.forEach((key, controller) {
      if (key == page) {
        controller.play();
      } else {
        controller.pause();
      }
    });

    // Rotate 3D model on web
    if (kIsWeb) {
      _rotate3DModel(page);
    }

    _fadeController.reset();
    _slideController.reset();
    _fadeController.forward();
    _slideController.forward();
  }

  void _rotate3DModel(int page) {
    // Call the platform-specific rotation helper
    rotate3DModelWeb(page);
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _skipOnboarding() {
    _completeOnboarding();
  }

  void _completeOnboarding() {
    context.go('/auth/google');
  }

  @override
  Widget build(BuildContext context) {
    // Light mode colors
    final isMediaPage =
        _pages[_currentPage].videoAsset != null ||
        _pages[_currentPage].imageAsset != null;
    final lightBg = isMediaPage ? Colors.white : AppColors.lightGrey;
    final accentColor = _pages[_currentPage].color;

    return Scaffold(
      backgroundColor: lightBg,
      body: Stack(
        children: [
          // Main Onboarding Content
          _buildOnboardingContent(accentColor),

          // Splash Screen Overlay
          if (_showSplash)
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 800),
              tween: Tween(begin: 1.0, end: _isReady ? 0.0 : 1.0),
              onEnd: () {
                if (_isReady) {
                  setState(() => _showSplash = false);
                }
              },
              builder: (context, value, child) {
                return IgnorePointer(
                  ignoring: value < 0.1,
                  child: Opacity(
                    opacity: value,
                    child: SplashScreen(
                      isReady: _isReady,
                      onFinish: () {
                        // This trigger is now handled by the Tween end and _isReady flag
                      },
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildOnboardingContent(Color accentColor) {
    return Stack(
      children: [
        // Background soft glow
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _pageController,
            builder: (context, child) {
              final isVideoPage = _pages[_currentPage].videoAsset != null;
              return CustomPaint(
                painter: BackgroundGlowPainter(
                  color: accentColor,
                  opacity: isVideoPage ? 0.0 : 0.1,
                ),
              );
            },
          ),
        ),

        // Soft Shadow behind 3D Model (conditional for non-video pages)
        if (_pages[_currentPage].videoAsset == null)
          Positioned(
            top: MediaQuery.of(context).size.height * 0.25,
            left: 0,
            right: 0,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                width: 250,
                height: 100,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.elliptical(250, 100)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 40,
                      spreadRadius: 10,
                      offset: const Offset(
                        0,
                        80,
                      ), // Position shadow under model
                    ),
                  ],
                ),
              ),
            ),
          ),

        // Main Content
        SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 10),

              // Skip Button
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: TextButton(
                    onPressed: _completeOnboarding,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textGrey,
                    ),
                    child: const Text(
                      'Skip',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),

              // Content Area (Video or 3D Model)
              Expanded(
                flex: 5,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildMediaContent(),
                ),
              ),

              // Text Content
              Expanded(
                flex: 3,
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: _onPageChanged,
                  itemCount: _pages.length,
                  itemBuilder: (context, index) {
                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: _buildPageContent(_pages[index]),
                    );
                  },
                ),
              ),

              // Bottom Navigation
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 30),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Page Indicators
                    Row(
                      children: List.generate(
                        _pages.length,
                        (index) => _buildIndicator(index),
                      ),
                    ),

                    // Next/Get Started Button
                    _buildNextButton(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMediaContent() {
    final page = _pages[_currentPage];
    final isVideoPage = page.videoAsset != null;
    final isImagePage = page.imageAsset != null;

    if (isVideoPage) {
      return Center(
        child:
            _videoControllers.containsKey(_currentPage) &&
                _videoControllers[_currentPage]!.value.isInitialized
            ? AspectRatio(
                aspectRatio: _videoControllers[_currentPage]!.value.aspectRatio,
                child: VideoPlayer(_videoControllers[_currentPage]!),
              )
            : const CircularProgressIndicator(),
      );
    } else if (isImagePage) {
      return Center(child: Image.asset(page.imageAsset!, fit: BoxFit.contain));
    } else {
      // 3D Model
      return kIsWeb ? _buildWeb3DModel() : _buildMobileVehicle();
    }
  }

  // Web: Sketchfab 3D Model
  Widget _buildWeb3DModel() {
    return HtmlElementView(viewType: _viewId);
  }

  // Mobile: 3D GLB Model using model_viewer_plus
  Widget _buildMobileVehicle() {
    const String orbit = '90deg 55deg 3.5m';

    return SlideTransition(
      position: _dropAnimation,
      child: ModelViewer(
        key: const ValueKey('model-viewer'),
        src: 'assets/models/delivery_electric_scooter.glb',
        alt: 'Electric Delivery Scooter',
        ar: false,
        autoRotate: true,
        autoRotateDelay: 2000,
        rotationPerSecond: '30deg',
        cameraControls: true,
        cameraOrbit: orbit,
        backgroundColor: Colors.transparent,
        disableZoom: true,
        shadowIntensity: 0.5,
        exposure: 1.2, // Slightly higher for light mode
      ),
    );
  }

  Widget _buildPageContent(OnboardingPage page) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Title
              Text(
                page.title,
                style: AppTextStyles.h2.copyWith(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w900,
                  fontSize: 30,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 16),

              // Description
              Text(
                page.description,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.textGrey,
                  height: 1.6,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIndicator(int index) {
    final isActive = index == _currentPage;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      height: 8,
      width: isActive ? 32 : 8,
      decoration: BoxDecoration(
        color: isActive
            ? _pages[_currentPage].color
            : AppColors.textMuted.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  Widget _buildNextButton() {
    final accentColor = _pages[_currentPage].color;
    return GestureDetector(
      onTap: () {
        if (_currentPage == _pages.length - 1) {
          _completeOnboarding();
        } else {
          _pageController.nextPage(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
          );
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 32),
        decoration: BoxDecoration(
          color: accentColor,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: 0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _currentPage == _pages.length - 1 ? 'GET STARTED' : 'NEXT',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.arrow_forward_rounded,
              color: Colors.white,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// Background spotlight painter
class BackgroundGlowPainter extends CustomPainter {
  final Color color;
  final double opacity;

  BackgroundGlowPainter({required this.color, required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    var paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withOpacity(opacity), color.withOpacity(0.0)],
        stops: const [0.0, 0.7],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    // Top spotlight
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.3),
      size.width * 0.8,
      paint,
    );

    // Bottom spotlight
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.8),
      size.width * 1.0,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant BackgroundGlowPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

enum VehicleType { scooter, car, bike }

class OnboardingPage {
  final String title;
  final String description;
  final Color color;
  final VehicleType vehicleType;
  final double rotation;
  final String? videoAsset;
  final String? imageAsset;

  OnboardingPage({
    required this.title,
    required this.description,
    required this.color,
    required this.vehicleType,
    required this.rotation,
    this.videoAsset,
    this.imageAsset,
  });
}
