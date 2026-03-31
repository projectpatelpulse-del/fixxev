import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:universal_html/html.dart' as html;
import 'package:flutter/foundation.dart' show kIsWeb;
import '../services/excel_service.dart';

class PurchaseScreen extends StatefulWidget {
  const PurchaseScreen({super.key});

  @override
  State<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends State<PurchaseScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _api = ApiService();
  late TabController _tabController;
  bool _isLoading = false;
  final ExcelService _excelService = ExcelService();
  bool _isExporting = false;

  // New Purchase State
  final _supplierController = TextEditingController();
  final _companyController = TextEditingController();
  final _gstController = TextEditingController();
  final _invoiceController = TextEditingController();
  final _notesController = TextEditingController();
  List<Map<String, dynamic>> _selectedItems = [];
  List<dynamic> _allProducts = [];
  List<dynamic> _categories = [];
  String _paymentStatus = 'Paid';

  // Purchase History State
  List<dynamic> _purchaseHistory = [];
  Map<String, dynamic>? _adminProfile;
  String _supplierSearchQuery = '';
  String _historyPaymentFilter = 'All';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadSessionInfo();
    _fetchProducts();
    _fetchCategories();
    _fetchPurchaseHistory();
  }

  Future<void> _loadSessionInfo() async {
    try {
      if (_adminProfile == null) {
        final profile = await _api.getProfile();
        if (mounted && profile != null) {
          setState(() {
            _adminProfile = profile;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching admin profile: $e');
    }
  }


  Future<void> _fetchCategories() async {
    try {
      final response = await _api.getCategories(limit: 1000);
      if (mounted) setState(() => _categories = response['categories'] ?? []);
    } catch (e) {
      debugPrint('Error fetching categories: $e');
    }
  }

  Future<void> _fetchProducts() async {
    try {
      final response = await _api.getProducts(limit: 1000);
      if (mounted) setState(() => _allProducts = response['products'] ?? []);
    } catch (e) {
      debugPrint('Error fetching products: $e');
    }
  }

  Future<void> _fetchPurchaseHistory() async {
    try {
      final history = await _api.getPurchases();
      if (mounted) setState(() => _purchaseHistory = history);
    } catch (e) {
      debugPrint('Error fetching history: $e');
    }
  }

  void _addItem() {
    showDialog(
      context: context,
      builder: (context) {
        String? selectedProductId;
        String? searchCategoryId;

        final qtyController = TextEditingController(text: '1');
        final costController = TextEditingController(text: '0');
        final taxController = TextEditingController(text: '0');

        return StatefulBuilder(builder: (context, setStateDialog) {
          // Resolve selected category name for fallback name-matching
          final selectedCat = searchCategoryId == null
              ? null
              : _categories.cast<dynamic>().firstWhere(
                  (c) => c['_id']?.toString() == searchCategoryId,
                  orElse: () => null);
          final selectedCatName =
              selectedCat?['name']?.toString().toLowerCase();

          final filteredProducts = searchCategoryId == null
              ? List<dynamic>.from(_allProducts)
              : _allProducts.where((p) {
                  final pCatId = p['categoryId']?.toString();
                  if (pCatId != null && pCatId == searchCategoryId) return true;
                  final pCatName = p['categoryName']?.toString().toLowerCase();
                  if (selectedCatName != null &&
                      pCatName != null &&
                      pCatName == selectedCatName) return true;
                  return false;
                }).toList();

          return Dialog(
            backgroundColor: Colors.transparent,
            child: Container(
              width: 600,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  )
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 20),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.add_shopping_cart,
                            color: Colors.white, size: 24),
                        const SizedBox(width: 12),
                        const Text(
                          'Add Product to Purchase',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ],
                    ),
                  ),

                  // Body
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Step 1: Category Filter
                          const Text('Filter by Category (Optional)',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: AppColors.textGray)),
                          const SizedBox(height: 8),
                          DropdownSearch<dynamic>(
                            items: (String filter, LoadProps? loadProps) =>
                                _categories,
                            itemAsString: (item) => item['name'] ?? 'Unknown',
                            filterFn: (item, filter) =>
                                (item['name'] ?? '')
                                    .toString()
                                    .toLowerCase()
                                    .contains(filter.toLowerCase()),
                            compareFn: (item, selectedItem) =>
                                item?['_id'] == selectedItem?['_id'],
                            decoratorProps: DropDownDecoratorProps(
                              decoration: InputDecoration(
                                hintText: 'All Categories',
                                prefixIcon: const Icon(
                                    Icons.category_outlined,
                                    size: 20,
                                    color: AppColors.primary),
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                              ),
                            ),
                            popupProps: const PopupProps.menu(
                                showSearchBox: true),
                            onChanged: (val) {
                              setStateDialog(() {
                                searchCategoryId = val?['_id'];
                                selectedProductId = null;
                                costController.text = '0';
                                taxController.text = '0';
                              });
                            },
                          ),
                          const SizedBox(height: 20),

                          // Step 2: Product Select (filtered by category)
                          const Text('Select Product',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: AppColors.textGray)),
                          const SizedBox(height: 8),
                          DropdownSearch<dynamic>(
                            key: ValueKey(searchCategoryId),
                            items: (String filter, LoadProps? loadProps) =>
                                filteredProducts,
                            itemAsString: (item) => item['name'] ?? 'Unknown',
                            selectedItem: selectedProductId != null
                                ? _allProducts.cast<dynamic>().firstWhere(
                                    (p) => p['_id'] == selectedProductId,
                                    orElse: () => null)
                                : null,
                            filterFn: (item, filter) =>
                                (item['name'] ?? '')
                                    .toString()
                                    .toLowerCase()
                                    .contains(filter.toLowerCase()),
                            compareFn: (item, selectedItem) =>
                                item?['_id'] == selectedItem?['_id'],
                            decoratorProps: DropDownDecoratorProps(
                              decoration: InputDecoration(
                                hintText: 'Search & Select Product',
                                prefixIcon: const Icon(
                                    Icons.inventory_2_outlined,
                                    size: 20,
                                    color: AppColors.primary),
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                              ),
                            ),
                            popupProps: const PopupProps.menu(
                                showSearchBox: true),
                            onChanged: (val) {
                              setStateDialog(() {
                                selectedProductId = val?['_id'];
                                if (val != null) {
                                  costController.text =
                                      (val['price'] ?? 0).toString();
                                  taxController.text =
                                      (val['tax'] ?? 0).toString();
                                }
                              });
                            },
                          ),

                          const SizedBox(height: 24),
                          const Divider(),
                          const SizedBox(height: 16),

                          // Step 3: Qty / Cost / Tax
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: qtyController,
                                  decoration: InputDecoration(
                                    labelText: 'Quantity',
                                    prefixIcon:
                                        const Icon(Icons.numbers_outlined),
                                    border: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: costController,
                                  decoration: InputDecoration(
                                    labelText: 'Cost Price',
                                    prefixIcon: const Icon(
                                        Icons.currency_rupee_outlined),
                                    border: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: taxController,
                                  decoration: InputDecoration(
                                    labelText: 'Tax (%)',
                                    prefixIcon: const Icon(Icons.percent),
                                    border: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Footer
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel',
                              style: TextStyle(color: AppColors.textGray)),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton(
                          onPressed: () {
                            if (selectedProductId == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Please select a product')),
                              );
                              return;
                            }
                            final qty =
                                int.tryParse(qtyController.text) ?? 1;
                            final cost =
                                double.tryParse(costController.text) ?? 0.0;
                            final tax =
                                double.tryParse(taxController.text) ?? 0.0;
                            final product = _allProducts.firstWhere(
                                (p) => p['_id'] == selectedProductId);
                            setState(() {
                              _selectedItems.add({
                                'productId': selectedProductId,
                                'name': product['name'],
                                'quantity': qty,
                                'unitCost': cost,
                                'tax': tax,
                                'totalCost': (qty * cost) * (1 + tax / 100),
                              });
                            });
                            Navigator.pop(context);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 32, vertical: 16),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Add Product',
                              style:
                                  TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }

  Future<void> _submitPurchase() async {
    if (_supplierController.text.isEmpty || _selectedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please add supplier and at least one item')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      double total =
          _selectedItems.fold(0, (sum, item) => sum + item['totalCost']);

      final purchaseData = {
        'supplierName': _supplierController.text,
        'companyName': _companyController.text,
        'gstNumber': _gstController.text,
        'invoiceNumber': _invoiceController.text,
        'items': _selectedItems,
        'totalAmount': total,
        'paymentStatus': _paymentStatus,
        'notes': _notesController.text,
      };

      await _api.recordPurchase(purchaseData);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Purchase recorded and Inventory updated!'),
            backgroundColor: Colors.green),
      );

      // Reset Form
      setState(() {
        _selectedItems.clear();
        _supplierController.clear();
        _companyController.clear();
        _gstController.clear();
        _invoiceController.clear();
        _notesController.clear();
        _tabController.animateTo(1); // Switch to history
      });
      _fetchPurchaseHistory();
      _fetchProducts(); // Refresh product list in case new ones were added
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _exportHistoryToExcel() async {
    if (_purchaseHistory.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No purchase history to export')),
      );
      return;
    }

    setState(() => _isExporting = true);
    try {
      final bytes = await _excelService.exportPurchaseHistory(_purchaseHistory);

      if (kIsWeb) {
        final blob = html.Blob([bytes]);
        final url = html.Url.createObjectUrlFromBlob(blob);
        html.AnchorElement(href: url)
          ..setAttribute("download",
              "Purchase_History_${DateFormat('dd_MM_yyyy_HHmm').format(DateTime.now())}.xlsx")
          ..click();
        html.Url.revokeObjectUrl(url);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Excel history downloaded successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Excel export is currently optimized for Web.'),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Export failed: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(
              child: Sidebar(activePage: 'Inventory', isDrawer: true))
          : null,
      body: Row(
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: 'Inventory')),
          Expanded(
            child: Column(
              children: [
                const DashboardHeader(),
                TabBar(
                  controller: _tabController,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textGray,
                  indicatorColor: AppColors.primary,
                  tabs: const [
                    Tab(
                        text: 'New Purchase Entry',
                        icon: Icon(Icons.add_shopping_cart)),
                    Tab(text: 'Purchase History', icon: Icon(Icons.history)),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildNewPurchaseEntry(),
                      _buildPurchaseHistory(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNewPurchaseEntry() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Supplier & Basic Info',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _supplierController,
                          decoration: const InputDecoration(
                            labelText: 'Supplier Name',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.person),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: _companyController,
                          decoration: const InputDecoration(
                            labelText: 'Company Name',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.business),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _gstController,
                          decoration: const InputDecoration(
                            labelText: 'GST Number',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.receipt_long),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: _invoiceController,
                          decoration: const InputDecoration(
                            labelText: 'Invoice Number',
                            hintText: 'e.g. INV-2024-001',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.tag_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _paymentStatus,
                          decoration: const InputDecoration(
                              labelText: 'Payment Status',
                              border: OutlineInputBorder()),
                          items: ['Paid', 'Pending']
                              .map((s) =>
                                  DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (v) => setState(() => _paymentStatus = v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _notesController,
                    decoration: const InputDecoration(
                        labelText: 'Notes/Reference',
                        border: OutlineInputBorder()),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Purchase Items',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ElevatedButton.icon(
                onPressed: _addItem,
                icon: const Icon(Icons.add),
                label: const Text('Add Product'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_selectedItems.isEmpty)
            const Center(
                child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Text('No products added yet')))
          else
            Table(
              border: TableBorder.all(color: Colors.grey[300]!),
              columnWidths: const {
                0: FlexColumnWidth(3),
                1: FixedColumnWidth(80),
                2: FixedColumnWidth(100),
                3: FixedColumnWidth(120),
                4: FixedColumnWidth(60),
              },
              children: [
                TableRow(
                  decoration: BoxDecoration(color: Colors.grey[100]),
                  children: const [
                    Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Product Name',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                    Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Qty',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                    Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Price',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                    Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Tax (%)',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                    Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Total',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                    Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Remove',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                  ],
                ),
                ..._selectedItems.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  return TableRow(
                    children: [
                      Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(item['name'])),
                      Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(item['quantity'].toString())),
                      Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text('₹${item['unitCost']}')),
                      Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text('${item['tax']}%')),
                      Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text('₹${item['totalCost'].toStringAsFixed(2)}')),
                      IconButton(
                          icon: const Icon(Icons.delete,
                              color: Colors.red, size: 20),
                          onPressed: () =>
                              setState(() => _selectedItems.removeAt(index))),
                    ],
                  );
                }),
              ],
            ),
          const SizedBox(height: 32),
          if (_selectedItems.isNotEmpty)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitPurchase,
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        'Complete Purchase & Update Stock (Total: ₹${_selectedItems.fold(0.0, (sum, i) => sum + i['totalCost']).toStringAsFixed(2)})'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPurchaseHistory() {
    final filteredHistory = _purchaseHistory.where((p) {
      final supplierName = (p['supplierName'] ?? '').toString().toLowerCase();
      final companyName = (p['companyName'] ?? '').toString().toLowerCase();
      final query = _supplierSearchQuery.toLowerCase();
      final matchesSearch =
          supplierName.contains(query) || companyName.contains(query);

      final matchesPayment = _historyPaymentFilter == 'All' ||
          (p['paymentStatus']?.toString() == _historyPaymentFilter);

      return matchesSearch && matchesPayment;
    }).toList();

    // Group by supplier
    final Map<String, List<dynamic>> groupedHistory = {};
    for (var p in filteredHistory) {
      final supplierName = p['supplierName'] ?? 'Unknown Supplier';
      final companyName =
          p['companyName'] != null && p['companyName'].toString().isNotEmpty
              ? p['companyName']
              : '';
      final key = companyName.isNotEmpty
          ? '$supplierName ($companyName)'
          : supplierName;
      if (!groupedHistory.containsKey(key)) {
        groupedHistory[key] = [];
      }
      groupedHistory[key]!.add(p);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(24.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    labelText: 'Search by Supplier or Company Name',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _supplierSearchQuery = value;
                    });
                  },
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: _isExporting ? null : _exportHistoryToExcel,
                icon: _isExporting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.file_download),
                label: const Text('Download History (Excel)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[700],
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
        // Payment Status Tabs
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              _buildFilterTab('All'),
              const SizedBox(width: 12),
              _buildFilterTab('Paid'),
              const SizedBox(width: 12),
              _buildFilterTab('Pending'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: groupedHistory.isEmpty
              ? const Center(child: Text('No purchase history found'))
              : ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  itemCount: groupedHistory.length,
                  itemBuilder: (context, index) {
                    final key = groupedHistory.keys.elementAt(index);
                    final purchases = groupedHistory[key]!;
                    final totalAmountForSupplier = purchases.fold<double>(
                        0.0,
                        (sum, p) =>
                            sum +
                            (double.tryParse(p['totalAmount'].toString()) ??
                                0.0));

                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: ExpansionTile(
                        initiallyExpanded: groupedHistory.length == 1,
                        title: Text(
                          key,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        subtitle: Text(
                          'Total Purchases: ${purchases.length}',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        trailing: Text(
                          '₹${totalAmountForSupplier.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                              fontSize: 16),
                        ),
                        children: purchases.map((p) {
                          final globalIndex = _purchaseHistory.indexOf(p);
                          final rank = globalIndex != -1
                              ? _purchaseHistory.length - globalIndex
                              : 0;

                          return Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16.0, vertical: 6.0),
                            child: Card(
                              elevation: 1,
                              color: Colors.grey[50],
                              margin: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                              child: ExpansionTile(
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    rank.toString().padLeft(2, '0'),
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  'Purchase ID: ${p['purchaseId'] ?? 'N/A'}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15),
                                ),
                                subtitle: Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'Date: ${DateFormat('dd-MM-yyyy').format(DateTime.parse(p['purchaseDate']))} | GST: ${p['gstNumber'] ?? 'N/A'} | Invoice: ${p['invoiceNumber']?.toString().isNotEmpty == true ? p['invoiceNumber'] : 'N/A'}',
                                      style: TextStyle(
                                          color: Colors.grey[600], fontSize: 13),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: (p['paymentStatus'] == 'Paid'
                                                ? Colors.green
                                                : Colors.orange)
                                            .withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: (p['paymentStatus'] == 'Paid'
                                                  ? Colors.green
                                                  : Colors.orange)
                                              .withOpacity(0.3),
                                        ),
                                      ),
                                      child: Text(
                                        (p['paymentStatus'] ?? 'PENDING')
                                            .toString()
                                            .toUpperCase(),
                                        style: TextStyle(
                                          color: p['paymentStatus'] == 'Paid'
                                              ? Colors.green[700]
                                              : Colors.orange[700],
                                          fontWeight: FontWeight.bold,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                trailing: Text(
                                  '₹${p['totalAmount']}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                      fontSize: 15),
                                ),
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text('Itemized Details',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.primary)),
                                        const SizedBox(height: 12),
                                        Table(
                                          columnWidths: const {
                                            0: FlexColumnWidth(2),
                                            1: FixedColumnWidth(60),
                                            2: FixedColumnWidth(100),
                                            3: FixedColumnWidth(100),
                                          },
                                          border: TableBorder(
                                              horizontalInside: BorderSide(
                                                  color: Colors.grey[200]!)),
                                          children: [
                                            TableRow(
                                              children: [
                                                Text('Product Name',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color:
                                                            Colors.grey[700])),
                                                Text('Qty',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color:
                                                            Colors.grey[700])),
                                                Text('Unit Price',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color:
                                                            Colors.grey[700])),
                                                Text('Subtotal',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color:
                                                            Colors.grey[700])),
                                              ],
                                            ),
                                            ...(p['items'] as List).map((it) =>
                                                TableRow(
                                                  children: [
                                                    Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                vertical: 10),
                                                        child: Text(
                                                            '${it['name']}')),
                                                    Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                vertical: 10),
                                                        child: Text(
                                                            '${it['quantity']}')),
                                                    Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                vertical: 10),
                                                        child: Text(
                                                            '₹${it['unitCost']}')),
                                                    Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                vertical: 10),
                                                        child: Text(
                                                            '₹${it['totalCost']}')),
                                                  ],
                                                )),
                                          ],
                                        ),
                                        const Divider(),
                                        if (p['notes'] != null &&
                                            p['notes'].toString().isNotEmpty)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(top: 8.0),
                                            child: Text('Notes: ${p['notes']}',
                                                style: const TextStyle(
                                                    fontStyle:
                                                        FontStyle.italic)),
                                          ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 12, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: (p['paymentStatus'] == 'Paid'
                                                        ? Colors.green
                                                        : Colors.orange)
                                                    .withOpacity(0.1),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                'Status: ${p['paymentStatus']}',
                                                style: TextStyle(
                                                    color:
                                                        p['paymentStatus'] == 'Paid'
                                                            ? Colors.green
                                                            : Colors.orange,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12),
                                              ),
                                            ),
                                            if ((p['invoiceNumber'] ?? '').toString().isNotEmpty) ...[
                                              const SizedBox(width: 10),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 12, vertical: 6),
                                                decoration: BoxDecoration(
                                                  color: Colors.indigo.withOpacity(0.08),
                                                  borderRadius: BorderRadius.circular(8),
                                                  border: Border.all(
                                                      color: Colors.indigo.withOpacity(0.2)),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    const Icon(Icons.tag_outlined,
                                                        size: 14,
                                                        color: Colors.indigo),
                                                    const SizedBox(width: 5),
                                                    Text(
                                                      'Invoice: ${p['invoiceNumber']}',
                                                      style: const TextStyle(
                                                          color: Colors.indigo,
                                                          fontWeight: FontWeight.bold,
                                                          fontSize: 12),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                            const Spacer(),
                                          ],
                                        ),
                                      ],
                                    ),
                                  )
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }


  Widget _buildFilterTab(String status) {
    final bool isSelected = _historyPaymentFilter == status;
    Color activeColor;
    switch (status) {
      case 'Paid':
        activeColor = Colors.green;
        break;
      case 'Pending':
        activeColor = Colors.orange;
        break;
      default:
        activeColor = AppColors.primary;
    }

    return InkWell(
      onTap: () => setState(() => _historyPaymentFilter = status),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? activeColor : Colors.grey[300]!,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                      color: activeColor.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4))
                ]
              : null,
        ),
        child: Text(
          status,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey[600],
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

