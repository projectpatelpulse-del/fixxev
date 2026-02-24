import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _categories = [];
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filteredCategories {
    if (_searchQuery.isEmpty) return _categories;
    return _categories
        .where((cat) => (cat['name'] ?? '')
            .toString()
            .toLowerCase()
            .contains(_searchQuery.toLowerCase()))
        .toList();
  }

  Future<void> _fetchCategories() async {
    try {
      final products = await _apiService.getProducts();
      final Map<String, int> counts = {};

      for (var product in products) {
        final category = product['categoryName'] ?? 'Uncategorized';
        counts[category] = (counts[category] ?? 0) + 1;
      }

      setState(() {
        _categories = counts.entries
            .map((e) => {
                  'name': e.key,
                  'count': e.value,
                  'icon': _getIconForCategory(e.key),
                })
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching categories: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  IconData _getIconForCategory(String category) {
    category = category.toLowerCase();
    if (category.contains('cloth') || category.contains('wear'))
      return Icons.checkroom;
    if (category.contains('electronic')) return Icons.devices;
    if (category.contains('home')) return Icons.home;
    if (category.contains('access')) return Icons.watch;
    if (category.contains('foot')) return Icons.ice_skating;
    return Icons.category;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(child: Sidebar(activePage: 'Category', isDrawer: true))
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: 'Category')),
          Expanded(
            child: Container(
              color: AppColors.mainBackground,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DashboardHeader(
                      onSearch: (query) {
                        setState(() {
                          _searchQuery = query;
                          _searchController.text = query;
                        });
                      },
                    ),
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Categories',
                          style: isMobile
                              ? Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.bold)
                              : Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox.shrink(),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.withOpacity(0.1)),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value;
                          });
                        },
                        decoration: const InputDecoration(
                          hintText: 'Search categories by name...',
                          border: InputBorder.none,
                          icon: Icon(Icons.search,
                              size: 20, color: AppColors.textGray),
                          hintStyle: TextStyle(
                              fontSize: 14, color: AppColors.textGray),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _filteredCategories.isEmpty
                            ? const Center(child: Text('No categories found'))
                            : LayoutBuilder(builder: (context, constraints) {
                                int crossAxisCount = 4;
                                if (constraints.maxWidth < 600) {
                                  crossAxisCount = 2;
                                } else if (constraints.maxWidth < 1100) {
                                  crossAxisCount = 3;
                                }

                                return GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: crossAxisCount,
                                    crossAxisSpacing: 16,
                                    mainAxisSpacing: 16,
                                    childAspectRatio: 1.2,
                                  ),
                                  itemCount: _filteredCategories.length,
                                  itemBuilder: (context, index) {
                                    return CategoryCard(
                                        data: _filteredCategories[index]);
                                  },
                                );
                              }),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CategoryCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const CategoryCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(data['icon'], size: 40, color: AppColors.primary),
          const SizedBox(height: 12),
          Text(data['name'],
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text('${data['count']} Products',
              style: const TextStyle(color: AppColors.textGray, fontSize: 13)),
        ],
      ),
    );
  }
}
