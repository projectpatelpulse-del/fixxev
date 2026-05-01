import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../constants/colors.dart';

class OrderDialogs {
  static void showOrderDetail({
    required BuildContext context,
    required Map<String, dynamic> order,
    Function(Map<String, dynamic>, String)? onUpdateStatus,
  }) {
    final id = order['orderId'] ?? 'N/A';
    final source = order['source'] ?? 'Offline';
    final customer = order['customerName'] ?? 'Guest';
    final status = order['status'] ?? 'Pending';
    final paymentStatus = order['paymentStatus'] ?? 'Pending';
    final totalAmount = order['totalAmount'] ?? 0;
    final cgst = order['cgst'] ?? 0;
    final sgst = order['sgst'] ?? 0;
    final subtotal = order['subtotal'] ?? (totalAmount - cgst - sgst);
    final items = (order['items'] as List<dynamic>?) ?? [];
    final dateStr = order['createdAt'];
    String date = 'Unknown';
    if (dateStr != null) {
      try {
        date = DateFormat('MMM d, yyyy – hh:mm a')
            .format(DateTime.parse(dateStr).toLocal());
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
                  padding: const EdgeInsets.all(24),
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
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.receipt_long,
                            color: Colors.white, size: 24),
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
                                color: Colors.white.withOpacity(0.8),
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
                              icon: getSourceIcon(source),
                              label: 'Source',
                              value: source,
                              color: getSourceColor(source),
                            ),
                            _InfoChip(
                              icon: Icons.circle,
                              label: 'Status',
                              value: status,
                              color: getStatusColor(status),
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
                                  const Icon(Icons.shopping_cart_outlined,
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
                                    child: Text('No items',
                                        style: TextStyle(
                                            color: AppColors.textGray)),
                                  ),
                                )
                              else
                                ...items.map((item) => buildItemRow(item)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Summary (Subtotal & GST)
                        if (cgst > 0 || sgst > 0) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Column(
                              children: [
                                _buildSummaryRow('Subtotal', '₹$subtotal', isBold: false),
                                if (cgst > 0)
                                  _buildSummaryRow('CGST', '₹$cgst', isBold: false),
                                if (sgst > 0)
                                  _buildSummaryRow('SGST', '₹$sgst', isBold: false),
                                const SizedBox(height: 8),
                                Divider(color: Colors.grey[200]),
                                const SizedBox(height: 8),
                              ],
                            ),
                          ),
                        ],

                        // Total
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primary.withOpacity(0.05),
                                AppColors.secondary.withOpacity(0.05),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: AppColors.primary.withOpacity(0.2)),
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
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 22,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (onUpdateStatus != null && status != 'Completed' && status != 'Cancelled') ...[
                          const SizedBox(height: 24),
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
                              'Payment Received',
                              'Processing',
                              'Shipped',
                              'Completed',
                              'Cancelled',
                            ].map((s) {
                              final isActive = status == s;
                              return _StatusActionButton(
                                label: s,
                                isActive: isActive,
                                color: getStatusColor(s),
                                onTap: isActive
                                    ? null
                                    : () {
                                        Navigator.pop(ctx);
                                        onUpdateStatus(order, s);
                                      },
                              );
                            }).toList(),
                          ),
                        ],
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

  static Widget buildItemRow(dynamic item) {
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
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: AppColors.primary.withOpacity(0.08),
              image: imageUrl != null
                  ? DecorationImage(
                      image: NetworkImage(imageUrl),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: imageUrl == null
                ? const Icon(Icons.inventory_2_outlined,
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

  static IconData getSourceIcon(String source) {
    switch (source) {
      case 'Online':
        return Icons.language;
      case 'Franchise':
        return Icons.storefront;
      case 'Offline':
        return Icons.shopping_bag;
      case 'Warehouse':
        return Icons.warehouse_outlined;
      case 'Warehouse Request':
        return Icons.assignment_late_outlined;
      default:
        return Icons.shop;
    }
  }

  static Color getSourceColor(String source) {
    switch (source) {
      case 'Online':
        return AppColors.primary;
      case 'Franchise':
        return Colors.purple;
      case 'Offline':
        return Colors.orange;
      case 'Warehouse':
        return Colors.teal;
      case 'Warehouse Request':
        return Colors.deepOrange;
      default:
        return Colors.grey;
    }
  }

  static Color getStatusColor(String status) {
    switch (status) {
      case 'Delivered':
      case 'Completed':
        return AppColors.secondary;
      case 'Confirmed':
        return Colors.blue;
      case 'Processing':
      case 'Payment Received':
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

  static Widget _buildSummaryRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textGray,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textBlack,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ],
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: AppColors.textGray,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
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
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive ? color : Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive ? color : Colors.grey[300]!,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isActive ? Colors.white : AppColors.textGray,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
