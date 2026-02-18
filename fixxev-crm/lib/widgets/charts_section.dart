import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../constants/colors.dart';

import '../widgets/responsive.dart';

class ChartsSection extends StatelessWidget {
  final List<dynamic>? categoryData;
  final List<dynamic>? ordersData;

  const ChartsSection({super.key, this.categoryData, this.ordersData});

  @override
  Widget build(BuildContext context) {
    if (Responsive.isMobile(context)) {
      return Column(
        children: [
          ProfitByCategoryChart(categoryData: categoryData),
          const SizedBox(height: 24),
          OrderSummaryChart(ordersData: ordersData),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
            flex: 2, child: ProfitByCategoryChart(categoryData: categoryData)),
        const SizedBox(width: 24),
        Expanded(flex: 3, child: OrderSummaryChart(ordersData: ordersData)),
      ],
    );
  }
}

class ProfitByCategoryChart extends StatelessWidget {
  final List<dynamic>? categoryData;
  const ProfitByCategoryChart({super.key, this.categoryData});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final bool isNarrow = constraints.maxWidth < 500;
      final bool isMobile = Responsive.isMobile(context);

      // Prepare data
      List<dynamic> data = categoryData ?? [];
      if (data.isEmpty) {
        // Show dummy if no data
        data = [
          {'name': 'No Data', 'value': 1}
        ];
      }

      final double total =
          data.fold(0, (sum, item) => sum + (item['value'] ?? 0));

      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Inventory by Category', // Changed Title
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textBlack,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (isNarrow || isMobile)
              Column(
                children: [
                  _buildPieChart(data, total),
                  const SizedBox(height: 32),
                  _buildLegend(context, data, total),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPieChart(data, total),
                  const SizedBox(width: 24),
                  Expanded(child: _buildLegend(context, data, total)),
                ],
              ),
          ],
        ),
      );
    });
  }

  Widget _buildPieChart(List<dynamic> data, double total) {
    List<Color> colors = [
      AppColors.secondary,
      AppColors.primary,
      Colors.orange,
      Colors.red,
      Colors.grey
    ];

    return Center(
      child: SizedBox(
        height: 180,
        width: 180,
        child: PieChart(
          PieChartData(
            sectionsSpace: 0,
            centerSpaceRadius: 60,
            sections: List.generate(data.length, (i) {
              final item = data[i];
              final double value = (item['value'] as num).toDouble();
              return PieChartSectionData(
                color: colors[i % colors.length],
                value: value,
                radius: 25,
                showTitle: false,
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildLegend(BuildContext context, List<dynamic> data, double total) {
    List<Color> colors = [
      AppColors.secondary,
      AppColors.primary,
      Colors.orange,
      Colors.red,
      Colors.grey
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Total Products',
            style: TextStyle(color: AppColors.textGray, fontSize: 12)),
        Text(total.toInt().toString(),
            style: const TextStyle(
                color: AppColors.textBlack,
                fontSize: 22,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        ...List.generate(data.length, (i) {
          if (i >= 4) return const SizedBox.shrink(); // Limit legend
          final item = data[i];
          final double val = (item['value'] as num).toDouble();
          final percent =
              total > 0 ? ((val / total) * 100).toStringAsFixed(0) + '%' : '0%';
          return _CategoryLegend(
              color: colors[i % colors.length],
              title: item['name'],
              percentage: percent,
              value: val.toInt().toString());
        }),
      ],
    );
  }
}

class OrderSummaryChart extends StatelessWidget {
  final List<dynamic>? ordersData;
  const OrderSummaryChart({super.key, this.ordersData});

  @override
  Widget build(BuildContext context) {
    // Process ordersData
    List<FlSpot> spots = [];
    if (ordersData != null && ordersData!.isNotEmpty) {
      for (int i = 0; i < ordersData!.length; i++) {
        spots.add(FlSpot(i.toDouble(), (ordersData![i] as num).toDouble()));
      }
    } else {
      spots = const [
        FlSpot(0, 0),
        FlSpot(1, 0),
        FlSpot(2, 0),
        FlSpot(3, 0),
        FlSpot(4, 0),
        FlSpot(5, 0),
        FlSpot(6, 0)
      ];
    }

    return Container(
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
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order Summary',
                    style: TextStyle(
                      color: AppColors.textBlack,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Text('Weekly Orders',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(width: 4),
                      Text('Trend',
                          style: TextStyle(
                              color: AppColors.textGray, fontSize: 12)),
                    ],
                  ),
                ],
              ),
              DropdownButton<String>(
                value: 'This Week',
                underline: const SizedBox(),
                style: const TextStyle(color: AppColors.textGray, fontSize: 12),
                icon: const Icon(Icons.keyboard_arrow_down, size: 16),
                items: ['This Week', 'Last Week'].map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (_) {},
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: false),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value >= 0 && value < 7) {
                          return Text((value + 1).toInt().toString(),
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 10));
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: AppColors.secondary,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.secondary.withValues(alpha: 0.1),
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
}

class _CategoryLegend extends StatelessWidget {
  final Color color;
  final String title;
  final String percentage;
  final String value;

  const _CategoryLegend({
    required this.color,
    required this.title,
    required this.percentage,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.textGray),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            percentage,
            style: const TextStyle(
                fontSize: 11,
                color: AppColors.textGray,
                fontWeight: FontWeight.w500),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textBlack),
          ),
        ],
      ),
    );
  }
}
