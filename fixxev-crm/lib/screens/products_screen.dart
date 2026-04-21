import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:excel/excel.dart' as excel_pkg;
import 'package:universal_html/html.dart' as html;
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../widgets/product_table.dart';
import '../services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'create_new_product_screen.dart';

class ProductsScreen extends StatefulWidget {
  final String? searchQuery;
  final Map<String, dynamic>? user;
  final List<dynamic>? notifications;
  final String? initialStatus;

  const ProductsScreen({
    super.key,
    this.searchQuery,
    this.user,
    this.notifications,
    this.initialStatus,
  });

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  Map<String, dynamic> _stats = {};
  bool _isLoading = true;
  final ApiService _api = ApiService();
  late String _localSearchQuery;
  String _selectedStatus = 'All';
  String _role = 'super_admin';
  bool _onlyMyProducts = false;
  final GlobalKey<ProductTableState> _tableKey = GlobalKey<ProductTableState>();
  final ScrollController _scrollController = ScrollController();
  bool _isExporting = false;
  bool _isImporting = false;

  void _scrollListener() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _tableKey.currentState?.loadMore();
    }
  }

  @override
  void initState() {
    super.initState();
    _localSearchQuery = widget.searchQuery ?? '';
    _selectedStatus = widget.initialStatus ?? 'All';
    _scrollController.addListener(_scrollListener);
    _initialize();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _role = prefs.getString('role') ?? 'super_admin';
      if (_role == 'warehouse_admin' || _role == 'franchise_admin') {
        _onlyMyProducts = true;
      } else {
        _onlyMyProducts = false;
      }
    });
    _fetchStats();
  }

  bool get isSuperAdmin => _role == 'super_admin';

  Future<void> _fetchStats() async {
    try {
      final response = await _api.getProducts(
        onlyMyProducts: _onlyMyProducts, // Use the new _onlyMyProducts variable
      );
      setState(() {
        _stats['totalProducts'] = response['total'] ?? 0;
        _stats['inStock'] = response['availableProducts'] ?? 0;
        _stats['lowStock'] = response['lowStockProducts'] ?? 0;
        _stats['outOfStock'] = response['outOfStockProducts'] ?? 0;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _navigateToCreateOrEdit([dynamic product]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateNewProductScreen(product: product),
      ),
    );
    if (result == true) {
      _fetchStats();
      _tableKey.currentState?.refresh();
    }
  }

  Future<List<dynamic>> _fetchAllProductsForExport() async {
    int page = 1;
    const int limit = 500;
    int total = 0;
    final List<dynamic> all = [];

    do {
      final response = await _api.getProducts(
        page: page,
        limit: limit,
        onlyMyProducts: _onlyMyProducts,
      );
      final chunk = List<dynamic>.from(response['products'] ?? []);
      total = (response['total'] ?? chunk.length) as int;
      all.addAll(chunk);
      page++;
      if (chunk.isEmpty) break;
    } while (all.length < total);

    return all;
  }

  Future<void> _exportProductsToExcel() async {
    if (!kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product export is supported on Web.')),
      );
      return;
    }
    setState(() => _isExporting = true);
    try {
      final products = await _fetchAllProductsForExport();
      if (products.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No products found to export')),
        );
        return;
      }

      final excel = excel_pkg.Excel.createExcel();
      final sheet = excel['Products'];
      excel.delete('Sheet1');
      final headers = <String>[
        'name',
        'sku',
        'categoryId',
        'categoryName',
        'price',
        'stock',
        'minOrderQuantity',
        'status',
        'tax',
        'hsn',
        'isActive',
        'subtitle',
        'description',
        'image',
      ];
      sheet.appendRow(headers.map((h) => excel_pkg.TextCellValue(h)).toList());

      for (final p in products) {
        final categoryId = p['categoryId'] is Map
            ? (p['categoryId']['_id']?.toString() ?? '')
            : (p['categoryId']?.toString() ?? '');
        sheet.appendRow([
          excel_pkg.TextCellValue(p['name']?.toString() ?? ''),
          excel_pkg.TextCellValue(p['sku']?.toString() ?? ''),
          excel_pkg.TextCellValue(categoryId),
          excel_pkg.TextCellValue(p['categoryName']?.toString() ?? ''),
          excel_pkg.DoubleCellValue((p['price'] as num?)?.toDouble() ?? 0),
          excel_pkg.IntCellValue((p['stock'] as num?)?.toInt() ?? 0),
          excel_pkg.IntCellValue((p['minOrderQuantity'] as num?)?.toInt() ?? 1),
          excel_pkg.TextCellValue(p['status']?.toString() ?? 'In Stock'),
          excel_pkg.DoubleCellValue((p['tax'] as num?)?.toDouble() ?? 0),
          excel_pkg.TextCellValue(p['hsn']?.toString() ?? ''),
          excel_pkg.TextCellValue((p['isActive'] ?? true).toString()),
          excel_pkg.TextCellValue(p['subtitle']?.toString() ?? ''),
          excel_pkg.TextCellValue(p['description']?.toString() ?? ''),
          excel_pkg.TextCellValue(p['image']?.toString() ?? ''),
        ]);
      }

      final bytes = excel.encode();
      if (bytes == null) throw Exception('Failed to encode excel');

      final blob = html.Blob([bytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      final fileName =
          'Products_${DateTime.now().toIso8601String().replaceAll(':', '-')}.xlsx';
      html.AnchorElement(href: url)
        ..setAttribute('download', fileName)
        ..click();
      html.Url.revokeObjectUrl(url);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Products exported: ${products.length}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _importProductsFromExcel() async {
    if (!kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product import is supported on Web.')),
      );
      return;
    }
    final input = html.FileUploadInputElement()..accept = '.xlsx,.xls';
    input.click();

    await input.onChange.first;
    if (input.files == null || input.files!.isEmpty) return;
    final file = input.files!.first;

    setState(() => _isImporting = true);
    try {
      final reader = html.FileReader();
      reader.readAsArrayBuffer(file);
      await reader.onLoad.first;
      final raw = reader.result;
      if (raw == null) throw Exception('Unable to read selected file');

      final bytes = raw is List<int> ? raw : (raw as List).cast<int>();
      final excel = excel_pkg.Excel.decodeBytes(bytes);
      if (excel.tables.isEmpty) throw Exception('No sheet found in Excel file');

      final firstSheetName = excel.tables.keys.first;
      final rows = excel.tables[firstSheetName]?.rows ?? [];
      if (rows.length <= 1) {
        throw Exception('Excel has no data rows');
      }

      final headers = rows.first
          .map((c) => c?.value?.toString().trim() ?? '')
          .toList(growable: false);
      final Map<String, int> headerMap = {
        for (int i = 0; i < headers.length; i++) headers[i]: i,
      };

      String readCell(List<excel_pkg.Data?> row, String key) {
        final idx = headerMap[key];
        if (idx == null || idx >= row.length || row[idx] == null) return '';
        return row[idx]!.value?.toString().trim() ?? '';
      }

      bool parseBool(String raw) {
        final v = raw.toLowerCase();
        return v == 'true' || v == '1' || v == 'yes';
      }

      final categoriesResp = await _api.getCategories(limit: 2000);
      final cats = List<dynamic>.from(categoriesResp['categories'] ?? []);
      final byId = {
        for (final c in cats) c['_id']?.toString() ?? '': c,
      };
      final byName = {
        for (final c in cats) c['name']?.toString().toLowerCase() ?? '': c,
      };

      int created = 0, updated = 0, skipped = 0, failed = 0;
      for (int i = 1; i < rows.length; i++) {
        final row = rows[i];
        final name = readCell(row, 'name');
        if (name.isEmpty) {
          skipped++;
          continue;
        }

        final catIdFromSheet = readCell(row, 'categoryId');
        final catNameFromSheet = readCell(row, 'categoryName');
        dynamic category;
        if (catIdFromSheet.isNotEmpty) {
          category = byId[catIdFromSheet];
        }
        if (category == null && catNameFromSheet.isNotEmpty) {
          category = byName[catNameFromSheet.toLowerCase()];
        }
        if (category == null) {
          skipped++;
          continue;
        }

        final payload = {
          'name': name,
          'sku': readCell(row, 'sku'),
          'categoryId': category['_id']?.toString(),
          'categoryName': category['name']?.toString(),
          'price': double.tryParse(readCell(row, 'price')) ?? 0,
          'stock': int.tryParse(readCell(row, 'stock')) ?? 0,
          'minOrderQuantity':
              int.tryParse(readCell(row, 'minOrderQuantity')) ?? 1,
          'status': readCell(row, 'status').isEmpty
              ? 'In Stock'
              : readCell(row, 'status'),
          'tax': double.tryParse(readCell(row, 'tax')) ?? 0,
          'hsn': readCell(row, 'hsn'),
          'isActive': readCell(row, 'isActive').isEmpty
              ? true
              : parseBool(readCell(row, 'isActive')),
          'subtitle': readCell(row, 'subtitle'),
          'description': readCell(row, 'description'),
          'image': readCell(row, 'image'),
        };

        try {
          final existing = await _api.getProducts(
            search: name,
            categoryId: category['_id']?.toString(),
            limit: 20,
          );
          final existingProducts =
              List<dynamic>.from(existing['products'] ?? []);
          dynamic exact = existingProducts.cast<dynamic>().firstWhere(
                (p) =>
                    (p['name']?.toString().toLowerCase() ==
                        name.toLowerCase()) &&
                    ((p['categoryId'] is Map
                            ? p['categoryId']['_id']?.toString()
                            : p['categoryId']?.toString()) ==
                        category['_id']?.toString()),
                orElse: () => null,
              );

          if (exact != null && exact['_id'] != null) {
            await _api.updateProduct(exact['_id'].toString(), payload);
            updated++;
          } else {
            await _api.createProduct(payload);
            created++;
          }
        } catch (_) {
          failed++;
        }
      }

      await _fetchStats();
      await _tableKey.currentState?.refresh();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Import done: created $created, updated $updated, skipped $skipped, failed $failed',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    // Use passed user/notif if available, else fetch from stats
    final currentUser = widget.user ?? _stats['adminProfile'];
    final currentNotif = widget.notifications ?? _stats['notifications'];

    final totalProducts = _stats['totalProducts']?.toString() ?? '0';
    final inStock = _stats['inStock']?.toString() ?? '0';
    final lowStock = _stats['lowStock']?.toString() ?? '0';
    final outOfStock = _stats['outOfStock']?.toString() ?? '0';

    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(child: Sidebar(activePage: 'Products', isDrawer: true))
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: 'Products')),
          Expanded(
            child: Container(
              color: AppColors.mainBackground,
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DashboardHeader(
                      user: currentUser,
                      notifications: currentNotif,
                      onSearch: (query) {
                        setState(() {
                          _localSearchQuery = query;
                        });
                      },
                    ),
                    const SizedBox(height: 32),
                    if (isMobile)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Inventory Products',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textBlack,
                                ),
                          ),
                          if (isSuperAdmin)
                            Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: ElevatedButton.icon(
                                onPressed: () => _navigateToCreateOrEdit(),
                                icon: const Icon(Icons.add,
                                    color: Colors.white, size: 18),
                                label: const Text('Add New Product',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 13)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.secondary,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      )
                    else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Inventory Products',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textBlack,
                                ),
                          ),
                          if (isSuperAdmin)
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: _isImporting
                                      ? null
                                      : _importProductsFromExcel,
                                  icon: _isImporting
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white),
                                        )
                                      : const Icon(Icons.upload_file,
                                          color: Colors.white),
                                  label: const Text('Import Excel',
                                      style: TextStyle(color: Colors.white)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.deepPurple,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed:
                                      _isExporting ? null : _exportProductsToExcel,
                                  icon: _isExporting
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white),
                                        )
                                      : const Icon(Icons.file_download,
                                          color: Colors.white),
                                  label: const Text('Export Excel',
                                      style: TextStyle(color: Colors.white)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () => _navigateToCreateOrEdit(),
                                  icon:
                                      const Icon(Icons.add, color: Colors.white),
                                  label: const Text('Add New Product',
                                      style: TextStyle(color: Colors.white)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.secondary,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    const SizedBox(height: 24),
                    LayoutBuilder(builder: (context, constraints) {
                      final bool isNarrow = constraints.maxWidth < 800;

                      if (isNarrow) {
                        return GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 1.2,
                          children: [
                            _MiniStatCard(
                                title: 'All Products',
                                value: totalProducts,
                                color: AppColors.primary,
                                isActive: _selectedStatus == 'All',
                                onTap: () =>
                                    setState(() => _selectedStatus = 'All')),
                            _MiniStatCard(
                                title: 'Available Products',
                                value: inStock,
                                color: AppColors.secondary,
                                isActive:
                                    _selectedStatus == 'Available Products',
                                onTap: () => setState(() =>
                                    _selectedStatus = 'Available Products')),
                            _MiniStatCard(
                                title: 'Low Stock',
                                value: lowStock,
                                color: AppColors.accent,
                                isActive: _selectedStatus == 'Low Stock',
                                onTap: () => setState(
                                    () => _selectedStatus = 'Low Stock')),
                            _MiniStatCard(
                                title: 'Out of Stock',
                                value: outOfStock,
                                color: AppColors.error,
                                isActive: _selectedStatus == 'Out of Stock',
                                onTap: () => setState(
                                    () => _selectedStatus = 'Out of Stock')),
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(
                            child: _MiniStatCard(
                                title: 'All Products',
                                value: totalProducts,
                                color: AppColors.primary,
                                isActive: _selectedStatus == 'All',
                                onTap: () =>
                                    setState(() => _selectedStatus = 'All')),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _MiniStatCard(
                                title: 'Available Products',
                                value: inStock,
                                color: AppColors.secondary,
                                isActive:
                                    _selectedStatus == 'Available Products',
                                onTap: () => setState(() =>
                                    _selectedStatus = 'Available Products')),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _MiniStatCard(
                                title: 'Low Stock',
                                value: lowStock,
                                color: AppColors.accent,
                                isActive: _selectedStatus == 'Low Stock',
                                onTap: () => setState(
                                    () => _selectedStatus = 'Low Stock')),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _MiniStatCard(
                                title: 'Out of Stock',
                                value: outOfStock,
                                color: AppColors.error,
                                isActive: _selectedStatus == 'Out of Stock',
                                onTap: () => setState(
                                    () => _selectedStatus = 'Out of Stock')),
                          ),
                        ],
                      );
                    }),
                    const SizedBox(height: 24),
                    ProductTable(
                      key: _tableKey,
                      searchQuery: _localSearchQuery,
                      statusFilter: _selectedStatus,
                      onRefresh: _fetchStats,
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
}

class _MiniStatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;
  final bool isActive;
  final VoidCallback onTap;

  const _MiniStatCard({
    required this.title,
    required this.value,
    required this.color,
    this.isActive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? color : Colors.transparent,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: isActive
                    ? color.withOpacity(0.15)
                    : Colors.black.withOpacity(0.05),
                blurRadius: isActive ? 15 : 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textGray,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
