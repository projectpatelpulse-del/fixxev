import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:fixxev/widgets/custom_app_bar.dart';
import 'package:fixxev/widgets/buttons/primary_button.dart';
import 'package:fixxev/core/services/api_service.dart';
import 'package:fixxev/core/providers/cart_provider.dart';
import 'package:provider/provider.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final ApiService _apiService = ApiService();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final ScrollController _scrollController = ScrollController();
  List<dynamic> _categories = [];
  List<dynamic> _products = [];
  String? _selectedCategoryId;
  bool _isLoading = true;
  int _currentPage = 1;
  final int _limit = 12;
  bool _hasMore = true;
  bool _isFetchingMore = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _scrollController.addListener(_scrollListener);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isFetchingMore && _hasMore && !_isLoading) {
        _fetchMoreProducts();
      }
    }
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _currentPage = 1;
      _hasMore = true;
    });
    try {
      final cats = await _apiService.getCategories();
      final prods = await _apiService.getNewProducts(
        categoryId: _selectedCategoryId,
        page: _currentPage,
        limit: _limit,
      );
      setState(() {
        _categories = cats;
        _products = prods;
        if (prods.length < _limit) _hasMore = false;
      });
    } catch (e) {
      debugPrint('Error loading initial data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchMoreProducts() async {
    setState(() => _isFetchingMore = true);
    try {
      _currentPage++;
      final moreProds = await _apiService.getNewProducts(
        categoryId: _selectedCategoryId,
        page: _currentPage,
        limit: _limit,
      );
      setState(() {
        _products.addAll(moreProds);
        if (moreProds.length < _limit) _hasMore = false;
      });
    } catch (e) {
      debugPrint('Error fetching more products: $e');
      _currentPage--;
    } finally {
      setState(() => _isFetchingMore = false);
    }
  }

  Future<void> _filterByCategory(String? categoryId) async {
    setState(() {
      _selectedCategoryId = categoryId;
      _isLoading = true;
      _currentPage = 1;
      _hasMore = true;
    });
    try {
      final prods = await _apiService.getNewProducts(
        categoryId: categoryId,
        page: _currentPage,
        limit: _limit,
      );
      setState(() {
        _products = prods;
        if (prods.length < _limit) _hasMore = false;
      });
    } catch (e) {
      debugPrint('Error filtering products: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 1024; // Use 1024 for 3-column break

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.electricBlue.withOpacity(
        0.04,
      ), // Blue theme background
      body: Stack(
        children: [
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Row(
                  children: [
                    // 1. Left Sidebar (Categories)
                    if (!isMobile) _buildCategorySidebar(),

                    // 2. Center Content (Products)
                    Expanded(
                      child: Column(
                        children: [
                          const SizedBox(height: 100), // Space for App Bar
                          Expanded(
                            child: SingleChildScrollView(
                              controller: _scrollController,
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildHeaderSection(),
                                  const SizedBox(height: 32),
                                  _buildProductGrid(context),
                                  if (_isFetchingMore)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 32,
                                      ),
                                      child: Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    ),
                                  const SizedBox(height: 40),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 3. Right Sidebar (Cart)
                    if (!isMobile) _buildCartSidebar(),
                  ],
                ),

          // Floating App Bar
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
      // Mobile Drawer for Categories
      drawer: isMobile
          ? Drawer(child: _buildCategorySidebar(isDrawer: true))
          : null,
      // Mobile FAB for Cart
      floatingActionButton: isMobile
          ? FloatingActionButton(
              backgroundColor: AppColors.electricBlue,
              onPressed: () => _showMobileCart(),
              child: const Icon(Icons.shopping_cart, color: Colors.white),
            )
          : null,
    );
  }

  Widget _buildCategorySidebar({bool isDrawer = false}) {
    return Container(
      width: isDrawer ? null : 280,
      decoration: BoxDecoration(
        color: AppColors.electricBlue, // Solid blue background
        border: Border(right: BorderSide(color: Colors.white.withOpacity(0.1))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDrawer) const SizedBox(height: 60), // Space for Mobile
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              'CATEGORIES',
              style: AppTextStyles.heading3.copyWith(color: Colors.white),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                _buildCategoryItem(null, 'All Products', icon: 'grid_view'),
                ..._categories.map(
                  (cat) => _buildCategoryItem(
                    cat['_id'],
                    cat['name'],
                    icon: cat['icon'],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryItem(String? id, String name, {String? icon}) {
    final isSelected = _selectedCategoryId == id;
    return InkWell(
      onTap: () => _filterByCategory(id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: isSelected ? Colors.white : Colors.transparent,
              width: 4,
            ),
          ),
          color: isSelected ? Colors.white.withOpacity(0.15) : null,
        ),
        child: Row(
          children: [
            Icon(_getIconData(icon), size: 20, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: Colors.white,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIconData(String? iconName) {
    switch (iconName) {
      case 'grid_view':
        return Icons.grid_view_rounded;
      case 'motor':
      case 'hvac':
        return Icons.settings_input_component;
      case 'battery_charging_full':
        return Icons.battery_charging_full;
      case 'bolt':
        return Icons.bolt;
      case 'memory':
        return Icons.memory;
      case 'speed':
        return Icons.speed;
      case 'lock':
        return Icons.lock;
      case 'lightbulb':
        return Icons.lightbulb_outline;
      case 'build':
        return Icons.build_circle_outlined;
      case 'electrical_services':
        return Icons.electrical_services;
      case 'directions_car':
        return Icons.electric_car_outlined;
      case 'settings_input_component':
        return Icons.settings_suggest_outlined;
      case 'horizontal_split':
        return Icons.view_headline;
      default:
        return Icons.category_outlined;
    }
  }

  Widget _buildCartSidebar() {
    return Container(
      width: 320,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          left: BorderSide(color: AppColors.electricBlue.withOpacity(0.1)),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 100),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              children: [
                const Icon(
                  Icons.shopping_cart_outlined,
                  color: AppColors.electricBlue,
                ),
                const SizedBox(width: 12),
                Text('YOUR CART', style: AppTextStyles.heading3),
              ],
            ),
          ),
          const Expanded(child: CartListWidget()),
          const CartSummaryWidget(),
        ],
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'EXPLORE OUR INVENTORY',
          style: AppTextStyles.sectionLabel.copyWith(
            color: AppColors.accentBlue,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _selectedCategoryId == null
              ? 'All Products'
              : _categories.firstWhere(
                  (c) => c['_id'] == _selectedCategoryId,
                  orElse: () => {'name': 'Products'},
                )['name'],
          style: AppTextStyles.heroTitle.copyWith(
            fontSize: 48,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }

  Widget _buildProductGrid(BuildContext context) {
    if (_products.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 100),
          child: Text('No products found in this category.'),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = 2;
        if (constraints.maxWidth > 1100)
          crossAxisCount = 5;
        else if (constraints.maxWidth > 850)
          crossAxisCount = 4;
        else if (constraints.maxWidth > 650)
          crossAxisCount = 3;
        if (constraints.maxWidth < 600) crossAxisCount = 1;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: 0.75,
            crossAxisSpacing: 20,
            mainAxisSpacing: 20,
          ),
          itemCount: _products.length,
          itemBuilder: (context, index) {
            final p = _products[index];
            return _buildProductCard(context, p);
          },
        );
      },
    );
  }

  Widget _buildProductCard(BuildContext context, dynamic p) {
    final cart = Provider.of<CartProvider>(context, listen: false);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Image.network(
              p['image'] ?? '',
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Center(
                child: Icon(
                  Icons.shopping_bag_outlined,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p['name'] ?? '',
                  style: AppTextStyles.bodyLarge.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  text: 'ADD TO CART',
                  height: 38,
                  fontSize: 11,
                  onPressed: () {
                    cart.addItem(
                      p['_id'],
                      p['name'],
                      (p['price'] as num).toDouble(),
                      p['image'] ?? '',
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${p['name']} added!'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                  icon: Icons.add_shopping_cart,
                ),
              ],
            ),
          ),
        ],
      ),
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
            const Expanded(child: CartListWidget()),
            const CartSummaryWidget(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class CartListWidget extends StatelessWidget {
  const CartListWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    final items = cart.items.values.toList();

    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_cart_outlined,
              size: 64,
              color: AppColors.textMuted.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text('Your cart is empty', style: AppTextStyles.bodyMedium),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  item.image,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '₹${item.price} x ${item.quantity}',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: () => cart.removeSingleItem(item.id),
                    icon: const Icon(Icons.remove_circle_outline, size: 20),
                  ),
                  Text('${item.quantity}'),
                  IconButton(
                    onPressed: () => cart.addItem(
                      item.id,
                      item.name,
                      item.price,
                      item.image,
                    ),
                    icon: const Icon(Icons.add_circle_outline, size: 20),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class CartSummaryWidget extends StatelessWidget {
  const CartSummaryWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total Amount', style: AppTextStyles.bodyLarge),
              Text(
                '₹${cart.totalAmount.toStringAsFixed(2)}',
                style: AppTextStyles.heading3.copyWith(
                  color: AppColors.electricBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            text: 'CHECKOUT NOW',
            width: double.infinity,
            onPressed: cart.itemCount == 0 ? null : () {},
          ),
        ],
      ),
    );
  }
}
