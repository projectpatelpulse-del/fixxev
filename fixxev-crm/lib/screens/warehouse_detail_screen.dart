import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart';
import '../widgets/order_dialogs.dart';

class WarehouseDetailScreen extends StatefulWidget {
  final dynamic warehouse;
  const WarehouseDetailScreen({super.key, required this.warehouse});

  @override
  State<WarehouseDetailScreen> createState() => _WarehouseDetailScreenState();
}

class _WarehouseDetailScreenState extends State<WarehouseDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _api = ApiService();
  bool _isLoading = true;
  List<dynamic> _inventory = [];
  List<dynamic> _movements = [];
  List<dynamic> _stockRequests = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final warehouseId = widget.warehouse['_id'];
      final inventory = await _api.getInventory(warehouseId: warehouseId);
      final movements = await _api.getStockMovements(warehouseId: warehouseId);

      // Fetch both Stock Requests and Orders
      final stockRequests =
          await _api.getStockRequests(warehouseId: warehouseId);
      final ordersResponse = await _api.getOrders();
      final allOrders = ordersResponse['orders'] ?? [];

      // Normalize Stock Requests
      final normalizedRequests = stockRequests.map((r) {
        final Map<String, dynamic> req = Map<String, dynamic>.from(r);
        req['entryType'] = 'Stock Request';
        return req;
      }).toList();

      // Normalize and filter Orders for this warehouse
      final normalizedOrders = allOrders.where((o) {
        final oId = (o as Map)['warehouseId'] is Map
            ? o['warehouseId']['_id']
            : o['warehouseId'];
        return o['type'] == 'Purchase' && oId == warehouseId;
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
        _inventory = inventory;
        _movements = movements;
        _stockRequests = combined;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading warehouse detail data: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(
              child: Sidebar(activePage: 'Warehouse', isDrawer: true))
          : null,
      body: Row(
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: 'Warehouse')),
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
                          child: InkWell(
                            onTap: () => Navigator.pop(context),
                            child: Row(
                              children: [
                                const Icon(Icons.arrow_back, size: 20),
                                const SizedBox(width: 8),
                                const Text('Back to Warehouses',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w500)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Row(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.warehouse,
                                    color: AppColors.primary, size: 24),
                              ),
                              const SizedBox(width: 16),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.warehouse['name'],
                                    style: TextStyle(
                                      fontSize: isMobile ? 20 : 28,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textBlack,
                                    ),
                                  ),
                                  Text(
                                    widget.warehouse['location']?['address'] ??
                                        'No Address',
                                    style: const TextStyle(
                                        color: AppColors.textGray),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: TabBar(
                            controller: _tabController,
                            labelColor: AppColors.primary,
                            unselectedLabelColor: AppColors.textGray,
                            indicatorColor: AppColors.primary,
                            indicatorSize: TabBarIndicatorSize.label,
                            tabs: const [
                              Tab(text: 'Current Stock'),
                              Tab(text: 'Movement Logs'),
                              Tab(text: 'Stock Requests'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: _isLoading
                              ? const Center(child: CircularProgressIndicator())
                              : TabBarView(
                                  controller: _tabController,
                                  children: [
                                    _buildInventoryView(),
                                    _buildMovementsView(),
                                    _buildStockRequestsView(),
                                  ],
                                ),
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

  Widget _buildInventoryView() {
    if (_inventory.isEmpty) {
      return const Center(child: Text('No stock data in this warehouse'));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Product')),
            DataColumn(label: Text('Quantity')),
            DataColumn(label: Text('Bin Location')),
          ],
          rows: _inventory.map((i) {
            final bool isLowStock =
                (i['quantity'] ?? 0) <= (i['minStockLevel'] ?? 10);
            return DataRow(cells: [
              DataCell(Text(i['productId']?['name'] ?? 'Unknown')),
              DataCell(Text('${i['quantity']}',
                  style: TextStyle(
                      color: isLowStock ? Colors.red : null,
                      fontWeight:
                          isLowStock ? FontWeight.bold : FontWeight.normal))),
              DataCell(Text(i['binLocation'] ?? 'N/A')),
            ]);
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildMovementsView() {
    if (_movements.isEmpty) {
      return const Center(
          child: Text('No movements recorded for this warehouse'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: _movements.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final m = _movements[index];
        final bool isTransfer = m['type'] == 'Transfer';
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: _getMovementColor(m['type']).withOpacity(0.1),
            child: Icon(_getMovementIcon(m['type']),
                color: _getMovementColor(m['type']), size: 20),
          ),
          title: Text('${m['productId']?['name'] ?? 'Product'} - ${m['type']}'),
          subtitle: Text(isTransfer
              ? '${m['fromWarehouseId']?['name']} ➔ ${m['toWarehouseId']?['name']}'
              : 'Details: ${m['notes'] ?? 'Stock update'}'),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${m['quantity'] > 0 ? '+' : ''}${m['quantity']}',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _getMovementColor(m['type']))),
              Text(
                  DateFormat('MMM dd, HH:mm')
                      .format(DateTime.parse(m['createdAt'])),
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.textGray)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStockRequestsView() {
    if (_stockRequests.isEmpty) {
      return const Center(child: Text('No stock requests for this warehouse'));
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
          final List items = item['items'] ?? [];
          final total = item['totalAmount'] ?? 0;

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey[200]!),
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
                      Text('${items.length} items • ₹$total',
                          style: const TextStyle(
                              color: AppColors.textGray, fontSize: 13)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildStatusChip(status),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () {
                        OrderDialogs.showOrderDetail(
                            context: context, order: item);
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
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[200]!),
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
                    Text(
                        'Requested on: ${DateFormat('MMM dd, yyyy').format(DateTime.parse(item['createdAt']))}',
                        style: const TextStyle(
                            color: AppColors.textGray, fontSize: 12)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Qty: ${item['quantity']}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  _buildStatusChip(status),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusChip(String status) {
    Color color = Colors.grey;
    switch (status) {
      case 'Pending':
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
        color = Colors.red;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(status,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Color _getMovementColor(String type) {
    switch (type) {
      case 'Restock':
        return Colors.green;
      case 'Transfer':
        return Colors.blue;
      case 'Sale':
        return Colors.orange;
      case 'Adjustment':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getMovementIcon(String type) {
    switch (type) {
      case 'Restock':
        return Icons.add_business;
      case 'Transfer':
        return Icons.swap_horiz;
      case 'Sale':
        return Icons.shopping_basket;
      case 'Adjustment':
        return Icons.settings;
      default:
        return Icons.info_outline;
    }
  }
}
