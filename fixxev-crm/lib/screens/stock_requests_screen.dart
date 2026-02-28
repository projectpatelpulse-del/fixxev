import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import '../widgets/create_order_dialog.dart';
import '../widgets/order_dialogs.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StockRequestsScreen extends StatefulWidget {
  const StockRequestsScreen({super.key});

  @override
  State<StockRequestsScreen> createState() => _StockRequestsScreenState();
}

class _StockRequestsScreenState extends State<StockRequestsScreen> {
  final ApiService _api = ApiService();
  bool _isLoading = true;
  List<dynamic> _stockRequests = [];
  List<dynamic> _products = [];
  List<dynamic> _categories = [];
  String _role = 'warehouse_admin';
  String? _myWarehouseId;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await _loadSessionInfo();
    await _loadData();
  }

  Future<void> _loadSessionInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _role = prefs.getString('role') ?? 'warehouse_admin';
      _myWarehouseId = prefs.getString('warehouseId');
    });
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final stockRequests = await _api.getStockRequests();
      final orders = await _api.getOrders();
      final products = await _api.getProducts();
      final categories = await _api.getCategories();

      // Normalize Stock Requests
      final normalizedRequests = stockRequests.map((r) {
        final Map<String, dynamic> req = Map<String, dynamic>.from(r);
        req['entryType'] = 'Stock Request';
        return req;
      }).toList();

      // Normalize and filter Orders
      final normalizedOrders = orders.where((o) {
        if (_role == 'warehouse_admin') {
          return o['type'] == 'Purchase' &&
              (o['warehouseId'] == _myWarehouseId ||
                  (o['warehouseId'] is Map &&
                      o['warehouseId']['_id'] == _myWarehouseId));
        }
        return o['type'] == 'Purchase';
      }).map((o) {
        final Map<String, dynamic> order = Map<String, dynamic>.from(o);
        order['entryType'] = 'Order';
        return order;
      }).toList();

      final List<dynamic> combined = [
        ...normalizedRequests,
        ...normalizedOrders
      ];

      // Sort by date desc
      combined.sort((a, b) {
        final dateA = DateTime.tryParse(a['createdAt'] ?? '') ?? DateTime(2000);
        final dateB = DateTime.tryParse(b['createdAt'] ?? '') ?? DateTime(2000);
        return dateB.compareTo(dateA);
      });

      setState(() {
        _products = products;
        _categories = categories;
        _stockRequests = combined;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading data: $e');
      setState(() => _isLoading = false);
    }
  }

  void _showCreateOrderDialog() {
    CreateOrderDialog.show(
      context: context,
      apiService: _api,
      categories: _categories,
      warehouseId: _myWarehouseId,
      onOrderCreated: () {
        _loadData();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(
              child: Sidebar(activePage: 'Stock Requests', isDrawer: true))
          : null,
      body: Row(
        children: [
          if (isDesktop)
            const SizedBox(
                width: 250, child: Sidebar(activePage: 'Stock Requests')),
          Expanded(
            child: Container(
              color: AppColors.mainBackground,
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.all(isMobile ? 16 : 24),
                    child: const DashboardHeader(),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Stock Requests',
                                style: TextStyle(
                                  fontSize: isMobile ? 24 : 32,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textBlack,
                                ),
                              ),
                              if (_role == 'warehouse_admin')
                                Row(
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: _showCreateOrderDialog,
                                      icon: const Icon(Icons.add_shopping_cart,
                                          size: 20),
                                      label: const Text('Create Order'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.secondary,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 12),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10)),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    ElevatedButton.icon(
                                      onPressed: _showCreateRequestDialog,
                                      icon: const Icon(Icons.add, size: 20),
                                      label: const Text('Create Request'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 12),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10)),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Expanded(
                          child: _isLoading
                              ? const Center(child: CircularProgressIndicator())
                              : _buildStockRequestsList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockRequestsList() {
    if (_stockRequests.isEmpty) {
      return const Center(child: Text('No requests or orders found'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _stockRequests.length,
      itemBuilder: (context, index) {
        final item = _stockRequests[index];
        final bool isOrder = item['entryType'] == 'Order';
        final status = item['status'] ?? 'Pending';

        if (isOrder) {
          final orderId = item['orderId'] ?? 'N/A';
          final customer = item['customerName'] ?? 'Unknown';
          final List items = item['items'] ?? [];
          final total = item['totalAmount'] ?? 0;

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey[200]!),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.teal.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.shopping_bag_outlined,
                      color: Colors.teal),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Order #$orderId',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.teal.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text('PURCHASE',
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.teal)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text('Customer: $customer',
                          style: const TextStyle(
                              color: AppColors.textGray, fontSize: 13)),
                      const SizedBox(height: 2),
                      Text('${items.length} items • ₹$total',
                          style: const TextStyle(
                              color: AppColors.textGray,
                              fontSize: 12,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildRequestStatusChip(status),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () {
                        OrderDialogs.showOrderDetail(
                          context: context,
                          order: item,
                        );
                      },
                      child: const Text('View Details',
                          style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        // Regular Stock Request
        final product = item['productId'] ?? {};
        final warehouse = item['warehouseId'] ?? {};

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[200]!),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.assignment_outlined,
                    color: AppColors.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(product['name'] ?? 'Unknown Product',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text('REQUEST',
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Warehouse: ${warehouse['name'] ?? 'Unknown'}',
                        style: const TextStyle(
                            color: AppColors.textGray, fontSize: 13)),
                    if (item['notes'] != null && item['notes'].isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('Notes: ${item['notes']}',
                          style: const TextStyle(
                              color: AppColors.textGray,
                              fontSize: 12,
                              fontStyle: FontStyle.italic)),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Quantity: ${item['quantity']}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 8),
                  _buildRequestStatusChip(status),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRequestStatusChip(String status) {
    Color color = Colors.grey;
    switch (status) {
      case 'Pending':
      case 'Processing':
        color = Colors.orange;
        break;
      case 'Approved':
        color = Colors.blue;
        break;
      case 'Shipped':
        color = Colors.purple;
        break;
      case 'Completed':
        color = Colors.green;
        break;
      case 'Rejected':
      case 'Cancelled':
        color = Colors.red;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(status,
          style: TextStyle(
              color: color, fontWeight: FontWeight.bold, fontSize: 11)),
    );
  }

  void _showCreateRequestDialog() {
    String? selectedProductId;
    final quantityController = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Create Stock Request'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Select Product'),
                isExpanded: true,
                value: selectedProductId,
                items: _products.map((p) {
                  return DropdownMenuItem<String>(
                    value: p['_id'],
                    child: Text(
                      p['name'] ?? 'Unknown',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (val) =>
                    setStateDialog(() => selectedProductId = val),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: quantityController,
                decoration: const InputDecoration(labelText: 'Quantity'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: notesController,
                decoration:
                    const InputDecoration(labelText: 'Notes (Optional)'),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: selectedProductId == null
                  ? null
                  : () async {
                      try {
                        if (quantityController.text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Please enter quantity')),
                          );
                          return;
                        }
                        await _api.createStockRequest(
                          selectedProductId!,
                          int.parse(quantityController.text),
                          notesController.text,
                        );
                        Navigator.pop(ctx);
                        _loadData();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text('Stock request created successfully')),
                          );
                        }
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    },
              child: const Text('Submit Request'),
            ),
          ],
        ),
      ),
    );
  }
}
