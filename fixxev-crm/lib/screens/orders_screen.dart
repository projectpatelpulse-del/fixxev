import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _orders = [];
  bool _isLoading = true;
  String _selectedFilter = 'All'; // All, Online, Franchise, Offline

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  Future<void> _fetchOrders() async {
    try {
      final data = await _apiService.getOrders();
      if (mounted) {
        setState(() {
          _orders = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching orders: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<dynamic> get _filteredOrders {
    if (_selectedFilter == 'All') return _orders;
    return _orders
        .where((o) => (o['source'] ?? 'Offline') == _selectedFilter)
        .toList();
  }

  Future<void> _updateStatus(Map<String, dynamic> order, String newStatus) async {
    final id = order['_id'];
    if (id == null) return;
    try {
      await _apiService.updateOrderStatus(id, newStatus);
      _fetchOrders();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order status updated to $newStatus'),
            backgroundColor: AppColors.secondary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  void _showOrderDetail(Map<String, dynamic> order) {
    final id = order['orderId'] ?? 'N/A';
    final source = order['source'] ?? 'Offline';
    final customer = order['customerName'] ?? 'Guest';
    final status = order['status'] ?? 'Pending';
    final paymentStatus = order['paymentStatus'] ?? 'Pending';
    final totalAmount = order['totalAmount'] ?? 0;
    final items = (order['items'] as List<dynamic>?) ?? [];
    final dateStr = order['createdAt'];
    String date = 'Unknown';
    if (dateStr != null) {
      try {
        date = DateFormat('MMM d, yyyy – hh:mm a').format(DateTime.parse(dateStr));
      } catch (e) {}
    }

    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: Container(
            width: 600,
            constraints: const BoxConstraints(maxHeight: 700),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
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
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary,
                        AppColors.primary.withValues(alpha: 0.85),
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
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.receipt_long, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order $id',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              date,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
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
                        // Info Cards Row
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _InfoChip(
                              icon: Icons.person_outline,
                              label: 'Customer',
                              value: customer,
                              color: AppColors.primary,
                            ),
                            _InfoChip(
                              icon: _getSourceIcon(source),
                              label: 'Source',
                              value: source,
                              color: _getSourceColor(source),
                            ),
                            _InfoChip(
                              icon: Icons.circle,
                              label: 'Status',
                              value: status,
                              color: _getStatusColor(status),
                            ),
                            _InfoChip(
                              icon: Icons.payment,
                              label: 'Payment',
                              value: paymentStatus,
                              color: paymentStatus == 'Paid'
                                  ? AppColors.secondary
                                  : Colors.orange,
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Items Section
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.cardBackground,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey[200]!),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.shopping_cart_outlined,
                                      size: 18, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Order Items (${items.length})',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (items.isEmpty)
                                const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Text('No items', style: TextStyle(color: AppColors.textGray)),
                                  ),
                                )
                              else
                                ...items.map((item) => _buildItemRow(item)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Total
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primary.withValues(alpha: 0.05),
                                AppColors.secondary.withValues(alpha: 0.05),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total Amount',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                  color: AppColors.textBlack,
                                ),
                              ),
                              Text(
                                '₹$totalAmount',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 22,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Action Buttons
                        const Text(
                          'Update Status',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppColors.textBlack,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            'Pending',
                            'Processing',
                            'Shipped',
                            'Completed',
                            'Cancelled',
                          ].map((s) {
                            final isActive = status == s;
                            return _StatusActionButton(
                              label: s,
                              isActive: isActive,
                              color: _getStatusColor(s),
                              onTap: isActive
                                  ? null
                                  : () {
                                      Navigator.pop(ctx);
                                      _updateStatus(order, s);
                                    },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildItemRow(dynamic item) {
    final name = item['name'] ?? 'Unknown Product';
    final qty = item['quantity'] ?? 0;
    final price = item['price'] ?? 0;
    final imageUrl = item['image'];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Row(
        children: [
          // Product image
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: AppColors.primary.withValues(alpha: 0.08),
              image: imageUrl != null
                  ? DecorationImage(
                      image: NetworkImage(imageUrl),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: imageUrl == null
                ? Icon(Icons.inventory_2_outlined,
                    color: AppColors.primary, size: 20)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'Qty: $qty × ₹$price',
                  style: const TextStyle(
                    color: AppColors.textGray,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '₹${qty * price}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: AppColors.textBlack,
            ),
          ),
        ],
      ),
    );
  }

  IconData _getSourceIcon(String source) {
    switch (source) {
      case 'Online':
        return Icons.language;
      case 'Franchise':
        return Icons.storefront;
      case 'Offline':
        return Icons.shopping_bag;
      default:
        return Icons.shop;
    }
  }

  Color _getSourceColor(String source) {
    switch (source) {
      case 'Online':
        return AppColors.primary;
      case 'Franchise':
        return Colors.purple;
      case 'Offline':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Delivered':
      case 'Completed':
        return AppColors.secondary;
      case 'Processing':
      case 'Pending':
        return Colors.orange;
      case 'Shipped':
        return AppColors.primary;
      case 'Cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(child: Sidebar(activePage: 'Orders', isDrawer: true))
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: 'Orders')),
          Expanded(
            child: Container(
              color: AppColors.mainBackground,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DashboardHeader(),
                    const SizedBox(height: 32),
                    if (isMobile)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Recent Orders',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textBlack,
                                ),
                          ),
                          const SizedBox(height: 16),
                          _buildDateRangePicker(),
                        ],
                      )
                    else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Recent Orders',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textBlack,
                                ),
                          ),
                          Row(
                            children: [
                              _buildDateRangePicker(),
                              const SizedBox(width: 16),
                              ElevatedButton.icon(
                                onPressed: _showCreateOrderDialog,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 0,
                                ),
                                icon: const Icon(Icons.add, size: 20),
                                label: const Text(
                                  'Create Order',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    const SizedBox(height: 24),
                    _OrderStatsRow(orders: _orders),
                    const SizedBox(height: 32),
                    _buildSourceFilterTabs(),
                    const SizedBox(height: 20),
                    _buildOrdersTable(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSourceFilterTabs() {
    final filters = [
      {'label': 'All', 'icon': Icons.dashboard_outlined, 'count': _orders.length},
      {
        'label': 'Online',
        'icon': Icons.language,
        'count': _orders.where((o) => o['source'] == 'Online').length,
      },
      {
        'label': 'Franchise',
        'icon': Icons.storefront,
        'count': _orders.where((o) => o['source'] == 'Franchise').length,
      },
      {
        'label': 'Offline',
        'icon': Icons.shopping_bag_outlined,
        'count': _orders.where((o) => o['source'] == 'Offline').length,
      },
    ];

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: filters.map((f) {
            final label = f['label'] as String;
            final icon = f['icon'] as IconData;
            final count = f['count'] as int;
            final isActive = _selectedFilter == label;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() => _selectedFilter = label);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: isActive ? AppColors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: isActive
                            ? [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : [],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: 16,
                            color: isActive ? Colors.white : AppColors.textGray,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            label,
                            style: TextStyle(
                              color: isActive ? Colors.white : AppColors.textBlack,
                              fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 6),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? Colors.white.withValues(alpha: 0.25)
                                  : Colors.grey[200],
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$count',
                              style: TextStyle(
                                color: isActive ? Colors.white : AppColors.textGray,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildDateRangePicker() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: const Row(
        children: [
          Icon(Icons.calendar_today, size: 16, color: AppColors.textGray),
          SizedBox(width: 8),
          Text(
            'Jan 1, 2026 - Jan 13, 2026',
            style: TextStyle(fontSize: 13, color: AppColors.textBlack),
          ),
          SizedBox(width: 8),
          Icon(Icons.keyboard_arrow_down, size: 16, color: AppColors.textGray),
        ],
      ),
    );
  }

  Widget _buildOrdersTable() {
    final orders = _filteredOrders;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                _selectedFilter == 'All'
                    ? 'All Orders'
                    : '$_selectedFilter Orders',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${orders.length}',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (orders.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  children: [
                    Icon(Icons.inbox_outlined, size: 48, color: Colors.grey[300]),
                    const SizedBox(height: 12),
                    Text(
                      'No ${_selectedFilter == 'All' ? '' : '$_selectedFilter '}orders found',
                      style: const TextStyle(color: AppColors.textGray, fontSize: 14),
                    ),
                  ],
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: 950,
                child: Column(
                  children: [
                    // Table Header
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        children: [
                          Expanded(flex: 15, child: _HeaderCell('Order ID')),
                          Expanded(flex: 10, child: _HeaderCell('Source')),
                          Expanded(flex: 15, child: _HeaderCell('Customer')),
                          Expanded(flex: 12, child: _HeaderCell('Date')),
                          Expanded(flex: 10, child: _HeaderCell('Amount')),
                          Expanded(flex: 12, child: _HeaderCell('Status')),
                          Expanded(flex: 16, child: _HeaderCell('Actions')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Table Rows
                    ...orders.map((order) => _buildOrderRow(order)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOrderRow(Map<String, dynamic> order) {
    final id = order['orderId'] ?? 'ID';
    final source = order['source'] ?? 'Offline';
    final customer = order['customerName'] ?? 'Guest';
    final dateStr = order['createdAt'];
    String date = 'Unknown';
    if (dateStr != null) {
      try {
        date = DateFormat('MMM d, yyyy').format(DateTime.parse(dateStr));
      } catch (e) {}
    }
    final amount = '₹${order['totalAmount'] ?? 0}';
    final status = order['status'] ?? 'Pending';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _showOrderDetail(order),
        hoverColor: AppColors.primary.withValues(alpha: 0.04),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.grey[100]!)),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 15,
                child: Text(
                  id,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              Expanded(
                flex: 10,
                child: _SourceIndicator(source: source),
              ),
              Expanded(
                flex: 15,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      child: Text(
                        customer.isNotEmpty ? customer[0].toUpperCase() : '?',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        customer,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 12,
                child: Text(date, style: const TextStyle(fontSize: 13, color: AppColors.textGray)),
              ),
              Expanded(
                flex: 10,
                child: Text(
                  amount,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              Expanded(
                flex: 12,
                child: _StatusChip(status: status),
              ),
              Expanded(
                flex: 16,
                child: Row(
                  children: [
                    // View Detail
                    _ActionIconButton(
                      icon: Icons.visibility_outlined,
                      tooltip: 'View Details',
                      color: AppColors.primary,
                      onTap: () => _showOrderDetail(order),
                    ),
                    const SizedBox(width: 4),
                    // Quick Status Update dropdown
                    _buildStatusDropdown(order),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusDropdown(Map<String, dynamic> order) {
    final currentStatus = order['status'] ?? 'Pending';
    final statuses = ['Pending', 'Processing', 'Shipped', 'Completed', 'Cancelled'];

    return PopupMenuButton<String>(
      tooltip: 'Change Status',
      onSelected: (newStatus) => _updateStatus(order, newStatus),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      offset: const Offset(0, 36),
      itemBuilder: (ctx) {
        return statuses.map((s) {
          final isActive = currentStatus == s;
          return PopupMenuItem<String>(
            value: s,
            enabled: !isActive,
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _getStatusColor(s),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  s,
                  style: TextStyle(
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                    color: isActive ? _getStatusColor(s) : AppColors.textBlack,
                    fontSize: 13,
                  ),
                ),
                if (isActive) ...[
                  const Spacer(),
                  Icon(Icons.check, size: 16, color: _getStatusColor(s)),
                ],
              ],
            ),
          );
        }).toList();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[300]!),
        ),
      ),
    );
  }

  void _showCreateOrderDialog() {
    List<Map<String, dynamic>> selectedItems = [];
    final customerNameController = TextEditingController();
    final customerPhoneController = TextEditingController();
    final searchController = TextEditingController();
    List<dynamic> searchResults = [];
    bool isSearching = false;
    String selectedSource = 'Offline';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            double total = 0;
            for (var item in selectedItems) {
              total += (item['price'] as num) * (item['quantity'] as int);
            }

            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(24),
              child: Container(
                width: 1000,
                height: 800,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.9)],
                        ),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(24),
                          topRight: Radius.circular(24),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.add_shopping_cart, color: Colors.white),
                          const SizedBox(width: 12),
                          const Text(
                            'Create Order',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close, color: Colors.white),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left Column: Customer & Search
                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Order Information',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text('Source', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13, color: AppColors.textGray)),
                                            const SizedBox(height: 8),
                                            DropdownButtonFormField<String>(
                                              value: selectedSource,
                                              items: ['Offline', 'Franchise']
                                                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                                                  .toList(),
                                              onChanged: (val) => setStateDialog(() => selectedSource = val!),
                                              decoration: InputDecoration(
                                                prefixIcon: const Icon(Icons.source, size: 20),
                                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildDialogField(
                                          controller: customerNameController,
                                          label: 'Customer Name',
                                          icon: Icons.person_outline,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildDialogField(
                                          controller: customerPhoneController,
                                          label: 'Phone Number',
                                          icon: Icons.phone_android,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 32),
                                  const Text(
                                    'Add Products',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  const SizedBox(height: 16),
                                  TextField(
                                    controller: searchController,
                                    onChanged: (val) async {
                                      if (val.length < 2) {
                                        setStateDialog(() => searchResults = []);
                                        return;
                                      }
                                      setStateDialog(() => isSearching = true);
                                      try {
                                        final results = await _apiService.getProducts(search: val);
                                        setStateDialog(() {
                                          searchResults = results;
                                          isSearching = false;
                                        });
                                      } catch (e) {
                                        setStateDialog(() => isSearching = false);
                                      }
                                    },
                                    decoration: InputDecoration(
                                      hintText: 'Search product by name or SKU...',
                                      prefixIcon: const Icon(Icons.search),
                                      suffixIcon: isSearching
                                          ? const Padding(
                                              padding: EdgeInsets.all(12.0),
                                              child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                                            )
                                          : null,
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                      filled: true,
                                      fillColor: Colors.grey[50],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Expanded(
                                    child: searchResults.isEmpty
                                        ? Center(
                                            child: Text(
                                              searchController.text.isEmpty
                                                  ? 'Search for products to add'
                                                  : 'No products found',
                                              style: const TextStyle(color: Colors.grey),
                                            ),
                                          )
                                        : GridView.builder(
                                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: 2,
                                              crossAxisSpacing: 12,
                                              mainAxisSpacing: 12,
                                              childAspectRatio: 2.2,
                                            ),
                                            itemCount: searchResults.length,
                                            itemBuilder: (context, index) {
                                              final p = searchResults[index];
                                              return _buildSearchResultCard(p, () {
                                                setStateDialog(() {
                                                  final existingIndex = selectedItems.indexWhere((i) => i['productId'] == p['_id']);
                                                  if (existingIndex >= 0) {
                                                    selectedItems[existingIndex]['quantity'] += 1;
                                                  } else {
                                                    selectedItems.add({
                                                      'productId': p['_id'],
                                                      'name': p['name'],
                                                      'price': p['price'],
                                                      'image': p['image'],
                                                      'quantity': 1,
                                                    });
                                                  }
                                                });
                                              });
                                            },
                                          ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 32),
                            // Right Column: Cart Summary
                            Expanded(
                              flex: 4,
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.grey[50],
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.grey[200]!),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'Selected Items',
                                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                        ),
                                        Text('${selectedItems.length} styles'),
                                      ],
                                    ),
                                    const Divider(height: 32),
                                    Expanded(
                                      child: selectedItems.isEmpty
                                          ? const Center(child: Text('Add items from the search results'))
                                          : ListView.builder(
                                              itemCount: selectedItems.length,
                                              itemBuilder: (context, index) {
                                                final item = selectedItems[index];
                                                return Padding(
                                                  padding: const EdgeInsets.only(bottom: 12),
                                                  child: Row(
                                                    children: [
                                                      ClipRRect(
                                                        borderRadius: BorderRadius.circular(8),
                                                        child: Image.network(
                                                          item['image'] ?? 'https://via.placeholder.com/50',
                                                          width: 50,
                                                          height: 50,
                                                          fit: BoxFit.cover,
                                                          errorBuilder: (c, e, s) => const Icon(Icons.inventory_2),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 12),
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                          children: [
                                                            Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                                                            Text('₹${item['price']}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                                          ],
                                                        ),
                                                      ),
                                                      Row(
                                                        children: [
                                                          IconButton(
                                                            onPressed: () => setStateDialog(() {
                                                              if (item['quantity'] > 1) {
                                                                item['quantity'] -= 1;
                                                              } else {
                                                                selectedItems.removeAt(index);
                                                              }
                                                            }),
                                                            icon: const Icon(Icons.remove_circle_outline, size: 20),
                                                          ),
                                                          Text('${item['quantity']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                                          IconButton(
                                                            onPressed: () => setStateDialog(() => item['quantity'] += 1),
                                                            icon: const Icon(Icons.add_circle_outline, size: 20),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                );
                                              },
                                            ),
                                    ),
                                    const Divider(height: 32),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text('Total Amount', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                        Text('₹$total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24, color: AppColors.primary)),
                                      ],
                                    ),
                                    const SizedBox(height: 24),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 54,
                                      child: ElevatedButton(
                                        onPressed: selectedItems.isEmpty || customerNameController.text.isEmpty
                                            ? null
                                            : () async {
                                                try {
                                                  await _apiService.createOrder({
                                                    'customerName': customerNameController.text.trim(),
                                                    'customerPhone': customerPhoneController.text.trim(),
                                                    'items': selectedItems,
                                                    'totalAmount': total,
                                                    'source': selectedSource,
                                                    'status': 'Processing',
                                                    'paymentStatus': 'Paid',
                                                  });
                                                  Navigator.pop(ctx);
                                                  _fetchOrders();
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    SnackBar(content: Text('$selectedSource order created successfully!'), backgroundColor: AppColors.secondary),
                                                  );
                                                } catch (e) {
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                                                  );
                                                }
                                              },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        ),
                                        child: const Text('Confirm & Place Order', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDialogField({required TextEditingController controller, required String label, required IconData icon}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13, color: AppColors.textGray)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 20),
            hintText: 'Enter $label',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResultCard(dynamic p, VoidCallback onAdd) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              p['image'] ?? 'https://via.placeholder.com/60',
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) => const Icon(Icons.inventory_2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(p['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text('₹${p['price'] ?? 0}', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          IconButton(
            onPressed: onAdd,
            icon: const Icon(Icons.add_circle, color: AppColors.primary),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}

// ─── Small Reusable Widgets ─────────────────────────────────────

class _HeaderCell extends StatelessWidget {
  final String text;
  const _HeaderCell(this.text);
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: AppColors.textGray,
        fontSize: 12,
      ),
    );
  }
}

class _ActionIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;
  const _ActionIconButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: color.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusActionButton extends StatelessWidget {
  final String label;
  final bool isActive;
  final Color color;
  final VoidCallback? onTap;
  const _StatusActionButton({
    required this.label,
    required this.isActive,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? color : color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive ? color : color.withValues(alpha: 0.3),
              width: isActive ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isActive)
                const Padding(
                  padding: EdgeInsets.only(right: 6),
                  child: Icon(Icons.check_circle, size: 14, color: Colors.white),
                ),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? Colors.white : color,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceIndicator extends StatelessWidget {
  final String source;
  const _SourceIndicator({required this.source});

  @override
  Widget build(BuildContext context) {
    IconData icon = Icons.shop;
    Color color = Colors.grey;

    if (source == 'Online') {
      icon = Icons.language;
      color = AppColors.primary;
    } else if (source == 'Franchise') {
      icon = Icons.storefront;
      color = Colors.purple;
    } else if (source == 'Offline') {
      icon = Icons.shopping_bag;
      color = Colors.orange;
    }

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, size: 12, color: color),
        ),
        const SizedBox(width: 6),
        Text(
          source,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _OrderStatsRow extends StatelessWidget {
  final List<dynamic> orders;
  const _OrderStatsRow({required this.orders});

  @override
  Widget build(BuildContext context) {
    final total = orders.length;
    final processing = orders
        .where((o) => o['status'] == 'Processing' || o['status'] == 'Pending')
        .length;
    final shipped = orders
        .where((o) => o['status'] == 'Shipped' || o['status'] == 'Completed')
        .length;
    final cancelled = orders.where((o) => o['status'] == 'Cancelled').length;

    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = 4;
        if (constraints.maxWidth < 600) {
          crossAxisCount = 1;
        } else if (constraints.maxWidth < 1100) {
          crossAxisCount = 2;
        }

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: (crossAxisCount == 1) ? 3.5 : 2.5,
          children: [
            _StatBox(
              label: 'Total Orders',
              value: total.toString(),
              icon: Icons.shopping_basket,
              color: AppColors.primary,
            ),
            _StatBox(
              label: 'Processing',
              value: processing.toString(),
              icon: Icons.sync,
              color: Colors.orange,
            ),
            _StatBox(
              label: 'Shipped',
              value: shipped.toString(),
              icon: Icons.local_shipping,
              color: AppColors.secondary,
            ),
            _StatBox(
              label: 'Cancelled',
              value: cancelled.toString(),
              icon: Icons.cancel,
              color: Colors.red,
            ),
          ],
        );
      },
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textGray,
                    fontSize: 11,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});
  @override
  Widget build(BuildContext context) {
    Color color = Colors.grey;
    if (status == 'Delivered' || status == 'Completed') {
      color = AppColors.secondary;
    } else if (status == 'Processing' || status == 'Pending') {
      color = Colors.orange;
    } else if (status == 'Shipped') {
      color = AppColors.primary;
    } else if (status == 'Cancelled') {
      color = Colors.red;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
