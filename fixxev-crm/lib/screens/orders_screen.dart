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
                    // ... Header (Date Range etc) ...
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
                          _buildDateRangePicker(),
                        ],
                      ),
                    const SizedBox(height: 24),
                    _OrderStatsRow(orders: _orders),
                    const SizedBox(height: 32),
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
          const Text(
            'All Orders',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 20),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: 900, // Increased width for the extra column
              child: Table(
                columnWidths: const {
                  0: FlexColumnWidth(1.5), // Order ID
                  1: FlexColumnWidth(1.2), // Source
                  2: FlexColumnWidth(2), // Customer
                  3: FlexColumnWidth(1.5), // Date
                  4: FlexColumnWidth(1), // Amount
                  5: FlexColumnWidth(1.5), // Status
                  6: FixedColumnWidth(80), // Action
                },
                children: [
                  _buildTableHeader(),
                  if (_orders.isEmpty)
                    TableRow(children: [
                      for (int i = 0; i < 7; i++)
                        const Padding(
                            padding: EdgeInsets.all(16), child: Text('-'))
                    ]),
                  ..._orders.map((order) => _buildOrderRow(order)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  TableRow _buildTableHeader() {
    return const TableRow(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Order ID',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textGray)),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Source',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textGray)),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Customer',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textGray)),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Date',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textGray)),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Amount',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textGray)),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Status',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textGray)),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Action',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textGray)),
        ),
      ],
    );
  }

  TableRow _buildOrderRow(Map<String, dynamic> order) {
    // Map backend fields to UI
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

    return TableRow(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey[50]!)),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(
            id,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: _SourceIndicator(source: source),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(customer),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(date),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(amount),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: _StatusChip(status: status),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.receipt_long,
              size: 20,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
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
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          source,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ... Keep _OrderStatsRow, _StatBox, _StatusChip same ...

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
    if (status == 'Delivered' || status == 'Completed')
      color = AppColors.secondary;
    else if (status == 'Processing' || status == 'Pending')
      color = Colors.orange;
    else if (status == 'Cancelled') color = Colors.red;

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
