import 'package:flutter/material.dart';
import '../constants/colors.dart';

class StatSection extends StatelessWidget {
  final String role;
  final String totalProducts;
  final String totalQuantity;
  final String inStock;
  final String lowStock;
  final String outOfStock;
  final String activeFranchise;
  final String warehouseCount;
  final String techniciansCount;
  final String earnings;

  const StatSection({
    super.key,
    this.role = 'super_admin',
    this.totalProducts = '...',
    this.totalQuantity = '...',
    this.inStock = '...',
    this.lowStock = '...',
    this.outOfStock = '...',
    this.activeFranchise = '...',
    this.warehouseCount = '...',
    this.techniciansCount = '0',
    this.earnings = '0',
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        bool isWarehouseAdmin = role == 'warehouse_admin';
        bool isFranchiseAdmin = role == 'franchise_admin';
        bool isSuperAdmin = !isWarehouseAdmin && !isFranchiseAdmin;

        int crossAxisCount = 3;
        if (constraints.maxWidth < 650) {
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
          childAspectRatio: crossAxisCount == 1 ? 2.5 : 2.4,
          children: [
            if (isFranchiseAdmin) ...[
              StatCard(
                title: 'Technicians',
                value: techniciansCount,
                percentage: '+0.0%',
                isPositive: true,
                backgroundColor: const Color(0xFF6366F1), // Modern Indigo
                isFilled: true,
              ),
              StatCard(
                title: 'Stock Valuation',
                value: '₹$earnings',
                percentage: '+0.0%',
                isPositive: true,
                backgroundColor: const Color(0xFF8B5CF6), // Modern Violet
                isFilled: true,
              ),
            ],
            StatCard(
              title: 'Total Revenue',
              value: '₹$earnings',
              percentage: '+12.5%',
              isPositive: true,
              backgroundColor: const Color(0xFF0D9488), // Teal 600
              isFilled: true,
            ),
            StatCard(
              title: 'Total Products',
              value: totalProducts,
              percentage: '+0.51%',
              isPositive: true,
              backgroundColor: AppColors.primary,
              isFilled: true,
            ),
            StatCard(
              title: 'Total Stock Quantity',
              value: totalQuantity,
              percentage: '+1.2%',
              isPositive: true,
              backgroundColor: const Color(0xFF10B981), // Emerald
              isFilled: true,
            ),
            StatCard(
              title: 'Available Products',
              value: inStock,
              percentage: '-4.24%',
              isPositive: false,
              backgroundColor: AppColors.secondary,
              isFilled: true,
            ),
            if (isSuperAdmin) ...[
              StatCard(
                title: 'Active Franchise',
                value: activeFranchise,
                percentage: '+2.1%',
                isPositive: true,
                backgroundColor: const Color(0xFF6366F1), // Modern Indigo
                isFilled: true,
              ),
              StatCard(
                title: 'Warehouse',
                value: warehouseCount,
                percentage: '+0.0%',
                isPositive: true,
                backgroundColor: const Color(0xFF8B5CF6), // Modern Violet
                isFilled: true,
              ),
            ],
            StatCard(
              title: 'Low Stock',
              value: lowStock,
              percentage: '+1.51%',
              isPositive: true,
              backgroundColor: const Color(0xFFF59E0B), // Modern Amber (Accent)
              isFilled: true,
            ),
            StatCard(
              title: 'Out of Stock',
              value: outOfStock,
              percentage: '-1.95%',
              isPositive: false,
              backgroundColor: AppColors.error,
              isFilled: true,
            ),
          ],
        );
      },
    );
  }
}

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String percentage;
  final bool isPositive;
  final Color? backgroundColor;
  final bool isFilled;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.percentage,
    required this.isPositive,
    this.backgroundColor,
    this.isFilled = false,
  });

  String _formatValue(String val) {
    if (val == '...' || val == '0') return val;

    // Check if it has a currency symbol
    bool hasCurrency = val.startsWith('₹');
    String numericOnly = val.replaceAll(RegExp(r'[^0-9.]'), '');

    double? number = double.tryParse(numericOnly);
    if (number == null) return val;

    String formatted = '';
    if (number >= 10000000) {
      // 1 Crore = 10 Million
      formatted = '${(number / 10000000).toStringAsFixed(1)}Cr';
    } else if (number >= 1000000) {
      // Million
      formatted = '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 100000) {
      // Lakh
      formatted = '${(number / 100000).toStringAsFixed(1)}L';
    } else if (number >= 1000) {
      // K
      formatted = '${(number / 1000).toStringAsFixed(1)}k';
    } else {
      formatted = number.toStringAsFixed(0);
    }

    // Remove trailing .0 for cleaner looks
    formatted = formatted.replaceAll('.0', '');

    return hasCurrency ? '₹$formatted' : formatted;
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = backgroundColor ?? AppColors.cardBackground;
    final contentColor = isFilled ? Colors.white : AppColors.textBlack;
    final labelColor =
        isFilled ? Colors.white.withOpacity(0.8) : AppColors.textGray;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: isFilled
            ? [
                BoxShadow(
                  color: bgColor.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : [],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: labelColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Icon(Icons.more_horiz, color: labelColor, size: 18),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  _formatValue(value),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: contentColor,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    percentage,
                    style: TextStyle(
                      color: isFilled
                          ? Colors.white
                          : (isPositive ? AppColors.secondary : Colors.red),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'from last week',
                    style: TextStyle(color: labelColor, fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
