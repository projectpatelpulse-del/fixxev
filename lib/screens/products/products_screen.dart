import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:fixxev/widgets/custom_app_bar.dart';
import 'package:fixxev/core/services/api_service.dart';
import 'package:fixxev/core/providers/cart_provider.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:fixxev/screens/products/widgets/cart_widgets.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final ApiService _apiService = ApiService();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final ScrollController _scrollController = ScrollController();
  final ScrollController _carouselScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _categories = [];
  List<dynamic> _products = [];
  String? _selectedCategoryId;
  String? _currentFilterId; // New: Tracks the actual data filter
  String _searchQuery = '';

  bool _isLoading = true;
  int _currentPage = 1;
  final int _limit = 24; // Increased from 12
  bool _hasMore = true;
  bool _isFetchingMore = false;
  bool _showBackToTop = false;

  // Scroll Spy Logic
  final Map<String, GlobalKey> _categoryKeys = {};
  final Map<String, GlobalKey> _carouselItemKeys =
      {}; // Keys for carousel chips
  bool _isAutoScrolling = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _scrollController.addListener(_scrollListener);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _carouselScrollController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.offset >= 400 && !_showBackToTop) {
      setState(() => _showBackToTop = true);
    } else if (_scrollController.offset < 400 && _showBackToTop) {
      setState(() => _showBackToTop = false);
    }

    // Scroll Spy Logic - Optimized to minimize setState calls
    if (!_isAutoScrolling && _currentFilterId == null) {
      String? foundCategoryId;
      final isMobile = MediaQuery.of(context).size.width < 900;
      final threshold = isMobile ? 200.0 : 180.0;

      for (var entry in _categoryKeys.entries) {
        final context = entry.value.currentContext;
        if (context != null) {
          final RenderBox box = context.findRenderObject() as RenderBox;
          final position = box.localToGlobal(Offset.zero).dy;
          if (position <= threshold + 20) {
            foundCategoryId = entry.key;
          }
        }
      }

      if (_scrollController.offset < 50) {
        if (_selectedCategoryId != null) {
          setState(() {
            _selectedCategoryId = null;
          });
          _scrollCarouselToSelected(null);
        }
      } else if (foundCategoryId != null &&
          foundCategoryId != _selectedCategoryId) {
        setState(() {
          _selectedCategoryId = foundCategoryId;
        });
        _scrollCarouselToSelected(foundCategoryId);
      }
    }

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
      _currentFilterId = null;
      _selectedCategoryId = null;
    });
    try {
      final cats = await _apiService.getCategories();
      // Increased limit to 1000 to ensure the full catalog structure is available for scrolling
      const initialLimit = 1000;
      final prods = await _apiService.getNewProducts(
        categoryId: _currentFilterId,
        page: _currentPage,
        limit: initialLimit,
      );

      setState(() {
        _categories = cats;
        _products = prods;
        if (prods.length < initialLimit) _hasMore = false;

        // Initialize keys for categories
        for (var cat in cats) {
          final id = (cat['_id'] ?? cat['id'])?.toString();
          if (id != null) {
            _categoryKeys[id] = GlobalKey();
          }
        }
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
        categoryId: _currentFilterId, // Use the active filter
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

  void _filterByCategory(String? categoryId) {
    if (categoryId == null) {
      if (_currentFilterId != null) {
        _loadInitialData();
      } else {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
        );
      }
      setState(() {
        _selectedCategoryId = null;
        _searchQuery = '';
        _searchController.clear();
      });
      return;
    }

    // Scroll Jump Logic for "All Products" mode
    if (_currentFilterId == null) {
      setState(() {
        _selectedCategoryId = categoryId;
        _isAutoScrolling = true;
        _searchQuery = '';
        _searchController.clear();
      });

      _scrollCarouselToSelected(categoryId);

      final key = _categoryKeys[categoryId];
      if (key != null && key.currentContext != null) {
        // Calculate precise landing point: exactly below the pinned header
        final isMobile = MediaQuery.of(context).size.width < 1024;
        final stickyHeaderHeight = isMobile ? 125.0 : 160.0;

        final RenderBox? screenBox = context.findRenderObject() as RenderBox?;
        final RenderBox? itemBox =
            key.currentContext!.findRenderObject() as RenderBox?;

        if (screenBox != null && itemBox != null) {
          final screenTopValue = screenBox.localToGlobal(Offset.zero).dy;
          final itemTopValue = itemBox.localToGlobal(Offset.zero).dy;

          // Target: the item's top should meet the sticky header's bottom
          final currentScroll = _scrollController.offset;
          final targetScroll =
              currentScroll +
              (itemTopValue - screenTopValue) -
              stickyHeaderHeight;

          _scrollController
              .animateTo(
                targetScroll.clamp(
                  0.0,
                  _scrollController.position.maxScrollExtent,
                ),
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
              )
              .then((_) {
                Future.delayed(const Duration(milliseconds: 150), () {
                  if (mounted) setState(() => _isAutoScrolling = false);
                });
              });
        } else {
          setState(() => _isAutoScrolling = false);
        }
      } else {
        // Item is off-screen, estimate offset and jump
        _jumpToCategoryOffset(categoryId);
      }
      return;
    }

    // Filter mode
    setState(() {
      _isLoading = true;
      _currentFilterId = categoryId;
      _selectedCategoryId = categoryId;
      _searchQuery = '';
      _searchController.clear();
      _currentPage = 1;
      _hasMore = true;
      _products = [];
    });

    _loadInitialData(); // Load with new filter
  }

  // Helper to jump to an off-screen category by estimating offset
  void _jumpToCategoryOffset(String categoryId) {
    final isMobile = MediaQuery.of(context).size.width < 1024;

    // Find index of targeted category
    int foundIndex = -1;
    final List<dynamic> items = _getFlatItemList();
    for (int i = 0; i < items.length; i++) {
      if (items[i]['type'] == 'header' && items[i]['id'] == categoryId) {
        foundIndex = i;
        break;
      }
    }

    if (foundIndex != -1) {
      // Refined height estimates for pixel-perfect landing
      final headerH = isMobile ? 48 : 80; // matching AppTextStyles + padding
      final productH = isMobile ? 56 : 80; // matching imgSize
      final dividerH = isMobile ? 24 : 48; // matching Divider widget
      final spacerH = isMobile ? 16 : 30; // matching group_spacer
      final emptyH = isMobile ? 24 : 33; // matching empty placeholder

      double calculatedScrollOffset = 0;
      for (int i = 0; i < foundIndex; i++) {
        final itm = items[i];
        if (itm['type'] == 'header')
          calculatedScrollOffset += headerH;
        else if (itm['type'] == 'product')
          calculatedScrollOffset += productH;
        else if (itm['type'] == 'divider')
          calculatedScrollOffset += dividerH;
        else if (itm['type'] == 'group_spacer')
          calculatedScrollOffset += spacerH;
        else if (itm['type'] == 'empty_category')
          calculatedScrollOffset += emptyH;
      }

      // Formula: SliverPaddingTop + OffsetInItems
      // (items start at SliverPaddingTop offset within the product list sliver)
      final sliverPaddingTop = isMobile ? 12.0 : 24.0;
      final targetScrollPosition = sliverPaddingTop + calculatedScrollOffset;

      _scrollController
          .animateTo(
            targetScrollPosition.clamp(
              0.0,
              _scrollController.position.maxScrollExtent,
            ),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          )
          .then((_) {
            if (mounted) setState(() => _isAutoScrolling = false);
          });
    } else {
      if (mounted) setState(() => _isAutoScrolling = false);
    }
  }

  // Extracts the same item list used in SliverList to calculate offsets
  List<dynamic> _getFlatItemList() {
    final filteredProds = _products.where((p) {
      if (_searchQuery.isEmpty) return true;
      return p['name'].toString().toLowerCase().contains(
        _searchQuery.toLowerCase(),
      );
    }).toList();

    final List<dynamic> itemsToRender = [];

    for (var cat in _categories) {
      final catId = (cat['_id'] ?? cat['id'])?.toString();
      if (catId == null) continue;
      final catProds = filteredProds.where((p) {
        final prodCatId =
            (p['categoryId'] ??
                    (p['category'] is Map
                        ? (p['category']['_id'] ?? p['category']['id'])
                        : p['category']))
                ?.toString();
        return prodCatId?.trim() == catId.trim();
      }).toList();

      // Always include the category header
      itemsToRender.add({'type': 'header', 'id': catId});
      if (catProds.isEmpty) {
        itemsToRender.add({'type': 'empty_category'});
      } else {
        for (int i = 0; i < catProds.length; i++) {
          itemsToRender.add({'type': 'product'});
          if (i < catProds.length - 1) itemsToRender.add({'type': 'divider'});
        }
      }
      itemsToRender.add({'type': 'group_spacer'});
    }
    return itemsToRender;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 1024; // Use 1024 for 3-column break
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.backgroundLight,
      appBar: CustomAppBar(
        onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : isMobile
          ? Stack(
              children: [
                Positioned.fill(child: _buildMainContent(isMobile)),
                _buildMobileFloatingButtons(),
              ],
            )
          : Row(
              children: [
                _buildCategorySidebar(),
                Expanded(child: _buildMainContent(isMobile)),
                _buildCartSidebar(),
              ],
            ),
      drawer: isMobile
          ? Drawer(child: _buildCategorySidebar(isDrawer: true))
          : null,
      bottomNavigationBar: isMobile ? _buildMobileBottomCart() : null,
    );
  }

  Widget _buildMainContent(bool isMobile) {
    return CustomScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        if (!isMobile)
          SliverPersistentHeader(
            pinned: true,
            delegate: _SliverHeaderDelegate(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.withOpacity(0.1)),
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 16,
                ),
                child: Column(
                  children: [
                    _buildHeaderSection(),
                    const SizedBox(height: 16),
                    _buildCategoryCarousel(),
                  ],
                ),
              ),
              minHeight: 160,
              maxHeight: 160,
            ),
          ),
        if (isMobile)
          SliverPersistentHeader(
            pinned: true,
            delegate: _SliverHeaderDelegate(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.withOpacity(0.1)),
                  ),
                ),
                child: Column(
                  children: [
                    _buildMobileHeader(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: _buildCategoryCarousel(),
                    ),
                  ],
                ),
              ),
              minHeight: 125, // Search Bar + Carousel + Padding
              maxHeight: 125,
            ),
          ),
        _buildSliverProductList(context, isMobile),
        const SliverToBoxAdapter(child: SizedBox(height: 80)),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.electricBlue.withOpacity(0.1)),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v),
        decoration: const InputDecoration(
          hintText: 'Search products...',
          prefixIcon: Icon(
            Icons.search,
            size: 20,
            color: AppColors.electricBlue,
          ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 11),
        ),
      ),
    );
  }

  Widget _buildMobileHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(child: _buildSearchBar()),
          const SizedBox(width: 12),
          Consumer<CartProvider>(
            builder: (context, cart, _) => InkWell(
              onTap: () => _showMobileCart(),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryNavy,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.shopping_bag_outlined,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${cart.itemCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileFloatingButtons() {
    return Positioned(
      bottom: 24,
      left: 16,
      right: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Consumer<CartProvider>(
            builder: (context, cart, _) {
              if (cart.itemCount == 0) return const SizedBox.shrink();
              return InkWell(
                onTap: () => _showMobileCart(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryNavy,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.shopping_bag_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${cart.itemCount}  View cart',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (_showBackToTop) ...[
            const SizedBox(width: 12),
            FloatingActionButton.small(
              onPressed: () => _scrollController.animateTo(
                0,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOut,
              ),
              backgroundColor: Colors.white.withOpacity(0.9),
              elevation: 4,
              child: const Icon(Icons.keyboard_arrow_up, color: Colors.grey),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMobileBottomCart() {
    return const SizedBox.shrink(); // Replaced with floating button
  }

  Widget _buildCategorySidebar({bool isDrawer = false}) {
    return Container(
      width: isDrawer ? null : 230,
      decoration: BoxDecoration(
        color: AppColors.electricBlue,
        border: Border(
          right: BorderSide(color: AppColors.electricBlue.withOpacity(0.1)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 100),
          Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Text(
                'CATEGORIES',
                textAlign: TextAlign.center,
                style: AppTextStyles.heading3.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              physics: const BouncingScrollPhysics(),
              children: [
                _buildCategoryItem(null, 'ALL SPARE PARTS'),
                ..._categories.map(
                  (cat) => _buildCategoryItem(
                    cat['_id'],
                    cat['name'].toString().toUpperCase(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryItem(String? id, String name) {
    final isSelected = _selectedCategoryId == id;
    return InkWell(
      onTap: () {
        if (_scaffoldKey.currentState?.isDrawerOpen == true) {
          _scaffoldKey.currentState?.closeDrawer();
        }
        _filterByCategory(id);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white.withOpacity(0.15) : null,
          border: Border(
            left: BorderSide(
              color: isSelected ? Colors.white : Colors.transparent,
              width: 4,
            ),
          ),
        ),
        child: Text(
          name,
          style: AppTextStyles.bodyMedium.copyWith(
            color: isSelected ? Colors.white : Colors.white.withOpacity(0.85),
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            fontSize: 13,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }

  // Auto-scroll the carousel to bring the selected chip into view
  void _scrollCarouselToSelected(String? categoryId) {
    final key = _carouselItemKeys[categoryId ?? '__all__'];
    if (key == null || key.currentContext == null) return;

    Scrollable.ensureVisible(
      key.currentContext!,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      alignment: 0.3, // Position at ~30% from left edge
    );
  }

  Widget _buildCategoryCarousel() {
    return SizedBox(
      height: 44,
      child: ListView(
        controller: _carouselScrollController,
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        children: [
          // Grid Icon to open drawer
          InkWell(
            onTap: () => _scaffoldKey.currentState?.openDrawer(),
            child: Container(
              width: 44,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade200),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.grid_view_rounded,
                size: 20,
                color: Colors.grey,
              ),
            ),
          ),
          _buildCarouselItem(null, 'All Spare Parts'),
          ..._categories.map(
            (cat) => _buildCarouselItem(cat['_id'], cat['name']),
          ),
        ],
      ),
    );
  }

  Widget _buildCarouselItem(String? id, String name) {
    final isSelected = _selectedCategoryId == id;
    final itemKey = _carouselItemKeys.putIfAbsent(
      id ?? '__all__',
      () => GlobalKey(),
    );
    return InkWell(
      key: itemKey,
      onTap: () => _filterByCategory(id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.electricBlue.withOpacity(0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.electricBlue : Colors.grey.shade200,
            width: 1,
          ),
        ),
        child: Text(
          name,
          style: AppTextStyles.bodyMedium.copyWith(
            color: isSelected ? AppColors.electricBlue : AppColors.textDark,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildCartSidebar() {
    final cart = Provider.of<CartProvider>(context);
    return Container(
      width: 350,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 100),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Cart',
                  style: AppTextStyles.heading3.copyWith(fontSize: 20),
                ),
                TextButton(
                  onPressed: () => cart.clear(),
                  child: const Text(
                    'Clear Cart',
                    style: TextStyle(
                      color: AppColors.electricBlue,
                      decoration: TextDecoration.underline,
                      fontSize: 12,
                    ),
                  ),
                ),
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _selectedCategoryId == null
                ? 'All Spare Parts'
                : _categories.firstWhere(
                    (c) => c['_id'] == _selectedCategoryId,
                    orElse: () => {'name': 'Products'},
                  )['name'],
            style: AppTextStyles.heading2.copyWith(
              fontSize: 24,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(width: 24),
          SizedBox(width: 300, child: _buildSearchBar()),
        ],
      ),
    );
  }

  Widget _buildSliverProductList(BuildContext context, bool isMobile) {
    // 1. Group and Filter products
    final filteredProds = _products.where((p) {
      if (_searchQuery.isEmpty) return true;
      return p['name'].toString().toLowerCase().contains(
        _searchQuery.toLowerCase(),
      );
    }).toList();

    // 2. Prepare a flat list of items (headers and products) for the SliverList
    final List<dynamic> itemsToRender = [];
    final List<dynamic> unassignedProds = List.from(filteredProds);

    // Group by known categories
    for (var cat in _categories) {
      final catId = (cat['_id'] ?? cat['id'])?.toString();
      if (catId == null) continue;

      final catProds = filteredProds.where((p) {
        // The backend uses 'categoryId' for the ID string, and 'category' for the object
        final prodCatId =
            (p['categoryId'] ??
                    (p['category'] is Map
                        ? (p['category']['_id'] ?? p['category']['id'])
                        : p['category']))
                ?.toString();

        if (prodCatId == null) return false;
        return prodCatId.trim() == catId.trim();
      }).toList();

      // Remove matched products from unassigned
      if (catProds.isNotEmpty) {
        final catProdIds = catProds
            .map((cp) => (cp['_id'] ?? cp['id']).toString())
            .toSet();
        unassignedProds.removeWhere(
          (up) => catProdIds.contains((up['_id'] ?? up['id']).toString()),
        );
      }

      // Always add Category Header
      itemsToRender.add({
        'type': 'header',
        'id': catId,
        'name': (cat['name'] ?? 'CATEGORY').toString().toUpperCase(),
      });

      if (catProds.isEmpty) {
        // Show empty placeholder for this category
        itemsToRender.add({'type': 'empty_category'});
      } else {
        // Add Products for this category
        for (int i = 0; i < catProds.length; i++) {
          itemsToRender.add({'type': 'product', 'data': catProds[i]});
          if (i < catProds.length - 1) {
            itemsToRender.add({'type': 'divider'});
          }
        }
      }
      itemsToRender.add({'type': 'group_spacer'});
    }

    // Add Uncategorized products if any remain
    if (unassignedProds.isNotEmpty) {
      itemsToRender.add({
        'type': 'header',
        'id': 'uncategorized',
        'name': 'OTHER SPARE PARTS',
      });
      for (int i = 0; i < unassignedProds.length; i++) {
        itemsToRender.add({'type': 'product', 'data': unassignedProds[i]});
        if (i < unassignedProds.length - 1) {
          itemsToRender.add({'type': 'divider'});
        }
      }
      itemsToRender.add({'type': 'group_spacer'});
    }

    if (itemsToRender.isEmpty) {
      return const SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 100),
            child: Text('No products found.'),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 40,
        vertical: isMobile ? 12 : 24,
      ),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final item = itemsToRender[index];

          if (item['type'] == 'header') {
            return Container(
              key: _categoryKeys[item['id']],
              padding: EdgeInsets.symmetric(vertical: isMobile ? 12 : 24),
              child: Text(
                item['name'],
                style: AppTextStyles.heading3.copyWith(
                  color: AppColors.textDark,
                  fontSize: isMobile ? 16 : 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            );
          } else if (item['type'] == 'empty_category') {
            return Padding(
              padding: EdgeInsets.only(bottom: isMobile ? 8.0 : 12.0, left: 4),
              child: Text(
                'No products in this category.',
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: isMobile ? 13 : 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
            );
          } else if (item['type'] == 'divider') {
            return Divider(height: isMobile ? 24 : 48);
          } else if (item['type'] == 'group_spacer') {
            return SizedBox(height: isMobile ? 16 : 30);
          } else {
            return _buildProductListItem(context, item['data']);
          }
        }, childCount: itemsToRender.length),
      ),
    );
  }

  Widget _buildProductListItem(BuildContext context, dynamic p) {
    final cart = Provider.of<CartProvider>(context);
    final cartItem = cart.items[p['_id']];
    final hasInCart = cartItem != null;
    final isMobile = MediaQuery.of(context).size.width < 768;
    final imgSize = isMobile ? 56.0 : 80.0;

    return Row(
      children: [
        // Image + Description clickable area
        Expanded(
          child: InkWell(
            onTap: () => context.push('/product-detail', extra: p),
            child: Row(
              children: [
                // Image
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    p['image'] ?? '',
                    width: imgSize,
                    height: imgSize,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: imgSize,
                      height: imgSize,
                      color: Colors.grey.shade100,
                      child: const Icon(Icons.broken_image, color: Colors.grey),
                    ),
                  ),
                ),
                SizedBox(width: isMobile ? 12 : 24),
                // Description
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p['name'] ?? '',
                        style: AppTextStyles.bodyLarge.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: isMobile ? 13 : 16,
                        ),
                      ),
                      SizedBox(height: isMobile ? 6 : 12),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: isMobile ? 8 : 24),
        // Action
        if (!hasInCart)
          OutlinedButton(
            onPressed: () {
              cart.addItem(
                p['_id'],
                p['name'],
                (p['price'] as num).toDouble(),
                p['image'] ?? '',
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.electricBlue,
              side: const BorderSide(color: AppColors.electricBlue),
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 10 : 16,
                vertical: isMobile ? 8 : 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Row(
              children: [
                Text(
                  'Add to Quote',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: isMobile ? 11 : 14,
                  ),
                ),
                SizedBox(width: isMobile ? 4 : 8),
                Icon(Icons.add, size: isMobile ? 14 : 18),
              ],
            ),
          )
        else
          Container(
            height: 40,
            decoration: BoxDecoration(
              border: Border.all(
                color: AppColors.electricBlue.withOpacity(0.2),
              ),
              borderRadius: BorderRadius.circular(8),
              color: AppColors.electricBlue.withOpacity(0.05),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => cart.removeItem(p['_id']),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: AppColors.textGrey,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  color: AppColors.electricBlue.withOpacity(0.2),
                ),
                Container(
                  width: 40,
                  alignment: Alignment.center,
                  child: Text(
                    '${cartItem.quantity}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.electricBlue,
                    ),
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  color: AppColors.electricBlue.withOpacity(0.2),
                ),
                IconButton(
                  onPressed: () => cart.addItem(
                    p['_id'],
                    p['name'],
                    (p['price'] as num).toDouble(),
                    p['image'] ?? '',
                  ),
                  icon: const Icon(
                    Icons.add,
                    size: 18,
                    color: AppColors.electricBlue,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                ),
              ],
            ),
          ),
      ],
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

class _SliverHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double minHeight;
  final double maxHeight;

  _SliverHeaderDelegate({
    required this.child,
    required this.minHeight,
    required this.maxHeight,
  });

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox.expand(child: child);
  }

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(covariant _SliverHeaderDelegate oldDelegate) {
    return oldDelegate.maxHeight != maxHeight ||
        oldDelegate.minHeight != minHeight ||
        oldDelegate.child != child;
  }
}
