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

  final ScrollController _categoryBarController = ScrollController();
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final GlobalKey _scrollAreaKey = GlobalKey();

  List<dynamic> _categories = [];
  List<dynamic> _products = [];
  String? _selectedCategoryId;
  String? _currentFilterId;
  String _searchQuery = '';

  bool _isLoading = true;
  int _currentPage = 1;
  final int _limit = 24;
  bool _hasMore = true;
  bool _isFetchingMore = false;
  bool _showBackToTop = false;

  final Map<String, GlobalKey> _categoryKeys = {};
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
    _categoryBarController.dispose();
    super.dispose();
  }

  // Auto-scroll horizontal category bar to keep active tab in view
  void _scrollToActiveCategory(int index) {
    if (!_categoryBarController.hasClients) return;

    // Estimate position: typically ~100-150px per item
    final double targetOffset = (index * 110.0) - 80.0;
    _categoryBarController.animateTo(
      targetOffset.clamp(0.0, _categoryBarController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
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
      final isMobile = MediaQuery.of(context).size.width < 1024;
      final threshold = isMobile ? 136.0 : 152.0;

      for (var entry in _categoryKeys.entries) {
        final context = entry.value.currentContext;
        if (context != null) {
          final RenderBox box = context.findRenderObject() as RenderBox;
          final position = box.localToGlobal(Offset.zero).dy;
          if (position <= threshold + 20) {
            // Slight buffer
            foundCategoryId = entry.key;
          }
        }
      }

      if (_scrollController.offset < 50) {
        if (_selectedCategoryId != null) {
          setState(() => _selectedCategoryId = null);
          _scrollToActiveCategory(0);
        }
      } else if (foundCategoryId != null &&
          foundCategoryId != _selectedCategoryId) {
        setState(() {
          _selectedCategoryId = foundCategoryId;
        });

        // Find index for auto-scroll
        final idx = _categories.indexWhere(
          (c) => (c['_id'] ?? c['id']) == foundCategoryId,
        );
        if (idx != -1) _scrollToActiveCategory(idx + 1);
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

      // Sort categories alphabetically by name
      cats.sort((a, b) {
        final nameA = (a['name'] ?? '').toString().toLowerCase();
        final nameB = (b['name'] ?? '').toString().toLowerCase();
        return nameA.compareTo(nameB);
      });

      // Increased limit to 5000 to ensure the full catalog (1200+ products) is available
      const initialLimit = 5000;
      final prods = await _apiService.getNewProducts(
        categoryId: _currentFilterId,
        page: _currentPage,
        limit: initialLimit,
      );

      setState(() {
        _categories = cats;
        _products = prods;
        if (prods.length < initialLimit) _hasMore = false;

        if (cats.isNotEmpty) {
          _selectedCategoryId = (cats[0]['_id'] ?? cats[0]['id'])?.toString();
        }

        // Initialize keys for categories
        for (var cat in cats) {
          final id = (cat['_id'] ?? cat['id'])?.toString();
          if (id != null) {
            _categoryKeys[id] = GlobalKey();
          }
        }
        // Also add uncategorized key
        _categoryKeys['uncategorized'] = GlobalKey();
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
      _scrollToActiveCategory(0);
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

      // Find index and scroll horizontal bar
      final idx = _categories.indexWhere(
        (c) => (c['_id'] ?? c['id']) == categoryId,
      );
      if (idx != -1) _scrollToActiveCategory(idx + 1);

      final key = _categoryKeys[categoryId];
      if (key != null && key.currentContext != null) {
        // Calculate precise landing point: exactly below the pinned header
        final isMobile = MediaQuery.of(context).size.width < 1024;
        final stickyHeaderHeight = isMobile ? 80.0 : 90.0;

        final RenderBox? scrollBox =
            _scrollAreaKey.currentContext?.findRenderObject() as RenderBox?;
        final RenderBox? itemBox =
            key.currentContext!.findRenderObject() as RenderBox?;

        if (scrollBox != null && itemBox != null) {
          final scrollAreaTop = scrollBox.localToGlobal(Offset.zero).dy;
          final itemTopValue = itemBox.localToGlobal(Offset.zero).dy;

          // Target: the item's top should meet the sticky header's bottom
          final currentScroll = _scrollController.offset;
          final targetScroll = currentScroll + (itemTopValue - scrollAreaTop);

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
      // THESE MUST MATCH THE ACTUAL WIDGET HEIGHTS EXACTLY
      final headerH = 10.0; // Reduced height as text is removed
      final productH = isMobile ? 92.0 : 100.0; // Increased to prevent overflow
      final dividerH = isMobile ? 24.0 : 48.0;
      final spacerH = isMobile ? 16.0 : 30.0;
      final emptyH = isMobile ? 24.0 : 33.0;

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
      // (The pinned header takes its own space, so we just need to scroll past the top padding and previous items)
      final sliverPaddingTop = isMobile ? 16.0 : 56.0;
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

        final pCatName =
            (p['categoryName'] ??
                    (p['category'] is Map
                        ? p['category']['name']
                        : p['category']))
                ?.toString()
                .toLowerCase()
                .trim();
        final cName = (cat['name'] ?? '').toString().toLowerCase().trim();

        bool idMatch = prodCatId != null && prodCatId.trim() == catId.trim();
        bool nameMatch =
            pCatName != null && pCatName.isNotEmpty && pCatName == cName;

        return idMatch || nameMatch;
      }).toList();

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

    // Include dynamic categories for accurate offset calculation
    final List<dynamic> unassignedProds = List.from(filteredProds);
    for (var cat in _categories) {
      final catId = (cat['_id'] ?? cat['id'])?.toString();
      if (catId == null) continue;
      unassignedProds.removeWhere((p) {
        final pid =
            (p['categoryId'] ??
                    (p['category'] is Map
                        ? (p['category']['_id'] ?? p['category']['id'])
                        : p['category']))
                ?.toString();
        return pid != null && pid.trim() == catId.trim();
      });
    }

    if (unassignedProds.isNotEmpty) {
      Map<String, List<dynamic>> dynamicGroups = {};
      for (var p in unassignedProds) {
        final name =
            (p['categoryName'] ??
                    (p['category'] is Map
                        ? p['category']['name']
                        : p['category']) ??
                    'OTHER SPARE PARTS')
                .toString()
                .toUpperCase()
                .trim();
        if (dynamicGroups[name] == null) dynamicGroups[name] = [];
        dynamicGroups[name]!.add(p);
      }
      final sortedGroupNames = dynamicGroups.keys.toList()..sort();
      for (var groupName in sortedGroupNames) {
        itemsToRender.add({'type': 'header', 'id': 'dynamic_$groupName'});
        final groupProds = dynamicGroups[groupName]!;
        for (int i = 0; i < groupProds.length; i++) {
          itemsToRender.add({'type': 'product'});
          if (i < groupProds.length - 1) itemsToRender.add({'type': 'divider'});
        }
        itemsToRender.add({'type': 'group_spacer'});
      }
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
      key: _scrollAreaKey,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_buildHeaderSection()],
                ),
              ),
              minHeight: 90,
              maxHeight: 90,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_buildMobileHeader()],
                ),
              ),
              minHeight: 100,
              maxHeight: 100,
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
    String categoryName = 'Spare Parts';
    if (_selectedCategoryId == null) {
      categoryName = 'All Spare Parts';
    } else if (_selectedCategoryId!.startsWith('dynamic_')) {
      categoryName = _selectedCategoryId!.replaceFirst('dynamic_', '');
    } else {
      final cat = _categories.firstWhere(
        (c) => (c['_id'] ?? c['id']) == _selectedCategoryId,
        orElse: () => null,
      );
      if (cat != null) {
        categoryName = cat['name'] ?? 'Spare Parts';
      }
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              categoryName,
              style: AppTextStyles.heading3.copyWith(
                fontSize: 16,
                color: AppColors.textDark,
              ),
            ),
          ),
          Row(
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
          const SizedBox(height: 48),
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
          const SizedBox(height: 40),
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
    String categoryName = 'Spare Parts';
    if (_selectedCategoryId == null) {
      categoryName = 'All Spare Parts';
    } else if (_selectedCategoryId!.startsWith('dynamic_')) {
      categoryName = _selectedCategoryId!.replaceFirst('dynamic_', '');
    } else {
      final cat = _categories.firstWhere(
        (c) => (c['_id'] ?? c['id']) == _selectedCategoryId,
        orElse: () => null,
      );
      if (cat != null) {
        categoryName = cat['name'] ?? 'Spare Parts';
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            categoryName,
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

  Widget _buildHorizontalCategoryBar() {
    return SizedBox(
      height: 48, // Increased height for better interaction
      child: ListView.separated(
        controller: _categoryBarController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _categories.length + 2, // All + Categories + Uncategorized
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final isUncategorized = index == _categories.length + 1;

          final cat = (isAll || isUncategorized)
              ? null
              : _categories[index - 1];
          final catId = isAll
              ? null
              : (isUncategorized
                    ? 'uncategorized'
                    : (cat['_id'] ?? cat['id'])?.toString());
          final catName = isAll
              ? 'ALL SPARE PARTS'
              : (isUncategorized
                    ? 'OTHERS'
                    : (cat['name'] ?? '').toString().toUpperCase());
          final isSelected = _selectedCategoryId == catId;

          return InkWell(
            onTap: () => _filterByCategory(catId),
            borderRadius: BorderRadius.circular(24),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.electricBlue : Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.electricBlue.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                border: Border.all(
                  color: isSelected
                      ? AppColors.electricBlue
                      : Colors.grey.withOpacity(0.1),
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Center(
                child: Text(
                  catName,
                  style: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : AppColors.textDark.withOpacity(0.8),
                    fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                    fontSize: 12,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSliverProductList(BuildContext context, bool isMobile) {
    // 1. Group and Filter products
    final filteredProds = _products.where((p) {
      if (_searchQuery.isEmpty) return true;
      final query = _searchQuery.toLowerCase();
      final pName = p['name']?.toString().toLowerCase() ?? '';
      final pCatName =
          p['categoryName']?.toString().toLowerCase() ??
          (p['category'] is Map
              ? p['category']['name']?.toString().toLowerCase()
              : '') ??
          '';

      return pName.contains(query) || pCatName.contains(query);
    }).toList();

    // 2. Prepare a flat list of items (headers and products) for the SliverList
    final List<dynamic> itemsToRender = [];
    final List<dynamic> unassignedProds = List.from(filteredProds);

    // Group by known categories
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

        final pCatName =
            (p['categoryName'] ??
                    (p['category'] is Map
                        ? p['category']['name']
                        : p['category']))
                ?.toString()
                .toLowerCase()
                .trim();
        final cName = (cat['name'] ?? '').toString().toLowerCase().trim();

        bool idMatch = prodCatId != null && prodCatId.trim() == catId.trim();
        bool nameMatch =
            pCatName != null && pCatName.isNotEmpty && pCatName == cName;

        return idMatch || nameMatch;
      }).toList();

      // Skip this category header entirely if searching and no products found
      if (_searchQuery.isNotEmpty && catProds.isEmpty) continue;

      // Remove matched products from unassigned
      if (catProds.isNotEmpty) {
        final catProdIds = catProds
            .map((cp) => (cp['_id'] ?? cp['id']).toString())
            .toSet();
        unassignedProds.removeWhere(
          (up) => catProdIds.contains((up['_id'] ?? up['id']).toString()),
        );
      }

      // Add Category Header
      itemsToRender.add({
        'type': 'header',
        'id': catId,
        'name': (cat['name'] ?? 'CATEGORY').toString().toUpperCase(),
      });

      if (catProds.isEmpty) {
        // Show empty placeholder ONLY when not searching
        if (_searchQuery.isEmpty) {
          itemsToRender.add({'type': 'empty_category'});
        }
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

    // 3. Add Uncategorized products by their category names dynamically
    if (unassignedProds.isNotEmpty) {
      // Group unassigned by their name
      Map<String, List<dynamic>> dynamicGroups = {};
      for (var p in unassignedProds) {
        final name =
            (p['categoryName'] ??
                    (p['category'] is Map
                        ? p['category']['name']
                        : p['category']) ??
                    'OTHER SPARE PARTS')
                .toString()
                .toUpperCase()
                .trim();
        if (dynamicGroups[name] == null) dynamicGroups[name] = [];
        dynamicGroups[name]!.add(p);
      }

      // Sort dynamic groups by name
      final sortedGroupNames = dynamicGroups.keys.toList()..sort();

      for (var groupName in sortedGroupNames) {
        final groupProds = dynamicGroups[groupName]!;

        itemsToRender.add({
          'type': 'header',
          'id': 'dynamic_$groupName',
          'name': groupName,
        });

        for (int i = 0; i < groupProds.length; i++) {
          itemsToRender.add({'type': 'product', 'data': groupProds[i]});
          if (i < groupProds.length - 1) {
            itemsToRender.add({'type': 'divider'});
          }
        }
        itemsToRender.add({'type': 'group_spacer'});
      }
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
      padding: EdgeInsets.only(
        left: isMobile ? 12 : 40,
        right: isMobile ? 12 : 40,
        top: isMobile ? 16 : 56, // Added extra top margin
        bottom: isMobile ? 12 : 24,
      ),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final item = itemsToRender[index];

          if (item['type'] == 'header') {
            return Container(
              key: _categoryKeys[item['id']],
              height: 10, // Minimal height to maintain scroll logic keys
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
            return SizedBox(
              height: isMobile ? 92 : 100, // Matching calculation and logic
              child: _buildProductListItem(context, item['data']),
            );
          }
        }, childCount: itemsToRender.length),
      ),
    );
  }

  Widget _buildProductListItem(BuildContext context, dynamic p) {
    final cart = Provider.of<CartProvider>(context);
    final cartItem = cart.items[p['_id']];
    final hasInCart = cartItem != null;
    final isMobile = MediaQuery.of(context).size.width < 1024;
    final imgSize = isMobile ? 56.0 : 80.0;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: isMobile ? 8 : 4),
      child: Row(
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
                    child: ApiService.getImageUrl(p['image']).isEmpty
                        ? Container(
                            width: imgSize,
                            height: imgSize,
                            color: Colors.grey.shade100,
                            child: const Icon(
                              Icons.inventory_2_outlined,
                              color: Colors.grey,
                            ),
                          )
                        : Image.network(
                            ApiService.getImageUrl(p['image']),
                            width: imgSize,
                            height: imgSize,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: imgSize,
                              height: imgSize,
                              color: Colors.grey.shade100,
                              child: const Icon(
                                Icons.broken_image,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                  ),
                  SizedBox(width: isMobile ? 12 : 24),
                  // Description + Price
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          p['name'] ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyLarge.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: isMobile ? 13 : 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '₹${(p['price'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
                          style: TextStyle(
                            fontSize: isMobile ? 14 : 17,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF2E7D32),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: isMobile ? 8 : 24),
          // Action
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if ((p['minOrderQuantity'] ?? 1) > 1) ...[
                Text(
                  'Minimum Order: ${p['minOrderQuantity']}',
                  style: TextStyle(
                    fontSize: isMobile ? 11 : 13,
                    color: Colors.orange.shade800,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: isMobile ? 4 : 8),
              ],
              if (!hasInCart)
                OutlinedButton(
                  onPressed: () {
                    cart.addItem(
                      p['_id'],
                      p['name'],
                      (p['price'] as num).toDouble(),
                      ApiService.getImageUrl(p['image']),
                      minOrderQuantity: p['minOrderQuantity'] ?? 1,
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
                        onPressed: () => cart.removeSingleItem(p['_id']),
                        icon: Icon(
                          cartItem.quantity > cartItem.minOrderQuantity
                              ? Icons.remove
                              : Icons.delete_outline,
                          size: 18,
                          color: cartItem.quantity > cartItem.minOrderQuantity
                              ? AppColors.electricBlue
                              : AppColors.textGrey,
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
                          ApiService.getImageUrl(p['image']),
                          minOrderQuantity: p['minOrderQuantity'] ?? 1,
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
        child: SafeArea(
          bottom: true,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 24.0),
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
              ],
            ),
          ),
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
