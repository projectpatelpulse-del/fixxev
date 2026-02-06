import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:fixxev/widgets/custom_app_bar.dart';
import 'package:fixxev/widgets/footer_widget.dart';
import 'package:fixxev/widgets/buttons/primary_button.dart';
import 'package:fixxev/core/providers/cart_provider.dart';
import 'package:provider/provider.dart';

class ProductDetailScreen extends StatefulWidget {
  final dynamic product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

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
    );
  }

  Widget _buildProductImage(String? imageUrl) {
    return Container(
      height: 500,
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
            child: Image.network(
              imageUrl ?? '',
              fit: BoxFit.cover,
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
        const SizedBox(height: 24),
        Row(
          children: [
            Text(
              '₹${p['price']}',
              style: AppTextStyles.sectionTitle.copyWith(
                fontSize: 32,
                color: AppColors.electricBlue,
              ),
            ),
            if (p['mrp'] != null && p['mrp'] > p['price']) ...[
              const SizedBox(width: 16),
              Text(
                '₹${p['mrp']}',
                style: AppTextStyles.bodyMedium.copyWith(
                  decoration: TextDecoration.lineThrough,
                  fontSize: 20,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 32),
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
                    p['image'] ?? '',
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
}
