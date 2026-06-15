// // import 'package:flutter/material.dart';
// // import 'package:go_router/go_router.dart';
// // import '../../widgets/custom_app_bar.dart';
// // import '../../widgets/footer_widget.dart';
// // import '../home/sections/services_section.dart';
// // import '../../widgets/floating_connect_buttons.dart';
// // import '../../core/theme/app_colors.dart';
// // import '../../core/theme/app_text_styles.dart';
// // import '../../widgets/subpage_hero.dart';
// // import '../../widgets/section_header.dart';
// // import '../../widgets/buttons/primary_button.dart';

// // import 'package:fixxev/core/services/api_service.dart';

// // class ServicesPage extends StatefulWidget {
// //   const ServicesPage({super.key});

// //   @override
// //   State<ServicesPage> createState() => _ServicesPageState();
// // }

// // class _ServicesPageState extends State<ServicesPage> {
// //   final ScrollController _scrollController = ScrollController();
// //   final ApiService _apiService = ApiService();
// //   late Future<List<dynamic>> _combinedFuture;
// //   bool _isScrolled = false;
// //   final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

// //   @override
// //   void initState() {
// //     super.initState();
// //     _scrollController.addListener(_onScroll);
// //     _combinedFuture = Future.wait([
// //       _apiService.getServices(),
// //       _apiService.getPageContent('services'),
// //     ]);
// //   }

// //   void _onScroll() {
// //     final isScrolled = _scrollController.offset > 50;
// //     if (isScrolled != _isScrolled) {
// //       setState(() {
// //         _isScrolled = isScrolled;
// //       });
// //     }
// //   }

// //   @override
// //   void dispose() {
// //     _scrollController.dispose();
// //     super.dispose();
// //   }

// //   @override
// //   Widget build(BuildContext context) {
// //     return Scaffold(
// //       key: _scaffoldKey,
// //       drawer: const MobileDrawer(),
// //       extendBodyBehindAppBar: true,
// //       body: Stack(
// //         children: [
// //           FutureBuilder<List<dynamic>>(
// //             future: _combinedFuture,
// //             builder: (context, snapshot) {
// //               if (snapshot.connectionState == ConnectionState.waiting) {
// //                 return const Center(child: CircularProgressIndicator());
// //               }
// //               if (snapshot.hasError) {
// //                 return Center(child: Text('Error: ${snapshot.error}'));
// //               }

// //               final results = snapshot.data!;
// //               final allServices = results[0] as List<dynamic>;
// //               final content = results[1] as Map<String, dynamic>;

// //               final services = allServices.where((s) => s['status'] == 'Active').toList();

// //               final contentBlocks = content['serviceBlocks'] as List?;
// //               final hasContentBlocks = contentBlocks != null && contentBlocks.isNotEmpty;

// //               return SingleChildScrollView(
// //                 controller: _scrollController,
// //                 child: Column(
// //                   children: [
// //                     // 1. LIGHT HERO
// //                     _ServiceHeroLight(
// //                       title: content['heroTitle'] ?? 'Advanced Multi-Brand\nEV Solutions',
// //                       tagline: content['heroTagline'] ?? 'SERVICE EXCELLENCE',
// //                       imageUrl: content['heroImage'] ?? 'https://images.unsplash.com/photo-1593941707882-a5bba14938c7',
// //                       buttonText: content['heroBtnText'] ?? 'CONTACT US',
// //                       isRed: content['heroIsRed'] ?? false,
// //                     ),

// //                     if (!hasContentBlocks)
// //                       const Padding(
// //                         padding: EdgeInsets.all(100),
// //                         child: Text('No services available at the moment.'),
// //                       )
// //                     else
// //                       ...List.generate(contentBlocks.length, (index) {
// //                         final service = contentBlocks[index];
// //                         final adminImage = service['imageUrl'];
// //                         final sTitle = (service['title'] ?? '').toString();
                        
// //                         // Prioritize admin-uploaded image; fallback to local assets
// //                          String imgUrl;
// //                         if (adminImage != null && adminImage.toString().isNotEmpty) {
// //                           imgUrl = adminImage; // Admin image takes priority
// //                         } else if (sTitle.toLowerCase().contains('battery')) {
// //                           imgUrl = 'assets/images/service_battery.png';
// //                         } else if (sTitle.toLowerCase().contains('roadside') || sTitle.toLowerCase().contains('assistance')) {
// //                           imgUrl = 'assets/images/service_roadside.png';
// //                         } else if (sTitle.toLowerCase().contains('maintenance') || sTitle.toLowerCase().contains('periodic')) {
// //                           imgUrl = 'assets/images/service_maintenance_new.png';
// //                         } else if (sTitle.toLowerCase().contains('motor') || sTitle.toLowerCase().contains('repair')) {
// //                           imgUrl = 'assets/images/service_motor_repair.png';
// //                         } else if (sTitle.toLowerCase().contains('diagnostics')) {
// //                           imgUrl = 'assets/images/service_diagnostics.png';
// //                         } else if (sTitle.toLowerCase().contains('warranty')) {
// //                           imgUrl = 'assets/images/service_warranty.png';
// //                         } else {
// //                           imgUrl = _getServiceImage(index);
// //                         }

// //                         return _ZigZagServiceBlock(
// //                           image: imgUrl,
// //                           title: service['title'] ?? '',
// //                           label: service['label'] ?? '// SERVICE',
// //                           description: service['description'] ?? '',
// //                           items: (service['items'] as List?)?.cast<String>() ?? ['Professional Service', 'Certified Experts', 'Quality Parts'],
// //                           isReversed: index % 2 != 0,
// //                         );
// //                       }),

// //                     // 8. WHY CHOOSE FIXXEV
// //                     _WhyChooseServiceSection(
// //                       title: content['whyChooseTitle'] ?? 'Why Choose FIXXEV?',
// //                       label: content['whyChooseLabel'] ?? '// THE ADVANTAGE',
// //                       points: (content['whyChoosePoints'] as List?)?.cast<String>() ?? [
// //                         'Specialized for 2W, L3 and L5 Multi-brand electric vehicles.',
// //                         'High-end diagnostics for CAN Bus and LIN protocols.',
// //                         'ISO-certified workshops ensuring dust-free environments.',
// //                         'National network of 100+ stores for cross-city warranty support.',
// //                       ],
// //                     ),

// //                     // 9. CTA SECTION
// //                     _ServiceCTASection(
// //                       title: content['ctaTitle'] ?? 'Optimize Your EV’s Performance\nWith Precision Engineering',
// //                       buttonText: content['ctaBtnText'] ?? 'BOOK AN APPOINTMENT',
// //                       isRed: content['ctaIsRed'] ?? false,
// //                     ),

// //                     const FooterWidget(),
// //                   ],
// //                 ),
// //               );
// //             },
// //           ),
          
// //           Positioned(
// //             top: 0,
// //             left: 0,
// //             right: 0,
// //             child: CustomAppBar(
// //               onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
// //               onContactPressed: () {},
// //             ),
// //           ),
          
// //           FloatingConnectButtons(scrollController: _scrollController),
// //         ],
// //       ),
// //     );
// //   }

// //   String _getServiceImage(int index) {
// //     final images = [
// //       'https://images.unsplash.com/photo-1486312338219-ce68d2c6f44d',
// //       'https://images.unsplash.com/photo-1581091226825-a6a2a5aee158',
// //       'https://images.unsplash.com/photo-1497366216548-37526070297c',
// //       'https://images.unsplash.com/photo-1593941707882-a5bba14938c7',
// //       'https://images.unsplash.com/photo-1581091226825-a6a2a5aee158',
// //       'https://images.unsplash.com/photo-1497366216548-37526070297c',
// //     ];
// //     return images[index % images.length];
// //   }
// // }


// // class _ZigZagServiceBlock extends StatelessWidget {
// //   final String image;
// //   final String title;
// //   final String label;
// //   final String description;
// //   final List<String> items;
// //   final bool isReversed;

// //   const _ZigZagServiceBlock({
// //     required this.image,
// //     required this.title,
// //     required this.label,
// //     required this.description,
// //     required this.items,
// //     required this.isReversed,
// //   });

// //   @override
// //   Widget build(BuildContext context) {
// //     final screenWidth = MediaQuery.of(context).size.width;
// //     final isMobile = screenWidth < 900;

// //     final imageWidget = Container(
// //       height: isMobile ? 300 : 500,
// //       width: double.infinity,
// //       decoration: BoxDecoration(
// //         color: AppColors.backgroundDark,
// //         borderRadius: BorderRadius.circular(24),
// //         image: DecorationImage(
// //           image: image.startsWith('http') ? NetworkImage(image) : AssetImage(image) as ImageProvider,
// //           fit: BoxFit.cover
// //         ),
// //         boxShadow: [
// //           BoxShadow(
// //             color: Colors.black.withAlpha(20),
// //             blurRadius: 40,
// //             offset: const Offset(0, 20),
// //           ),
// //         ],
// //       ),
// //     );

// //     final contentWidget = Column(
// //       crossAxisAlignment: CrossAxisAlignment.start,
// //       mainAxisAlignment: MainAxisAlignment.center,
// //       children: [
// //         Text(
// //           label,
// //           style: AppTextStyles.sectionLabel.copyWith(
// //             color: label.toLowerCase().contains('service') ? AppColors.accentBlue : AppColors.accentRed, 
// //             letterSpacing: 2
// //           ),
// //         ),
// //         const SizedBox(height: 16),
// //         Text(
// //           title,
// //           style: AppTextStyles.sectionTitle.copyWith(
// //             fontSize: isMobile ? 28 : 36,
// //             color: AppColors.primaryNavy,
// //           ),
// //         ),
// //         const SizedBox(height: 8),
// //         Container(width: 40, height: 3, color: label.toLowerCase().contains('service') ? AppColors.accentBlue : AppColors.accentRed),
// //         const SizedBox(height: 24),
// //         _buildRichText(description),
// //         const SizedBox(height: 32),
// //         ...items.map((item) => Padding(
// //           padding: const EdgeInsets.only(bottom: 12),
// //           child: Row(
// //             children: [
// //               const Icon(Icons.check_circle, color: AppColors.accentTeal, size: 20),
// //               const SizedBox(width: 12),
// //               Expanded(child: Text(item, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600))),
// //             ],
// //           ),
// //         )),
// //       ],
// //     );

// //     return Container(
// //       padding: EdgeInsets.symmetric(
// //         vertical: 80,
// //         horizontal: isMobile ? 20 : 80,
// //       ),
// //       color: isReversed ? Colors.white : AppColors.backgroundLight.withAlpha(50),
// //       child: Center(
// //         child: Container(
// //           constraints: const BoxConstraints(maxWidth: 1200),
// //           child: isMobile
// //               ? Column(
// //                   children: [
// //                     imageWidget,
// //                     const SizedBox(height: 40),
// //                     contentWidget,
// //                   ],
// //                 )
// //               : Row(
// //                   children: [
// //                     if (!isReversed) Expanded(child: imageWidget),
// //                     if (!isReversed) const SizedBox(width: 80),
// //                     Expanded(child: contentWidget),
// //                     if (isReversed) const SizedBox(width: 80),
// //                     if (isReversed) Expanded(child: imageWidget),
// //                   ],
// //                 ),
// //         ),
// //       ),
// //     );
// //   }

// //   Widget _buildRichText(String text) {
// //     List<TextSpan> spans = [];
// //     final parts = text.split('**');
// //     for (int i = 0; i < parts.length; i++) {
// //       if (i % 2 == 1) {
// //         spans.add(TextSpan(
// //           text: parts[i],
// //           style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
// //         ));
// //       } else {
// //         spans.add(TextSpan(text: parts[i]));
// //       }
// //     }
// //     return RichText(
// //       text: TextSpan(
// //         style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textGrey, height: 1.6, fontSize: 16),
// //         children: spans,
// //       ),
// //     );
// //   }
// // }

// // class _ServiceHeroLight extends StatelessWidget {
// //   final String title;
// //   final String tagline;
// //   final String imageUrl;
// //   final String buttonText;
// //   final bool isRed;

// //   const _ServiceHeroLight({
// //     required this.title, 
// //     required this.tagline, 
// //     required this.imageUrl,
// //     required this.buttonText,
// //     required this.isRed,
// //   });

// //   @override
// //   Widget build(BuildContext context) {
// //     final screenWidth = MediaQuery.of(context).size.width;
// //     final isMobile = screenWidth < 900;

// //     return Container(
// //       height: isMobile ? 500 : 550,
// //       width: double.infinity,
// //       color: Colors.white,
// //       child: Stack(
// //         children: [
// //           Row(
// //             children: [
// //               Expanded(
// //                 flex: 1,
// //                 child: Padding(
// //                   padding: EdgeInsets.only(left: isMobile ? 24 : 80, right: 40),
// //                   child: Column(
// //                     crossAxisAlignment: CrossAxisAlignment.start,
// //                     mainAxisAlignment: MainAxisAlignment.center,
// //                     children: [
// //                       const SizedBox(height: 60),
// //                       Text(
// //                         tagline.toUpperCase(),
// //                         style: AppTextStyles.sectionLabel.copyWith(
// //                           color: isRed ? Colors.redAccent : AppColors.accentBlue, 
// //                           letterSpacing: 4
// //                         ),
// //                       ),
// //                       const SizedBox(height: 20),
// //                       Text(
// //                         title,
// //                         style: AppTextStyles.sectionTitle.copyWith(
// //                           fontSize: isMobile ? 36 : 56,
// //                           color: AppColors.primaryNavy,
// //                           height: 1.1,
// //                         ),
// //                       ),
// //                       const SizedBox(height: 24),
// //                       Container(width: 80, height: 4, color: isRed ? Colors.redAccent : AppColors.accentBlue),
// //                       const SizedBox(height: 32),
// //                       PrimaryButton(
// //                         text: buttonText,
// //                         backgroundColor: isRed ? Colors.redAccent : null,
// //                         onPressed: () => context.push('/contact'),
// //                       ),
// //                     ],
// //                   ),
// //                 ),
// //               ),
// //               if (!isMobile)
// //                 Expanded(
// //                   flex: 1,
// //                   child: ClipPath(
// //                     clipper: _SlantedClipper(),
// //                     child: Image.network(imageUrl, fit: BoxFit.cover, height: double.infinity),
// //                   ),
// //                 ),
// //             ],
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }

// // class _SlantedClipper extends CustomClipper<Path> {
// //   @override
// //   Path getClip(Size size) {
// //     var path = Path();
// //     path.moveTo(size.width * 0.2, 0);
// //     path.lineTo(size.width, 0);
// //     path.lineTo(size.width, size.height);
// //     path.lineTo(0, size.height);
// //     path.close();
// //     return path;
// //   }
// //   @override
// //   bool shouldReclip(CustomClipper<Path> oldClipper) => false;
// // }

// // class _WhyChooseServiceSection extends StatelessWidget {
// //   final String title;
// //   final String label;
// //   final List<String> points;

// //   const _WhyChooseServiceSection({
// //     required this.title, 
// //     required this.label, 
// //     required this.points
// //   });

// //   @override
// //   Widget build(BuildContext context) {
// //     final isMobile = MediaQuery.of(context).size.width < 900;
// //     return Container(
// //       padding: const EdgeInsets.symmetric(vertical: 100, horizontal: 24),
// //       decoration: const BoxDecoration(
// //         color: AppColors.primaryNavy,
// //         image: DecorationImage(
// //           image: NetworkImage('https://images.unsplash.com/photo-1497366216548-37526070297c'),
// //           fit: BoxFit.cover,
// //           opacity: 0.1,
// //         ),
// //       ),
// //       child: Center(
// //         child: Container(
// //           constraints: const BoxConstraints(maxWidth: 1200),
// //           child: Column(
// //             crossAxisAlignment: CrossAxisAlignment.start,
// //             children: [
// //               SectionHeader(
// //                 title: title,
// //                 label: label,
// //                 isLight: true,
// //                 centered: false,
// //                 crossAxisAlignment: CrossAxisAlignment.start,
// //               ),
// //               const SizedBox(height: 40),
// //               Wrap(
// //                 spacing: 40,
// //                 runSpacing: 40,
// //                 children: points.map((p) => _WhyPoint(text: p)).toList(),
// //               ),
// //             ],
// //           ),
// //         ),
// //       ),
// //     );
// //   }
// // }

// // class _WhyPoint extends StatelessWidget {
// //   final String text;
// //   const _WhyPoint({required this.text});
// //   @override
// //   Widget build(BuildContext context) {
// //     final screenWidth = MediaQuery.of(context).size.width;
// //     final isMobile = screenWidth < 900;
    
// //     return SizedBox(
// //       width: isMobile ? screenWidth - 48 : 500,
// //       child: Row(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           const Icon(Icons.check_circle, color: AppColors.accentRed, size: 24),
// //           const SizedBox(width: 16),
// //           Expanded(
// //             child: Text(
// //               text,
// //               style: AppTextStyles.bodyMedium.copyWith(color: Colors.white.withAlpha(200), fontSize: 18, height: 1.4),
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }

// // class _ServiceCTASection extends StatelessWidget {
// //   final String title;
// //   final String buttonText;
// //   final bool isRed;

// //   const _ServiceCTASection({
// //     required this.title, 
// //     required this.buttonText,
// //     required this.isRed,
// //   });

// //   @override
// //   Widget build(BuildContext context) {
// //     return Container(
// //       padding: const EdgeInsets.symmetric(vertical: 100, horizontal: 24),
// //       color: isRed ? Colors.redAccent.withOpacity(0.9) : Colors.white,
// //       child: Column(
// //         children: [
// //           Text(
// //             title,
// //             textAlign: TextAlign.center,
// //             style: AppTextStyles.sectionTitle.copyWith(
// //               color: isRed ? Colors.white : AppColors.primaryNavy
// //             ),
// //           ),
// //           const SizedBox(height: 48),
// //           PrimaryButton(
// //             text: buttonText,
// //             backgroundColor: isRed ? Colors.white : null,
// //             onPressed: () => context.push('/contact'),
// //             icon: Icons.calendar_month,
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }




// import 'package:flutter/material.dart';
// import 'package:go_router/go_router.dart';
// import '../../widgets/custom_app_bar.dart';
// import '../../widgets/footer_widget.dart';
// import '../home/sections/services_section.dart';
// import '../../widgets/floating_connect_buttons.dart';
// import '../../core/theme/app_colors.dart';
// import '../../core/theme/app_text_styles.dart';
// import '../../widgets/subpage_hero.dart';
// import '../../widgets/section_header.dart';
// import '../../widgets/buttons/primary_button.dart';

// import 'package:fixxev/core/services/api_service.dart';

// // ─── Responsive Breakpoints ────────────────────────────────────────────────
// // mobile  : < 600
// // tablet  : 600 – 1024
// // desktop : > 1024

// class ServicesPage extends StatefulWidget {
//   const ServicesPage({super.key});

//   @override
//   State<ServicesPage> createState() => _ServicesPageState();
// }

// class _ServicesPageState extends State<ServicesPage> {
//   final ScrollController _scrollController = ScrollController();
//   final ApiService _apiService = ApiService();
//   late Future<List<dynamic>> _combinedFuture;
//   bool _isScrolled = false;
//   final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

//   @override
//   void initState() {
//     super.initState();
//     _scrollController.addListener(_onScroll);
//     _combinedFuture = Future.wait([
//       _apiService.getServices(),
//       _apiService.getPageContent('services'),
//     ]);
//   }

//   void _onScroll() {
//     final isScrolled = _scrollController.offset > 50;
//     if (isScrolled != _isScrolled) {
//       setState(() => _isScrolled = isScrolled);
//     }
//   }

//   @override
//   void dispose() {
//     _scrollController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       key: _scaffoldKey,
//       drawer: const MobileDrawer(),
//       extendBodyBehindAppBar: true,
//       body: Stack(
//         children: [
//           FutureBuilder<List<dynamic>>(
//             future: _combinedFuture,
//             builder: (context, snapshot) {
//               if (snapshot.connectionState == ConnectionState.waiting) {
//                 return const Center(child: CircularProgressIndicator());
//               }
//               if (snapshot.hasError) {
//                 return Center(child: Text('Error: ${snapshot.error}'));
//               }

//               final results = snapshot.data!;
//               final allServices = results[0] as List<dynamic>;
//               final content = results[1] as Map<String, dynamic>;

//               final services = allServices
//                   .where((s) => s['status'] == 'Active')
//                   .toList();

//               final contentBlocks = content['serviceBlocks'] as List?;
//               final hasContentBlocks =
//                   contentBlocks != null && contentBlocks.isNotEmpty;

//               return SingleChildScrollView(
//                 controller: _scrollController,
//                 child: Column(
//                   children: [
//                     // ── Hero ──────────────────────────────────────────────
//                     _ServiceHeroLight(
//                       title: content['heroTitle'] ??
//                           'Advanced Multi-Brand\nEV Solutions',
//                       tagline:
//                           content['heroTagline'] ?? 'SERVICE EXCELLENCE',
//                       imageUrl: content['heroImage'] ??
//                           'https://images.unsplash.com/photo-1593941707882-a5bba14938c7',
//                       buttonText: content['heroBtnText'] ?? 'CONTACT US',
//                       isRed: content['heroIsRed'] ?? false,
//                     ),

//                     if (!hasContentBlocks)
//                       const Padding(
//                         padding: EdgeInsets.all(100),
//                         child:
//                             Text('No services available at the moment.'),
//                       )
//                     else
//                       ...List.generate(contentBlocks.length, (index) {
//                         final service = contentBlocks[index];
//                         final adminImage = service['imageUrl'];
//                         final sTitle =
//                             (service['title'] ?? '').toString();

//                         String imgUrl;
//                         if (adminImage != null &&
//                             adminImage.toString().isNotEmpty) {
//                           imgUrl = adminImage;
//                         } else if (sTitle
//                             .toLowerCase()
//                             .contains('battery')) {
//                           imgUrl = 'assets/images/service_battery.png';
//                         } else if (sTitle.toLowerCase().contains(
//                                 'roadside') ||
//                             sTitle
//                                 .toLowerCase()
//                                 .contains('assistance')) {
//                           imgUrl =
//                               'assets/images/service_roadside.png';
//                         } else if (sTitle.toLowerCase().contains(
//                                 'maintenance') ||
//                             sTitle
//                                 .toLowerCase()
//                                 .contains('periodic')) {
//                           imgUrl =
//                               'assets/images/service_maintenance_new.png';
//                         } else if (sTitle
//                                 .toLowerCase()
//                                 .contains('motor') ||
//                             sTitle.toLowerCase().contains('repair')) {
//                           imgUrl =
//                               'assets/images/service_motor_repair.png';
//                         } else if (sTitle
//                             .toLowerCase()
//                             .contains('diagnostics')) {
//                           imgUrl =
//                               'assets/images/service_diagnostics.png';
//                         } else if (sTitle
//                             .toLowerCase()
//                             .contains('warranty')) {
//                           imgUrl =
//                               'assets/images/service_warranty.png';
//                         } else {
//                           imgUrl = _getServiceImage(index);
//                         }

//                         return _ZigZagServiceBlock(
//                           image: imgUrl,
//                           title: service['title'] ?? '',
//                           label: service['label'] ?? '// SERVICE',
//                           description: service['description'] ?? '',
//                           items: (service['items'] as List?)
//                                   ?.cast<String>() ??
//                               [
//                                 'Professional Service',
//                                 'Certified Experts',
//                                 'Quality Parts'
//                               ],
//                           isReversed: index % 2 != 0,
//                         );
//                       }),

//                     // ── Why Choose ────────────────────────────────────────
//                     _WhyChooseServiceSection(
//                       title: content['whyChooseTitle'] ??
//                           'Why Choose FIXXEV?',
//                       label: content['whyChooseLabel'] ??
//                           '// THE ADVANTAGE',
//                       points: (content['whyChoosePoints'] as List?)
//                               ?.cast<String>() ??
//                           [
//                             'Specialized for 2W, L3 and L5 Multi-brand electric vehicles.',
//                             'High-end diagnostics for CAN Bus and LIN protocols.',
//                             'ISO-certified workshops ensuring dust-free environments.',
//                             'National network of 100+ stores for cross-city warranty support.',
//                           ],
//                     ),

//                     // ── CTA ───────────────────────────────────────────────
//                     _ServiceCTASection(
//                       title: content['ctaTitle'] ??
//                           "Optimize Your EV's Performance\nWith Precision Engineering",
//                       buttonText: content['ctaBtnText'] ??
//                           'BOOK AN APPOINTMENT',
//                       isRed: content['ctaIsRed'] ?? false,
//                     ),

//                     const FooterWidget(),
//                   ],
//                 ),
//               );
//             },
//           ),

//           // ── App Bar overlay ─────────────────────────────────────────────
//           Positioned(
//             top: 0,
//             left: 0,
//             right: 0,
//             child: CustomAppBar(
//               onMenuPressed: () =>
//                   _scaffoldKey.currentState?.openDrawer(),
//               onContactPressed: () {},
//             ),
//           ),

//           FloatingConnectButtons(scrollController: _scrollController),
//         ],
//       ),
//     );
//   }

//   String _getServiceImage(int index) {
//     final images = [
//       'https://images.unsplash.com/photo-1486312338219-ce68d2c6f44d',
//       'https://images.unsplash.com/photo-1581091226825-a6a2a5aee158',
//       'https://images.unsplash.com/photo-1497366216548-37526070297c',
//       'https://images.unsplash.com/photo-1593941707882-a5bba14938c7',
//       'https://images.unsplash.com/photo-1581091226825-a6a2a5aee158',
//       'https://images.unsplash.com/photo-1497366216548-37526070297c',
//     ];
//     return images[index % images.length];
//   }
// }

// // ─── Responsive helpers ────────────────────────────────────────────────────

// double _hPad(double w) {
//   if (w < 600) return 20;
//   if (w < 1024) return 48;
//   return 80;
// }

// double _vPad(double w) {
//   if (w < 600) return 48;
//   if (w < 1024) return 64;
//   return 100;
// }

// // ─── ZigZag Service Block ──────────────────────────────────────────────────

// class _ZigZagServiceBlock extends StatelessWidget {
//   final String image;
//   final String title;
//   final String label;
//   final String description;
//   final List<String> items;
//   final bool isReversed;

//   const _ZigZagServiceBlock({
//     required this.image,
//     required this.title,
//     required this.label,
//     required this.description,
//     required this.items,
//     required this.isReversed,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final w = MediaQuery.of(context).size.width;
//     final isMobile = w < 600;
//     final isTablet = w >= 600 && w < 1024;
//     final isDesktop = w >= 1024;

//     // ── Image: never clips — uses aspect ratio to preserve full image ──
//     final imageWidget = ClipRRect(
//       borderRadius: BorderRadius.circular(isMobile ? 16 : 24),
//       child: AspectRatio(
//         aspectRatio: isMobile ? 4 / 3 : (isTablet ? 16 / 10 : 4 / 3),
//         child: image.startsWith('http')
//             ? Image.network(
//                 image,
//                 fit: BoxFit.cover,
//                 loadingBuilder: (ctx, child, progress) {
//                   if (progress == null) return child;
//                   return Container(
//                     color: AppColors.backgroundDark,
//                     child: Center(
//                       child: CircularProgressIndicator(
//                         value: progress.expectedTotalBytes != null
//                             ? progress.cumulativeBytesLoaded /
//                                 progress.expectedTotalBytes!
//                             : null,
//                       ),
//                     ),
//                   );
//                 },
//                 errorBuilder: (ctx, _, __) => Container(
//                   color: AppColors.backgroundDark,
//                   child: const Icon(Icons.image_not_supported,
//                       color: Colors.white38, size: 48),
//                 ),
//               )
//             : Image.asset(
//                 image,
//                 fit: BoxFit.cover,
//                 errorBuilder: (ctx, _, __) => Container(
//                   color: AppColors.backgroundDark,
//                   child: const Icon(Icons.image_not_supported,
//                       color: Colors.white38, size: 48),
//                 ),
//               ),
//       ),
//     );

//     final titleFontSize = isMobile ? 22.0 : (isTablet ? 28.0 : 36.0);

//     final contentWidget = Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Text(
//           label,
//           style: AppTextStyles.sectionLabel.copyWith(
//             color: label.toLowerCase().contains('service')
//                 ? AppColors.accentBlue
//                 : AppColors.accentRed,
//             letterSpacing: 2,
//           ),
//         ),
//         const SizedBox(height: 12),
//         Text(
//           title,
//           style: AppTextStyles.sectionTitle.copyWith(
//             fontSize: titleFontSize,
//             color: AppColors.primaryNavy,
//           ),
//         ),
//         const SizedBox(height: 8),
//         Container(
//           width: 40,
//           height: 3,
//           color: label.toLowerCase().contains('service')
//               ? AppColors.accentBlue
//               : AppColors.accentRed,
//         ),
//         const SizedBox(height: 20),
//         _buildRichText(description, isMobile),
//         const SizedBox(height: 24),
//         ...items.map(
//           (item) => Padding(
//             padding: const EdgeInsets.only(bottom: 10),
//             child: Row(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const Padding(
//                   padding: EdgeInsets.only(top: 2),
//                   child: Icon(Icons.check_circle,
//                       color: AppColors.accentTeal, size: 20),
//                 ),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   child: Text(
//                     item,
//                     style: AppTextStyles.bodyMedium
//                         .copyWith(fontWeight: FontWeight.w600),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ],
//     );

//     // Mobile & Tablet → stacked column
//     if (isMobile || isTablet) {
//       return Container(
//         padding: EdgeInsets.symmetric(
//           vertical: _vPad(w),
//           horizontal: _hPad(w),
//         ),
//         color: isReversed
//             ? Colors.white
//             : AppColors.backgroundLight.withAlpha(50),
//         child: Center(
//           child: ConstrainedBox(
//             constraints: const BoxConstraints(maxWidth: 1200),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 imageWidget,
//                 const SizedBox(height: 32),
//                 contentWidget,
//               ],
//             ),
//           ),
//         ),
//       );
//     }

//     // Desktop → side-by-side (zigzag)
//     return Container(
//       padding: EdgeInsets.symmetric(
//         vertical: _vPad(w),
//         horizontal: _hPad(w),
//       ),
//       color: isReversed
//           ? Colors.white
//           : AppColors.backgroundLight.withAlpha(50),
//       child: Center(
//         child: ConstrainedBox(
//           constraints: const BoxConstraints(maxWidth: 1200),
//           child: IntrinsicHeight(
//             child: Row(
//               crossAxisAlignment: CrossAxisAlignment.stretch,
//               children: [
//                 if (!isReversed) ...[
//                   Expanded(child: imageWidget),
//                   const SizedBox(width: 80),
//                   Expanded(
//                     child: Align(
//                       alignment: Alignment.centerLeft,
//                       child: contentWidget,
//                     ),
//                   ),
//                 ] else ...[
//                   Expanded(
//                     child: Align(
//                       alignment: Alignment.centerLeft,
//                       child: contentWidget,
//                     ),
//                   ),
//                   const SizedBox(width: 80),
//                   Expanded(child: imageWidget),
//                 ],
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildRichText(String text, bool isMobile) {
//     final List<TextSpan> spans = [];
//     final parts = text.split('**');
//     for (int i = 0; i < parts.length; i++) {
//       if (i % 2 == 1) {
//         spans.add(TextSpan(
//           text: parts[i],
//           style: const TextStyle(
//               fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
//         ));
//       } else {
//         spans.add(TextSpan(text: parts[i]));
//       }
//     }
//     return RichText(
//       text: TextSpan(
//         style: AppTextStyles.bodyMedium.copyWith(
//           color: AppColors.textGrey,
//           height: 1.6,
//           fontSize: isMobile ? 14 : 16,
//         ),
//         children: spans,
//       ),
//     );
//   }
// }

// // ─── Hero ──────────────────────────────────────────────────────────────────

// class _ServiceHeroLight extends StatelessWidget {
//   final String title;
//   final String tagline;
//   final String imageUrl;
//   final String buttonText;
//   final bool isRed;

//   const _ServiceHeroLight({
//     required this.title,
//     required this.tagline,
//     required this.imageUrl,
//     required this.buttonText,
//     required this.isRed,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final w = MediaQuery.of(context).size.width;
//     final isMobile = w < 600;
//     final isTablet = w >= 600 && w < 1024;
//     final isDesktop = w >= 1024;

//     final accentColor = isRed ? Colors.redAccent : AppColors.accentBlue;

//     // ── Mobile: stacked with image below ──────────────────────────────
//     if (isMobile) {
//       return Column(
//         crossAxisAlignment: CrossAxisAlignment.stretch,
//         children: [
//           Container(
//             color: Colors.white,
//             padding: const EdgeInsets.fromLTRB(20, 100, 20, 40),
//             child: _HeroContent(
//               tagline: tagline,
//               title: title,
//               accentColor: accentColor,
//               buttonText: buttonText,
//               titleFontSize: 30,
//             ),
//           ),
//           // Full-width image, never clipped
//           AspectRatio(
//             aspectRatio: 16 / 9,
//             child: Image.network(
//               imageUrl,
//               fit: BoxFit.cover,
//               loadingBuilder: (ctx, child, progress) =>
//                   progress == null ? child : const _ImagePlaceholder(),
//               errorBuilder: (ctx, _, __) => const _ImagePlaceholder(),
//             ),
//           ),
//         ],
//       );
//     }

//     // ── Tablet: stacked with image below, wider content ───────────────
//     if (isTablet) {
//       return Column(
//         crossAxisAlignment: CrossAxisAlignment.stretch,
//         children: [
//           Container(
//             color: Colors.white,
//             padding: const EdgeInsets.fromLTRB(48, 100, 48, 48),
//             child: _HeroContent(
//               tagline: tagline,
//               title: title,
//               accentColor: accentColor,
//               buttonText: buttonText,
//               titleFontSize: 42,
//             ),
//           ),
//           AspectRatio(
//             aspectRatio: 16 / 7,
//             child: Image.network(
//               imageUrl,
//               fit: BoxFit.cover,
//               loadingBuilder: (ctx, child, progress) =>
//                   progress == null ? child : const _ImagePlaceholder(),
//               errorBuilder: (ctx, _, __) => const _ImagePlaceholder(),
//             ),
//           ),
//         ],
//       );
//     }

//     // ── Desktop: side-by-side with slanted image ───────────────────────
//     return SizedBox(
//       height: 580,
//       width: double.infinity,
//       child: ColoredBox(
//         color: Colors.white,
//         child: Row(
//           crossAxisAlignment: CrossAxisAlignment.stretch,
//           children: [
//             // Text side
//             Expanded(
//               child: Padding(
//                 padding: const EdgeInsets.only(left: 80, right: 40),
//                 child: _HeroContent(
//                   tagline: tagline,
//                   title: title,
//                   accentColor: accentColor,
//                   buttonText: buttonText,
//                   titleFontSize: 52,
//                 ),
//               ),
//             ),
//             // Image side — slanted clip, image never cropped vertically
//             Expanded(
//               child: ClipPath(
//                 clipper: _SlantedClipper(),
//                 child: Image.network(
//                   imageUrl,
//                   fit: BoxFit.cover,
//                   width: double.infinity,
//                   height: double.infinity,
//                   loadingBuilder: (ctx, child, progress) =>
//                       progress == null ? child : const _ImagePlaceholder(),
//                   errorBuilder: (ctx, _, __) => const _ImagePlaceholder(),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// class _HeroContent extends StatelessWidget {
//   final String tagline;
//   final String title;
//   final Color accentColor;
//   final String buttonText;
//   final double titleFontSize;

//   const _HeroContent({
//     required this.tagline,
//     required this.title,
//     required this.accentColor,
//     required this.buttonText,
//     required this.titleFontSize,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       mainAxisAlignment: MainAxisAlignment.center,
//       children: [
//         Text(
//           tagline.toUpperCase(),
//           style: AppTextStyles.sectionLabel
//               .copyWith(color: accentColor, letterSpacing: 4),
//         ),
//         const SizedBox(height: 16),
//         Text(
//           title,
//           style: AppTextStyles.sectionTitle.copyWith(
//             fontSize: titleFontSize,
//             color: AppColors.primaryNavy,
//             height: 1.15,
//           ),
//         ),
//         const SizedBox(height: 20),
//         Container(width: 80, height: 4, color: accentColor),
//         const SizedBox(height: 28),
//         PrimaryButton(
//           text: buttonText,
//           backgroundColor:
//               accentColor == Colors.redAccent ? Colors.redAccent : null,
//           onPressed: () => context.push('/contact'),
//         ),
//       ],
//     );
//   }
// }

// // ─── Slanted Clipper ───────────────────────────────────────────────────────

// class _SlantedClipper extends CustomClipper<Path> {
//   @override
//   Path getClip(Size size) {
//     return Path()
//       ..moveTo(size.width * 0.15, 0)
//       ..lineTo(size.width, 0)
//       ..lineTo(size.width, size.height)
//       ..lineTo(0, size.height)
//       ..close();
//   }

//   @override
//   bool shouldReclip(CustomClipper<Path> oldClipper) => false;
// }

// // ─── Image placeholder ─────────────────────────────────────────────────────

// class _ImagePlaceholder extends StatelessWidget {
//   const _ImagePlaceholder();

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       color: AppColors.backgroundDark,
//       child: const Center(
//         child: Icon(Icons.electric_car, color: Colors.white24, size: 64),
//       ),
//     );
//   }
// }

// // ─── Why Choose Section ────────────────────────────────────────────────────

// class _WhyChooseServiceSection extends StatelessWidget {
//   final String title;
//   final String label;
//   final List<String> points;

//   const _WhyChooseServiceSection({
//     required this.title,
//     required this.label,
//     required this.points,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final w = MediaQuery.of(context).size.width;
//     final isMobile = w < 600;

//     return Container(
//       width: double.infinity,
//       padding: EdgeInsets.symmetric(
//         vertical: _vPad(w),
//         horizontal: _hPad(w),
//       ),
//       decoration: const BoxDecoration(
//         color: AppColors.primaryNavy,
//         image: DecorationImage(
//           image: NetworkImage(
//               'https://images.unsplash.com/photo-1497366216548-37526070297c'),
//           fit: BoxFit.cover,
//           opacity: 0.1,
//         ),
//       ),
//       child: Center(
//         child: ConstrainedBox(
//           constraints: const BoxConstraints(maxWidth: 1200),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               SectionHeader(
//                 title: title,
//                 label: label,
//                 isLight: true,
//                 centered: false,
//                 crossAxisAlignment: CrossAxisAlignment.start,
//               ),
//               const SizedBox(height: 40),
//               // Responsive grid: 1 col mobile, 2 col tablet+
//               isMobile
//                   ? Column(
//                       children:
//                           points.map((p) => _WhyPoint(text: p)).toList(),
//                     )
//                   : Wrap(
//                       spacing: 40,
//                       runSpacing: 32,
//                       children: points
//                           .map((p) => _WhyPoint(text: p, screenWidth: w))
//                           .toList(),
//                     ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

// class _WhyPoint extends StatelessWidget {
//   final String text;
//   final double? screenWidth;

//   const _WhyPoint({required this.text, this.screenWidth});

//   @override
//   Widget build(BuildContext context) {
//     final w = screenWidth ?? MediaQuery.of(context).size.width;
//     final isMobile = w < 600;
//     final isTablet = w >= 600 && w < 1024;

//     // On tablet use full width minus padding; on desktop fixed ~500px columns
//     final double itemWidth = isMobile
//         ? double.infinity
//         : (isTablet ? (w - _hPad(w) * 2 - 40) / 2 : 500);

//     return SizedBox(
//       width: itemWidth,
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Padding(
//             padding: EdgeInsets.only(top: 2),
//             child: Icon(Icons.check_circle,
//                 color: AppColors.accentRed, size: 22),
//           ),
//           const SizedBox(width: 14),
//           Expanded(
//             child: Text(
//               text,
//               style: AppTextStyles.bodyMedium.copyWith(
//                 color: Colors.white.withAlpha(200),
//                 fontSize: isMobile ? 15 : 17,
//                 height: 1.5,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// // ─── CTA Section ──────────────────────────────────────────────────────────

// class _ServiceCTASection extends StatelessWidget {
//   final String title;
//   final String buttonText;
//   final bool isRed;

//   const _ServiceCTASection({
//     required this.title,
//     required this.buttonText,
//     required this.isRed,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final w = MediaQuery.of(context).size.width;
//     final isMobile = w < 600;

//     return Container(
//       width: double.infinity,
//       padding: EdgeInsets.symmetric(
//         vertical: _vPad(w),
//         horizontal: _hPad(w),
//       ),
//       color: isRed ? Colors.redAccent.withOpacity(0.9) : Colors.white,
//       child: Column(
//         children: [
//           Text(
//             title,
//             textAlign: TextAlign.center,
//             style: AppTextStyles.sectionTitle.copyWith(
//               fontSize: isMobile ? 22 : 32,
//               color: isRed ? Colors.white : AppColors.primaryNavy,
//             ),
//           ),
//           const SizedBox(height: 40),
//           PrimaryButton(
//             text: buttonText,
//             backgroundColor: isRed ? Colors.white : null,
//             onPressed: () => context.push('/contact'),
//             icon: Icons.calendar_month,
//           ),
//         ],
//       ),
//     );
//   }
// }