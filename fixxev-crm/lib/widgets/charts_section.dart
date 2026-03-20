import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../constants/colors.dart';

class ChartsSection extends StatelessWidget {
  final List<dynamic>? ordersData;

  const ChartsSection({super.key, this.ordersData});

  @override
  Widget build(BuildContext context) {
    return OrderSummaryChart(ordersData: ordersData);
  }
}

class ProfitByCategoryChart extends StatelessWidget {
  final List<dynamic>? categoryData;
  const ProfitByCategoryChart({super.key, this.categoryData});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top Categories',
            style: TextStyle(
              color: AppColors.textBlack,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          if (categoryData == null || categoryData!.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Text('No category data available',
                    style: TextStyle(color: AppColors.textGray)),
              ),
            )
          else
            ...List.generate(
              (categoryData!.length > 5 ? 5 : categoryData!.length),
              (index) {
                final category = categoryData![index];
                final name = category['name'] ?? 'Unknown';
                final value = (category['value'] as num).toDouble();

                // Calculate percentage relative to the highest value for visual scaling
                // or relative to total. Image seems to show absolute percentages.
                final double total = categoryData!.fold(
                    0, (sum, item) => sum + (item['value'] as num).toDouble());
                final double percentage = total > 0 ? (value / total) * 100 : 0;

                return _buildCategoryBar(name, percentage);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryBar(String label, double percentage) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: AppColors.textBlack,
                ),
              ),
              Text(
                '${percentage.toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.textBlack,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 6,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(3),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: percentage / 100,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                  ),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OrderSummaryChart extends StatefulWidget {
  final List<dynamic>? ordersData;
  const OrderSummaryChart({super.key, this.ordersData});

  @override
  State<OrderSummaryChart> createState() => _OrderSummaryChartState();
}

class _OrderSummaryChartState extends State<OrderSummaryChart> {
  String _selectedPeriod = 'This Week';

  @override
  Widget build(BuildContext context) {
    // Process ordersData
    List<FlSpot> spots = [];
    double maxVal = 5;
    int totalWeeklyOrders = 0;

    // Handle 14 days of data from backend
    List<dynamic> currentData = [];
    if (widget.ordersData != null && widget.ordersData!.length >= 7) {
      if (_selectedPeriod == 'This Week') {
        currentData = widget.ordersData!.sublist(widget.ordersData!.length - 7);
      } else {
        // Last Week is the 7 days before This Week
        int start = widget.ordersData!.length - 14;
        if (start < 0) start = 0;
        int end = widget.ordersData!.length - 7;
        currentData = widget.ordersData!.sublist(start, end);
      }
    } else {
      currentData = widget.ordersData ?? [];
    }

    if (currentData.isNotEmpty) {
      for (int i = 0; i < currentData.length; i++) {
        double val = (currentData[i] as num).toDouble();
        spots.add(FlSpot(i.toDouble(), val));
        if (val > maxVal) maxVal = val;
        totalWeeklyOrders += val.toInt();
      }
    } else {
      spots = List.generate(7, (i) => FlSpot(i.toDouble(), 0));
    }

    // Day names for the selected period
    final now = DateTime.now();
    final List<String> weekDays = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun'
    ];

    // If "Last Week", we offset the labels by 7 days
    int offset = (_selectedPeriod == 'This Week') ? 0 : 7;

    List<String> labels = List.generate(7, (i) {
      // i=6 is "today" (if offset=0) or "7 days ago" (if offset=7)
      int weekdayIndex = ((now.weekday - 1 - (6 - i) - offset) % 7 + 7) % 7;
      return weekDays[weekdayIndex];
    });

    final double maxY = (maxVal * 1.25).ceilToDouble();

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
              Column(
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
                      Text(
                          '${_selectedPeriod == 'This Week' ? 'Weekly' : 'Last Week'} Orders: $totalWeeklyOrders',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 8),
                      const Text('Trend',
                          style: TextStyle(
                              color: AppColors.textGray, fontSize: 12)),
                    ],
                  ),
                ],
              ),
              DropdownButton<String>(
                value: _selectedPeriod,
                underline: const SizedBox(),
                style: const TextStyle(color: AppColors.textGray, fontSize: 12),
                icon: const Icon(Icons.keyboard_arrow_down, size: 16),
                items: ['This Week', 'Last Week'].map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedPeriod = val);
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.grey.withOpacity(0.1),
                    strokeWidth: 1,
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (spot) => AppColors.primary,
                    getTooltipItems: (List<LineBarSpot> touchedSpots) {
                      return touchedSpots.map((spot) {
                        return LineTooltipItem(
                          '${spot.y.toInt()} Orders',
                          const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        );
                      }).toList();
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        int index = value.toInt();
                        if (index >= 0 && index < 7) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(labels[index],
                                style: const TextStyle(
                                    color: AppColors.textGray,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500)),
                          );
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
                minX: 0,
                maxX: 6,
                minY: 0,
                maxY: maxY,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    color: AppColors.secondary,
                    barWidth: 4,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) =>
                          FlDotCirclePainter(
                        radius: 4,
                        color: Colors.white,
                        strokeWidth: 2,
                        strokeColor: AppColors.secondary,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          AppColors.secondary.withOpacity(0.3),
                          AppColors.secondary.withOpacity(0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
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
