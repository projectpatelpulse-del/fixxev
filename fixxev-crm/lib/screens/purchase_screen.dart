import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import '../services/pdf_service.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:dropdown_search/dropdown_search.dart';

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

  // New Purchase State
  final _supplierController = TextEditingController();
  final _companyController = TextEditingController();
  final _gstController = TextEditingController();
  final _notesController = TextEditingController();
  List<Map<String, dynamic>> _selectedItems = [];
  List<dynamic> _allProducts = [];
  List<dynamic> _categories = [];
  String _paymentStatus = 'Paid';

  // Purchase History State
  List<dynamic> _purchaseHistory = [];
  Map<String, dynamic>? _adminProfile;
  String _supplierSearchQuery = '';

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
      final profile = await _api.getProfile();
      if (mounted && profile != null) {
        setState(() {
          _adminProfile = profile;
        });
      }
    } catch (e) {
      debugPrint('Error fetching admin profile: $e');
    }
  }

  Future<void> _fetchCategories() async {
    try {
      final response = await _api.getCategories();
      setState(() => _categories = response['categories'] ?? []);
    } catch (e) {
      debugPrint('Error fetching categories: $e');
    }
  }

  Future<void> _fetchProducts() async {
    try {
      final response = await _api.getProducts();
      setState(() => _allProducts = response['products'] ?? []);
    } catch (e) {
      debugPrint('Error fetching products: $e');
    }
  }

  Future<void> _fetchPurchaseHistory() async {
    try {
      final history = await _api.getPurchases();
      setState(() => _purchaseHistory = history);
    } catch (e) {
      debugPrint('Error fetching history: $e');
    }
  }

  void _addItem() {
    showDialog(
      context: context,
      builder: (context) {
        bool isNewProduct = false;
        bool isNewCategory = false;
        String? selectedProductId;
        String? selectedCategoryId;
        String? selectedCategoryName;

        final nameController = TextEditingController();
        final productSearchController = TextEditingController();
        List<dynamic> filteredProducts = [];
        final newCategoryController = TextEditingController();
        final qtyController = TextEditingController(text: '1');
        final costController = TextEditingController(text: '0');
        final sellingPriceController = TextEditingController(text: '0');
        final mrpController = TextEditingController(text: '0');

        return StatefulBuilder(builder: (context, setStateDialog) {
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
                  // Custom Header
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
                        Text(
                          isNewProduct
                              ? 'Purchase New Product'
                              : 'Add Existing Product',
                          style: const TextStyle(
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
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('New Product?',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              Switch(
                                  value: isNewProduct,
                                  activeColor: AppColors.primary,
                                  onChanged: (val) =>
                                      setStateDialog(() => isNewProduct = val)),
                            ],
                          ),
                          const SizedBox(height: 20),
                          if (!isNewProduct) ...[
                            TextField(
                              controller: productSearchController,
                              onChanged: (val) {
                                setStateDialog(() {
                                  filteredProducts = _allProducts
                                      .where((p) => (p['name'] ?? '')
                                          .toString()
                                          .toLowerCase()
                                          .contains(val.toLowerCase()))
                                      .toList();
                                });
                              },
                              decoration: InputDecoration(
                                labelText: 'Search Product',
                                hintText: 'Type product name...',
                                border: const OutlineInputBorder(),
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon:
                                    productSearchController.text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.clear),
                                            onPressed: () {
                                              setStateDialog(() {
                                                productSearchController.clear();
                                                filteredProducts = [];
                                                selectedProductId = null;
                                              });
                                            },
                                          )
                                        : null,
                              ),
                            ),
                            if (filteredProducts.isNotEmpty)
                              Container(
                                margin: const EdgeInsets.only(top: 8),
                                constraints:
                                    const BoxConstraints(maxHeight: 200),
                                decoration: BoxDecoration(
                                  border:
                                      Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ListView.builder(
                                  shrinkWrap: true,
                                  itemCount: filteredProducts.length,
                                  itemBuilder: (context, index) {
                                    final p = filteredProducts[index];
                                    return ListTile(
                                      title: Text(p['name'] ?? 'Unknown'),
                                      subtitle: Text('Rate: ₹${p['price']}'),
                                      onTap: () {
                                        setStateDialog(() {
                                          selectedProductId = p['_id'];
                                          costController.text =
                                              (p['price'] ?? 0).toString();
                                          productSearchController.text =
                                              p['name'] ?? '';
                                          filteredProducts = [];
                                        });
                                      },
                                    );
                                  },
                                ),
                              ),
                            const SizedBox(height: 20),
                            DropdownSearch<dynamic>(
                              items: (String filter, LoadProps? loadProps) =>
                                  _allProducts,
                              itemAsString: (item) => item['name'] ?? 'Unknown',
                              selectedItem: selectedProductId != null
                                  ? _allProducts.cast<dynamic>().firstWhere(
                                      (p) => p['_id'] == selectedProductId,
                                      orElse: () => null)
                                  : null,
                              filterFn: (item, filter) => (item['name'] ?? '')
                                  .toString()
                                  .toLowerCase()
                                  .contains(filter.toLowerCase()),
                              compareFn: (item, selectedItem) =>
                                  item?['_id'] == selectedItem?['_id'],
                              decoratorProps: const DropDownDecoratorProps(
                                decoration: InputDecoration(
                                  labelText: 'Select Product',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                ),
                              ),
                              popupProps: const PopupProps.menu(
                                showSearchBox: false,
                              ),
                              onChanged: (val) {
                                setStateDialog(() {
                                  selectedProductId = val?['_id'];
                                  if (val != null) {
                                    costController.text =
                                        (val['price'] ?? 0).toString();
                                    productSearchController.text =
                                        val['name'] ?? '';
                                  }
                                });
                              },
                            ),
                          ] else ...[
                            TextField(
                              controller: nameController,
                              decoration: const InputDecoration(
                                  labelText: 'Product Name',
                                  border: OutlineInputBorder(),
                                  prefixIcon:
                                      Icon(Icons.shopping_bag_outlined)),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('New Category?',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                Switch(
                                    value: isNewCategory,
                                    activeColor: AppColors.primary,
                                    onChanged: (val) => setStateDialog(
                                        () => isNewCategory = val)),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (isNewCategory)
                              TextField(
                                controller: newCategoryController,
                                decoration: const InputDecoration(
                                    labelText: 'Category Name',
                                    border: OutlineInputBorder(),
                                    prefixIcon: Icon(Icons.category_outlined)),
                              )
                            else
                              DropdownSearch<dynamic>(
                                items: (String filter, LoadProps? loadProps) =>
                                    _categories,
                                itemAsString: (item) =>
                                    item['name'] ?? 'Unknown',
                                filterFn: (item, filter) => (item['name'] ?? '')
                                    .toString()
                                    .toLowerCase()
                                    .contains(filter.toLowerCase()),
                                compareFn: (item, selectedItem) =>
                                    item?['_id'] == selectedItem?['_id'],
                                decoratorProps: const DropDownDecoratorProps(
                                  decoration: InputDecoration(
                                    labelText: 'Category',
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 12),
                                  ),
                                ),
                                popupProps: PopupProps.menu(
                                  showSearchBox: true,
                                  searchFieldProps: TextFieldProps(
                                    decoration: InputDecoration(
                                      hintText: 'Search category...',
                                      prefixIcon: const Icon(Icons.search),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                                onChanged: (val) {
                                  setStateDialog(() {
                                    selectedCategoryId = val?['_id'];
                                    selectedCategoryName = val?['name'];
                                  });
                                },
                              ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: sellingPriceController,
                                    decoration: const InputDecoration(
                                        labelText: 'Selling Price (Rate)',
                                        border: OutlineInputBorder(),
                                        prefixIcon: Icon(
                                            Icons.currency_rupee_outlined)),
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: TextField(
                                    controller: mrpController,
                                    decoration: const InputDecoration(
                                        labelText: 'MRP',
                                        border: OutlineInputBorder(),
                                        prefixIcon: Icon(
                                            Icons.currency_rupee_outlined)),
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: qtyController,
                                  decoration: const InputDecoration(
                                      labelText: 'Quantity',
                                      border: OutlineInputBorder(),
                                      prefixIcon: Icon(Icons.numbers_outlined)),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: TextField(
                                  controller: costController,
                                  decoration: const InputDecoration(
                                      labelText: 'Price',
                                      border: OutlineInputBorder(),
                                      prefixIcon:
                                          Icon(Icons.currency_rupee_outlined)),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Footer Actions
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
                            final qty = int.tryParse(qtyController.text) ?? 0;
                            final cost =
                                double.tryParse(costController.text) ?? 0.0;

                            if (isNewProduct) {
                              if (nameController.text.isEmpty) return;
                              if (!isNewCategory && selectedCategoryId == null)
                                return;
                              if (isNewCategory &&
                                  newCategoryController.text.isEmpty) return;

                              setState(() {
                                _selectedItems.add({
                                  'isNew': true,
                                  'name': nameController.text,
                                  'isNewCategory': isNewCategory,
                                  'newCategoryName': isNewCategory
                                      ? newCategoryController.text
                                      : null,
                                  'categoryId': selectedCategoryId,
                                  'categoryName': isNewCategory
                                      ? newCategoryController.text
                                      : selectedCategoryName,
                                  'price': double.tryParse(
                                          sellingPriceController.text) ??
                                      cost * 1.2,
                                  'mrp': double.tryParse(mrpController.text) ??
                                      cost * 1.5,
                                  'quantity': qty,
                                  'unitCost': cost,
                                  'totalCost': qty * cost,
                                });
                              });
                            } else {
                              if (selectedProductId == null) return;
                              final product = _allProducts.firstWhere(
                                  (p) => p['_id'] == selectedProductId);
                              setState(() {
                                _selectedItems.add({
                                  'productId': selectedProductId,
                                  'name': product['name'],
                                  'quantity': qty,
                                  'unitCost': cost,
                                  'totalCost': qty * cost,
                                });
                              });
                            }
                            Navigator.pop(context);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 32, vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Add Product',
                              style: TextStyle(fontWeight: FontWeight.bold)),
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
                        child: DropdownButtonFormField<String>(
                          value: _paymentStatus,
                          decoration: const InputDecoration(
                              labelText: 'Payment Status',
                              border: OutlineInputBorder()),
                          items: ['Paid', 'Pending', 'Partial']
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
                          child: Text('₹${item['totalCost']}')),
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
                        'Complete Purchase & Update Stock (Total: ₹${_selectedItems.fold(0.0, (sum, i) => sum + i['totalCost'])})'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPurchaseHistory() {
    final filteredHistory = _supplierSearchQuery.isEmpty
        ? _purchaseHistory
        : _purchaseHistory.where((p) {
            final supplierName =
                (p['supplierName'] ?? '').toString().toLowerCase();
            final companyName =
                (p['companyName'] ?? '').toString().toLowerCase();
            final query = _supplierSearchQuery.toLowerCase();
            return supplierName.contains(query) || companyName.contains(query);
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
                                title: Text(
                                  'Purchase ID: ${p['purchaseId'] ?? 'N/A'}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15),
                                ),
                                subtitle: Text(
                                  'Date: ${DateFormat('MMM dd, yyyy').format(DateTime.parse(p['purchaseDate']))} | GST: ${p['gstNumber'] ?? 'N/A'}',
                                  style: TextStyle(
                                      color: Colors.grey[600], fontSize: 13),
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
                                        const SizedBox(height: 8),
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

  void _printInvoice(dynamic p, String title) {
    _showInvoiceDetailsDialog(p, invoiceType: title);
  }

  Future<void> _showInvoiceDetailsDialog(Map<String, dynamic> purchase,
      {String invoiceType = 'All'}) async {
    final invoiceDetailsMap = purchase['invoiceDetails'] is Map
        ? purchase['invoiceDetails'] as Map<String, dynamic>
        : null;

    final invoiceDetails = invoiceDetailsMap?[invoiceType] is Map
        ? invoiceDetailsMap![invoiceType] as Map<String, dynamic>
        : null;

    final nameController = TextEditingController(
        text: invoiceDetails?['name'] ?? purchase['supplierName'] ?? '');
    final emailController = TextEditingController(
        text: invoiceDetails?['email'] ??
            purchase['supplierEmail'] ??
            purchase['companyName'] ??
            'supplier@email.com');
    final phoneController = TextEditingController(
        text: invoiceDetails?['phone'] != null
            ? invoiceDetails!['phone'].toString().replaceAll('+91 ', '')
            : purchase['supplierPhone'] ?? '');
    final discountController = TextEditingController(
        text: invoiceDetails?['discountAmount']?.toString() ?? '0');
    final designationController = TextEditingController(
        text: invoiceDetails?['designation'] ?? 'Managing Director');
    final addressController = TextEditingController(
        text: invoiceDetails?['address'] ??
            purchase['supplierAddress'] ??
            purchase['companyName'] ??
            'No Address Provided');
    final customerGstController = TextEditingController(
        text: invoiceDetails?['customerGst'] ?? purchase['gstNumber'] ?? '');
    final invoiceNumberController = TextEditingController(
        text: invoiceDetails?['invoiceNumber'] ?? purchase['purchaseId'] ?? '');
    // Account Details - 4 separate fields
    final accountingDetails = _adminProfile?['accountingDetails'] ?? {};

    final bankNameController = TextEditingController(
        text:
            invoiceDetails?['bankName'] ?? accountingDetails['bankName'] ?? '');
    final accountNumberController = TextEditingController(
        text: invoiceDetails?['accountNumber'] ??
            accountingDetails['accountNumber'] ??
            '');
    final ifscCodeController = TextEditingController(
        text:
            invoiceDetails?['ifscCode'] ?? accountingDetails['ifscCode'] ?? '');
    final accountNameController = TextEditingController(
        text: invoiceDetails?['accountName'] ??
            accountingDetails['accountHolderName'] ??
            '');

    final items = (purchase['items'] as List<dynamic>?) ?? [];
    final customItems = invoiceDetails?['customItems'] as List<dynamic>?;

    final priceControllers = items.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = entry.value;
      final customItem = (customItems != null && customItems.length > idx)
          ? customItems[idx]
          : null;
      return TextEditingController(
          text: customItem?['price']?.toString() ??
              item['unitCost']?.toString() ??
              '0');
    }).toList();

    final taxControllers = items.asMap().entries.map((entry) {
      final idx = entry.key;
      final customItem = (customItems != null && customItems.length > idx)
          ? customItems[idx]
          : null;
      return TextEditingController(
          text: customItem?['taxPercent']?.toString() ?? '0');
    }).toList();

    final qtyControllers = items.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = entry.value;
      final customItem = (customItems != null && customItems.length > idx)
          ? customItems[idx]
          : null;
      return TextEditingController(
          text: customItem?['quantity']?.toString() ??
              item['quantity']?.toString() ??
              '1');
    }).toList();

    final hsnControllers = items.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = entry.value;
      final customItem = (customItems != null && customItems.length > idx)
          ? customItems[idx]
          : null;
      return TextEditingController(
          text: customItem?['hsnCode'] ?? item['hsn'] ?? '8512');
    }).toList();

    return showDialog(
      context: context,
      builder: (ctx) {
        final bool isDesktop = Responsive.isDesktop(ctx);
        final bool isMobile = Responsive.isMobile(ctx);

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12 : 24, vertical: 24),
          child: Container(
            width: isDesktop ? 800 : (isMobile ? double.infinity : 600),
            constraints:
                BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.9),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary,
                        AppColors.primary.withOpacity(0.85),
                      ],
                    ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.receipt_long,
                            color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        invoiceType == 'PROFORMA INVOICE'
                            ? 'Proforma Details'
                            : 'Purchase Invoice Details',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close, color: Colors.white),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),

                // Content
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Customer Information',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.textBlack,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDialogField(
                                controller: nameController,
                                label: 'Customer Name',
                                icon: Icons.person_outline,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildDialogField(
                                controller: designationController,
                                label: 'Designation',
                                icon: Icons.badge_outlined,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDialogField(
                                controller: emailController,
                                label: 'Customer Email',
                                icon: Icons.alternate_email,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildDialogField(
                                controller: phoneController,
                                label: 'Customer Phone',
                                icon: Icons.phone_android,
                                prefixText: '+91 ',
                                isNumber: true,
                                maxLength: 10,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: _buildDialogField(
                                controller: addressController,
                                label: 'Customer Address',
                                icon: Icons.location_on_outlined,
                                maxLines: 2,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildDialogField(
                                controller: customerGstController,
                                label: 'GSTIN (Optional)',
                                icon: Icons.assignment_outlined,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        const Text(
                          'Invoice Settings',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.textBlack,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDialogField(
                                controller: invoiceNumberController,
                                label: 'Invoice Number',
                                icon: Icons.numbers,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildDialogField(
                                controller: discountController,
                                label: 'Discount Amount',
                                icon: Icons.discount_outlined,
                                isNumber: true,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Account Details',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.textBlack,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDialogField(
                                controller: bankNameController,
                                label: 'Bank Name',
                                icon: Icons.account_balance_outlined,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildDialogField(
                                controller: accountNameController,
                                label: 'Account Name',
                                icon: Icons.person_outline,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDialogField(
                                controller: accountNumberController,
                                label: 'Account Number',
                                icon: Icons.pin_outlined,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildDialogField(
                                controller: ifscCodeController,
                                label: 'IFSC Code',
                                icon: Icons.code_outlined,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        const Row(
                          children: [
                            Icon(Icons.shopping_bag_outlined,
                                size: 18, color: AppColors.primary),
                            SizedBox(width: 8),
                            Text(
                              'Item Prices',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppColors.textBlack,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: items.length,
                          separatorBuilder: (ctx, idx) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: AppColors.primary.withOpacity(0.08)),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.02),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withOpacity(0.08),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: const Icon(
                                          Icons.inventory_2_outlined,
                                          size: 20,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item['name'] ?? 'Item',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                color: AppColors.textBlack,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'SKU: ${item['productId'] ?? "N/A"}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.textGray,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        flex: 2,
                                        child: _buildDialogField(
                                          controller: hsnControllers[index],
                                          label: 'HSN',
                                          icon: Icons.numbers,
                                          isCompact: true,
                                          showIcon: false,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _buildDialogField(
                                          controller: qtyControllers[index],
                                          label: 'Qty',
                                          icon: Icons.numbers,
                                          isNumber: true,
                                          isCompact: true,
                                          showIcon: false,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        flex: 2,
                                        child: _buildDialogField(
                                          controller: priceControllers[index],
                                          label: 'Price',
                                          icon: Icons.currency_rupee,
                                          prefixText: '₹',
                                          isNumber: true,
                                          isCompact: true,
                                          showIcon: false,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _buildDialogField(
                                          controller: taxControllers[index],
                                          label: 'Tax%',
                                          icon: Icons.percent,
                                          isNumber: true,
                                          isCompact: true,
                                          showIcon: false,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // Actions
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(24),
                      bottomRight: Radius.circular(24),
                    ),
                    border: Border(top: BorderSide(color: Colors.grey[200]!)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel',
                            style: TextStyle(
                                color: AppColors.textGray,
                                fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () async {
                          final details = {
                            'invoiceNumber': invoiceNumberController.text,
                            'discountAmount':
                                double.tryParse(discountController.text) ?? 0.0,
                            'name': nameController.text,
                            'designation': designationController.text,
                            'email': emailController.text,
                            'phone': phoneController.text,
                            'address': addressController.text,
                            'customerGst': customerGstController.text.isEmpty
                                ? null
                                : customerGstController.text,
                            'bankName': bankNameController.text,
                            'accountNumber': accountNumberController.text,
                            'ifscCode': ifscCodeController.text,
                            'accountName': accountNameController.text,
                            'customItems': List.generate(items.length, (idx) {
                              return {
                                'productId': items[idx]['productId'] ?? '',
                                'name': items[idx]['name'] ?? '',
                                'hsnCode': hsnControllers[idx].text,
                                'quantity':
                                    int.tryParse(qtyControllers[idx].text) ?? 1,
                                'price': double.tryParse(
                                        priceControllers[idx].text) ??
                                    0.0,
                                'taxPercent':
                                    double.tryParse(taxControllers[idx].text) ??
                                        0.0,
                              };
                            }),
                          };

                          try {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Saving details...')),
                            );
                            await _api
                                .savePurchaseInvoiceDetails(purchase['_id'], {
                              'invoiceType': invoiceType,
                              'details': details,
                            });
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Saved successfully!'),
                                backgroundColor: Colors.green,
                              ),
                            );
                            _fetchPurchaseHistory(); // Refresh table
                          } catch (e) {
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to save: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueGrey,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.save, size: 20),
                        label: const Text('Save Fields',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _downloadPdf(
                            purchase,
                            title: invoiceType,
                            name: nameController.text,
                            designation: designationController.text,
                            email: emailController.text,
                            phone: '+91 ${phoneController.text}',
                            address: addressController.text,
                            discount:
                                double.tryParse(discountController.text) ?? 0.0,
                            taxPercents: taxControllers
                                .map((c) => double.tryParse(c.text) ?? 0.0)
                                .toList(),
                            customPrices: priceControllers
                                .map((c) => double.tryParse(c.text) ?? 0.0)
                                .toList(),
                            customQuantities: qtyControllers
                                .map((c) => int.tryParse(c.text) ?? 1)
                                .toList(),
                            customHsnCodes:
                                hsnControllers.map((c) => c.text).toList(),
                            customerGst: customerGstController.text,
                            invoiceNumber: invoiceNumberController.text,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.receipt_outlined, size: 20),
                        label: const Text('Purchase',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDialogField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isNumber = false,
    bool isCompact = false,
    bool showIcon = true,
    int? maxLength,
    int maxLines = 1,
    String? prefixText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isCompact) ...[
          Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                  color: AppColors.textGray)),
          const SizedBox(height: 8),
        ],
        TextField(
          controller: controller,
          maxLength: maxLength,
          maxLines: maxLines,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            counterText: "",
            labelText: isCompact ? label : null,
            prefixIcon: showIcon
                ? Icon(icon, size: 18)
                : (prefixText != null
                    ? Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(prefixText,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textBlack)),
                      )
                    : null),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  Future<void> _downloadPdf(Map<String, dynamic> purchase,
      {required String title,
      String? name,
      String? designation,
      String? email,
      String? phone,
      String? address,
      double discount = 0.0,
      List<double>? taxPercents,
      List<double>? customPrices,
      List<int>? customQuantities,
      List<String>? customHsnCodes,
      String? customerGst,
      String? invoiceNumber}) async {
    try {
      final items = (purchase['items'] as List<dynamic>?) ?? [];
      double subtotal = 0;
      double totalTax = 0;

      final pdfItems = List.generate(items.length, (index) {
        final item = items[index];
        final price = (customPrices != null && customPrices.length > index)
            ? customPrices[index]
            : (double.tryParse(item['unitCost']?.toString() ?? '0') ?? 0.0);
        final qty =
            (customQuantities != null && customQuantities.length > index)
                ? customQuantities[index]
                : ((item['quantity'] as num?)?.toInt() ?? 0);
        final itemTotal = price * qty;
        subtotal += itemTotal;

        final itemTaxRate = (taxPercents != null && taxPercents.length > index)
            ? taxPercents[index]
            : 0.0;
        final itemTax = itemTotal * (itemTaxRate / 100);
        totalTax += itemTax;

        return {
          'name': item['name'] ?? 'Product',
          'price': price.toStringAsFixed(2),
          'qty': qty,
          'total': itemTotal.toStringAsFixed(2),
          'taxPercent': itemTaxRate,
          'hsn': (customHsnCodes != null && customHsnCodes.length > index)
              ? customHsnCodes[index]
              : '8512',
        };
      });

      final total = (subtotal - discount) + totalTax;

      final data = {
        'invoiceNumber': invoiceNumber ?? purchase['purchaseId'],
        'date': DateFormat('dd/MM/yyyy')
            .format(DateTime.parse(purchase['purchaseDate'])),
        'customerName': name ?? purchase['supplierName'],
        'customerTitle': designation ?? 'Managing Director',
        'customerGst': customerGst ?? purchase['gstNumber'],
        'customerAddress': address ?? 'Purchase Record',
        'customerEmail': email ?? 'supplier@email.com',
        'customerPhone': phone ?? '',
        'subtotal': subtotal.toStringAsFixed(2),
        'discount': discount.toStringAsFixed(2),
        'totalAmount': total.toStringAsFixed(2),
        'items': pdfItems,
      };

      final pdfBytes =
          await PdfService().generatePurchaseInvoice(data, title: title);
      await Printing.layoutPdf(onLayout: (format) => pdfBytes);
    } catch (e) {
      debugPrint('Error generating PDF: $e');
    }
  }
}

class _InvoiceButton extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onPressed;

  const _InvoiceButton(
      {required this.title, required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(title, style: const TextStyle(fontSize: 12)),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
