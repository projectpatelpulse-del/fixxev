import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:fixxev/widgets/custom_app_bar.dart';
import 'package:fixxev/widgets/footer_widget.dart';
import 'package:fixxev/widgets/buttons/primary_button.dart';
import 'package:fixxev/core/providers/cart_provider.dart';
import 'package:fixxev/core/providers/recently_viewed_provider.dart';
import 'package:fixxev/core/services/api_service.dart';
import 'package:fixxev/screens/products/widgets/cart_widgets.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

class ProductDetailScreen extends StatefulWidget {
  final dynamic product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ApiService _apiService = ApiService();
  List<dynamic> _topRatedProducts = [];
  bool _isLoadingTopRated = true;
  List<dynamic> _relatedProducts = [];
  bool _isLoadingRelated = true;

  @override
  void initState() {
    super.initState();
    _loadTopRated();
    _loadRelated();
    // Use addPostFrameCallback to add to recently viewed after current build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<RecentlyViewedProvider>(
        context,
        listen: false,
      ).addProduct(widget.product);
    });
  }

  Future<void> _loadTopRated() async {
    try {
      final prods = await _apiService.getTopRatedProducts();
      if (mounted) {
        setState(() {
          _topRatedProducts = prods;
          _isLoadingTopRated = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingTopRated = false);
    }
  }

  Future<void> _loadRelated() async {
    try {
      final p = widget.product;
      // Fetch products from same category
      final prods = await _apiService.getNewProducts(
        categoryId: p['categoryId'],
        limit: 10,
      );
      if (mounted) {
        setState(() {
          // Filter out the current product from related list
          _relatedProducts = prods
              .where((item) => item['_id'] != p['_id'])
              .toList();
          _isLoadingRelated = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingRelated = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.backgroundLight,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 120),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 24 : 80,
                    vertical: 40,
                  ),
                  child: isMobile
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildProductImage(p['image']),
                            const SizedBox(height: 32),
                            _buildProductInfo(context, p),
                          ],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 1,
                              child: _buildProductImage(p['image']),
                            ),
                            const SizedBox(width: 80),
                            Expanded(
                              flex: 1,
                              child: _buildProductInfo(context, p),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 80),
                _buildRecentlyViewedSection(),
                const SizedBox(height: 60),
                _buildTopRatedSection(),
                const SizedBox(height: 60),
                _buildRelatedSection(),
                const SizedBox(height: 80),
                const FooterWidget(),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: CustomAppBar(
              onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: isMobile ? _buildMobileBottomCart() : null,
    );
  }

  Widget _buildMobileBottomCart() {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        if (cart.itemCount == 0) return const SizedBox.shrink();

        return InkWell(
          onTap: () => _showMobileCart(),
          child: Container(
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.electricBlue,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                const Icon(Icons.shopping_cart, color: Colors.white),
                const SizedBox(width: 12),
                Text(
                  '${cart.itemCount} Item${cart.itemCount > 1 ? 's' : ''} in Cart',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 14,
                  color: Colors.white70,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showMobileCart() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 16),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text('YOUR CART', style: AppTextStyles.heading2),
            ),
            const Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [SizedBox(height: 300, child: CartListWidget())],
                ),
              ),
            ),
            const CartSummaryWidget(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage(String? imageUrl) {
    return Center(
      child: Container(
        height: 350,
        constraints: const BoxConstraints(maxWidth: 400),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: ApiService.getImageUrl(imageUrl).isEmpty
                  ? const Center(
                      child: Icon(
                        Icons.inventory_2_outlined,
                        size: 80,
                        color: AppColors.textMuted,
                      ),
                    )
                  : Image.network(
                      ApiService.getImageUrl(imageUrl),
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(
                          Icons.shopping_bag_outlined,
                          size: 80,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductInfo(BuildContext context, dynamic p) {
    final cart = Provider.of<CartProvider>(context, listen: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          p['categoryName']?.toUpperCase() ?? 'PRODUCT',
          style: AppTextStyles.sectionLabel.copyWith(
            color: AppColors.accentBlue,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          p['name'] ?? '',
          style: AppTextStyles.heroTitle.copyWith(
            fontSize: 40,
            color: AppColors.textDark,
          ),
        ),
        if (p['subtitle'] != null && p['subtitle'].isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            p['subtitle'],
            style: AppTextStyles.bodyLarge.copyWith(color: AppColors.textMuted),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          '₹${(p['price'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: Color(0xFF2E7D32),
          ),
        ),
        if ((p['minOrderQuantity'] ?? 1) > 1) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Text(
              'Minimum Order: ${p['minOrderQuantity']} items',
              style: TextStyle(
                color: Colors.orange.shade800,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: p['status'] == 'In Stock'
                ? AppColors.accentTeal.withOpacity(0.1)
                : Colors.red.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            p['status'] ?? 'Contact for Availability',
            style: TextStyle(
              color: p['status'] == 'In Stock'
                  ? AppColors.accentTeal
                  : Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 40),
        if (p['description'] != null && p['description'].isNotEmpty) ...[
          Text('Description', style: AppTextStyles.heading3),
          const SizedBox(height: 12),
          Text(
            p['description'],
            style: AppTextStyles.bodyMedium.copyWith(height: 1.6),
          ),
          const SizedBox(height: 40),
        ],
        Row(
          children: [
            Expanded(
              child: PrimaryButton(
                text: 'ADD TO CART',
                onPressed: () {
                  cart.addItem(
                    p['_id'],
                    p['name'],
                    (p['price'] as num).toDouble(),
                    ApiService.getImageUrl(p['image']),
                    minOrderQuantity: p['minOrderQuantity'] ?? 1,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${p['name']} added to cart!'),
                      backgroundColor: AppColors.electricBlue,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: Icons.add_shopping_cart,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecentlyViewedSection() {
    return Consumer<RecentlyViewedProvider>(
      builder: (context, provider, _) {
        final recent = provider.recentProducts
            .where((item) => item['_id'] != widget.product['_id'])
            .toList();

        if (recent.isEmpty) return const SizedBox.shrink();

        return _buildProductCarousel('Recently Viewed Spare Parts', recent);
      },
    );
  }

  Widget _buildTopRatedSection() {
    if (_isLoadingTopRated)
      return const Center(child: CircularProgressIndicator());
    final topRated = _topRatedProducts
        .where((item) => item['_id'] != widget.product['_id'])
        .toList();
    if (topRated.isEmpty) return const SizedBox.shrink();

    return _buildProductCarousel('Top Rated Spare Parts', topRated);
  }

  Widget _buildRelatedSection() {
    if (_isLoadingRelated)
      return const Center(child: CircularProgressIndicator());
    if (_relatedProducts.isEmpty) return const SizedBox.shrink();

    return _buildProductCarousel('Related Spare Parts', _relatedProducts);
  }

  Widget _buildProductCarousel(String title, List<dynamic> products) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.of(context).size.width < 768 ? 24 : 80,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.heading2),
          const SizedBox(height: 32),
          SizedBox(
            height: 320,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: products.length,
              itemBuilder: (context, index) {
                final p = products[index];
                return _buildSmallProductCard(p);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallProductCard(dynamic p) {
    return Container(
      width: 220,
      margin: const EdgeInsets.only(right: 20),
      child: InkWell(
        onTap: () {
          // Push replacement to navigate to new product detail
          context.pushReplacement('/product-detail', extra: p);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.network(
                  ApiService.getImageUrl(p['image']),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              p['name'] ?? '',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              '₹${(p['price'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2E7D32),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
