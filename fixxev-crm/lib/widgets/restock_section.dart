import 'package:flutter/material.dart';
import '../constants/colors.dart';

class RestockSection extends StatelessWidget {
  const RestockSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Upcoming Restock',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  TextButton(
                      onPressed: () {},
                      child: const Text('View All (38)',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textGray))),
                ],
              ),
              const SizedBox(height: 16),
              _buildRestockItem(
                  'Waterproof Ankle Boots', '50 Pcs', 'April 25, 2029'),
              _buildRestockItem(
                  'Vegan Leather Tote Bag', '40 Pcs', 'April 30, 2029'),
              _buildRestockItem(
                  'Men\'s Running Sneakers', '30 Pcs', 'May 5, 2029'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRestockItem(String title, String qty, String date) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.inventory_2_outlined,
                size: 20, color: AppColors.textGray),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13),
                    overflow: TextOverflow.ellipsis),
                if (date.isNotEmpty)
                  Text(date,
                      style: const TextStyle(
                          color: AppColors.textGray, fontSize: 10)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(qty,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
        ],
      ),
    );
  }
}
