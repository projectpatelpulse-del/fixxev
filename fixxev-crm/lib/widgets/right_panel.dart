import 'package:flutter/material.dart';
import '../constants/colors.dart';
import 'package:intl/intl.dart';
import 'order_dialogs.dart';

class RightPanel extends StatelessWidget {
  final bool isEmbedded;
  final List<dynamic>? orderSources;
  final List<dynamic>? recentOrders;

  const RightPanel({
    super.key,
    this.isEmbedded = false,
    this.orderSources,
    this.recentOrders,
  });

  String _formatTime(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr).toLocal();
      return DateFormat('h:mm a').format(date);
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final sources = orderSources ?? [];
    final orders = recentOrders ?? [];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.mainBackground,
        border: isEmbedded
            ? null
            : const Border(left: BorderSide(color: Color(0xFFE0E0E0))),
      ),
      child: ListView(
        shrinkWrap: isEmbedded,
        physics: isEmbedded
            ? const NeverScrollableScrollPhysics()
            : const ClampingScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Order Sources',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 20),
          if (sources.isEmpty)
            const Text('No order source data',
                style: TextStyle(color: AppColors.textGray)),
          ...sources.map((source) {
            return _buildTrafficItem(
              source['name'] ?? 'Unknown',
              '${source['value'] ?? 0} Orders',
              _getColorForSource(source['name']),
            );
          }),
          const SizedBox(height: 40),
          const Text(
            'Recent Orders',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 8),
          const Text(
            'Latest',
            style: TextStyle(color: AppColors.textGray, fontSize: 12),
          ),
          const SizedBox(height: 16),
          if (orders.isEmpty)
            const Text('No recent orders',
                style: TextStyle(color: AppColors.textGray)),
          ...orders.map((order) {
            final orderId = order['orderId'] ?? '...';
            final customer = order['customerName'] ?? 'Guest';
            final amount = order['totalAmount'] ?? 0;
            final itemsCount = (order['items'] as List?)?.length ?? 0;

            return InkWell(
              onTap: () {
                OrderDialogs.showOrderDetail(
                  context: context,
                  order: order,
                );
              },
              borderRadius: BorderRadius.circular(12),
              child: _buildActivityItem(
                customer,
                'placed order #$orderId ($itemsCount items) for ₹$amount',
                _formatTime(order['createdAt']),
              ),
            );
          }),
        ],
      ),
    );
  }

  Color _getColorForSource(String? name) {
    if (name == 'Online') return AppColors.primary;
    if (name == 'Franchise') return AppColors.secondary;
    if (name == 'Offline') return Colors.orange;
    return Colors.grey;
  }

  Widget _buildTrafficItem(
    String name,
    String value,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 100,
            height: 8,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: 0.7,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildActivityItem(String name, String action, String time) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.grey[200],
            child: Icon(Icons.person, size: 20, color: AppColors.textGray),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    text: name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textBlack,
                      fontSize: 13,
                    ),
                    children: [
                      TextSpan(
                        text: ' $action',
                        style: const TextStyle(
                          fontWeight: FontWeight.normal,
                          color: AppColors.textGray,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  time,
                  style: const TextStyle(
                    color: AppColors.textGray,
                    fontSize: 11,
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
