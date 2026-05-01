import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:fixxev/widgets/custom_app_bar.dart';
import 'package:fixxev/widgets/footer_widget.dart';
import 'package:fixxev/widgets/buttons/primary_button.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:fixxev/core/services/api_service.dart';

class BlogScreen extends StatefulWidget {
  const BlogScreen({super.key});

  @override
  State<BlogScreen> createState() => _BlogScreenState();
}

class _BlogScreenState extends State<BlogScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<dynamic>> _blogsFuture;
  late Future<Map<String, dynamic>> _pageContentFuture;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _blogsFuture = _apiService.getBlogs();
    _pageContentFuture = _apiService.getPageContent('blog');
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return Scaffold(
      key: _scaffoldKey,
      drawer: const MobileDrawer(),
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          FutureBuilder<List<dynamic>>(
            future: Future.wait([_blogsFuture, _pageContentFuture]),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }

              final blogPosts = snapshot.data![0] as List<dynamic>;
              final content = snapshot.data![1] as Map<String, dynamic>;

              return SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 60), // Reduced from 80
                    _buildBlogHero(context, isMobile, content),
                    const SizedBox(height: 40), // Reduced from 80
                    _buildBlogGrid(context, isMobile, blogPosts),
                    const FooterWidget(),
                  ],
                ),
              );
            },
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: CustomAppBar(
              onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
              onContactPressed: () {},
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlogHero(
    BuildContext context,
    bool isMobile,
    Map<String, dynamic> content,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 24 : 80,
        vertical: 40, // Reduced from 80
      ),
      color: AppColors.backgroundLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20), // Reduced from 40
          Text(
            content['title'] ?? 'Insights & News',
            style: AppTextStyles.heroTitle.copyWith(
              fontSize: isMobile ? 40 : 64,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: 80,
            height: 6,
            decoration: BoxDecoration(
              gradient: AppColors.redGradient,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            content['subtitle'] ??
                'Stay updated with the latest in EV infrastructure, company milestones, and the future of Indian mobility.',
            style: AppTextStyles.bodyLarge.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildBlogGrid(
    BuildContext context,
    bool isMobile,
    List<dynamic> blogPosts,
  ) {
    if (blogPosts.isEmpty) {
      return const Center(child: Text('No blog posts found.'));
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 24 : 80),
      child: isMobile
          ? Column(
              children: blogPosts
                  .map((post) => _buildBlogCard(_mapToMap(post)))
                  .toList(),
            )
          : GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 40,
                mainAxisSpacing: 60,
                childAspectRatio: 0.65, // Reduced from 0.8 to fix overflow
              ),
              itemCount: blogPosts.length,
              itemBuilder: (context, index) {
                return _buildBlogCard(_mapToMap(blogPosts[index]));
              },
            ),
    );
  }

  Map<String, String> _mapToMap(dynamic post) {
    return {
      'title': post['title']?.toString() ?? '',
      'date': post['date']?.toString() ?? '',
      'category': post['category']?.toString() ?? '',
      'image': post['image']?.toString() ?? '',
      'excerpt': post['excerpt']?.toString() ?? '',
      'externalUrl': post['externalUrl']?.toString() ?? '',
    };
  }

  Widget _buildBlogCard(Map<String, String> post) {
    return _HoverBlogCard(post: post, onTap: () => _handleBlogNavigation(post));
  }

  Future<void> _handleBlogNavigation(Map<String, String> post) async {
    final url = post['externalUrl']!;
    if (url.isNotEmpty) {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not launch original article.')),
          );
        }
      }
    } else {
      if (mounted) {
        context.go('/blog-detail', extra: post);
      }
    }
  }
}

class _HoverBlogCard extends StatefulWidget {
  final Map<String, String> post;
  final VoidCallback onTap;

  const _HoverBlogCard({required this.post, required this.onTap});

  @override
  State<_HoverBlogCard> createState() => _HoverBlogCardState();
}

class _HoverBlogCardState extends State<_HoverBlogCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          transform: Matrix4.identity()..translate(0.0, _isHovered ? -12.0 : 0.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image Container with floating tag
              Stack(
                children: [
                  Container(
                    height: 220,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: _isHovered 
                              ? AppColors.primaryNavy.withOpacity(0.2)
                              : Colors.black.withOpacity(0.08),
                          blurRadius: _isHovered ? 30 : 20,
                          offset: Offset(0, _isHovered ? 15 : 10),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.network(
                      widget.post['image']!,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: AppColors.backgroundLight,
                        child: const Icon(Icons.article_outlined, size: 48, color: AppColors.textMuted),
                      ),
                    ),
                  ),
                  // Floating Category Tag
                  Positioned(
                    top: 16,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Text(
                        widget.post['category']!.toUpperCase(),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              // Meta Info (Date)
              Row(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textGrey.withOpacity(0.7)),
                  const SizedBox(width: 8),
                  Text(
                    widget.post['date']!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textGrey.withOpacity(0.8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Title
              Text(
                widget.post['title']!,
                style: AppTextStyles.sectionTitle.copyWith(
                  fontSize: 20,
                  height: 1.3,
                  color: _isHovered ? AppColors.accentBlue : AppColors.primaryNavy,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              // Excerpt
              Text(
                widget.post['excerpt']!,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textGrey,
                  height: 1.6,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 16),
              // Modern Read More Link
              Row(
                children: [
                  Text(
                    widget.post['externalUrl']!.isNotEmpty ? 'READ ARTICLE' : 'READ STORY',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primaryNavy,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(width: 4),
                  AnimatedPadding(
                    duration: const Duration(milliseconds: 200),
                    padding: EdgeInsets.only(left: _isHovered ? 8.0 : 4.0),
                    child: const Icon(Icons.arrow_forward_rounded, color: AppColors.primaryNavy, size: 16),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
