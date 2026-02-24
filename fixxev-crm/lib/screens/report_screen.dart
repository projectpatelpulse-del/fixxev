import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../widgets/charts_section.dart';
import '../services/api_service.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _categoryData = [];
  List<dynamic> _allOrders = [];
  int _franchiseCount = 0;
  List<double> _monthlyRevenueData = [];
  List<String> _monthNames = [];
  bool _isLoading = true;
  String _selectedPeriod = 'Monthly';

  @override
  void initState() {
    super.initState();
    _fetchReportData();
  }

  Future<void> _fetchReportData() async {
    try {
      final products = await _apiService.getProducts();
      final orders = await _apiService.getOrders();
      final stores = await _apiService.getStores();

      // Calculate Category Distribution
      final Map<String, int> counts = {};
      for (var product in products) {
        final category = product['categoryName'] ?? 'Uncategorized';
        counts[category] = (counts[category] ?? 0) + 1;
      }

      final categoryData = counts.entries
          .map((e) => {
                'name': e.key,
                'value': e.value,
              })
          .toList();

      // Sort by count descending
      categoryData
          .sort((a, b) => (b['value'] as int).compareTo(a['value'] as int));

      if (mounted) {
        setState(() {
          _categoryData = categoryData;
          _allOrders = orders;
          _franchiseCount = stores.length;
          _calculateMonthlyRevenue();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching report data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Map<String, int> _calculateGrowthStats() {
    final now = DateTime.now();
    DateTime startDate;

    if (_selectedPeriod == 'Weekly') {
      startDate = now.subtract(const Duration(days: 7));
    } else if (_selectedPeriod == 'Monthly') {
      startDate = DateTime(now.year, now.month - 1, now.day);
    } else {
      // Yearly
      startDate = DateTime(now.year - 1, now.month, now.day);
    }

    final periodOrders = _allOrders.where((order) {
      final date = DateTime.parse(order['createdAt']);
      return date.isAfter(startDate);
    }).toList();

    int online = 0;
    int franchise = 0;
    int offline = 0;

    for (var order in periodOrders) {
      final source = (order['source'] ?? '').toString().toLowerCase();
      if (source == 'online')
        online++;
      else if (source == 'franchise')
        franchise++;
      else if (source == 'offline') offline++;
    }

    return {
      'total': periodOrders.length,
      'online': online,
      'franchise': franchise,
      'offline': offline,
    };
  }

  void _calculateMonthlyRevenue() {
    final now = DateTime.now();
    List<double> revenue = [];
    List<String> monthNames = [];
    final List<String> months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];

    for (int i = 5; i >= 0; i--) {
      final targetMonth = DateTime(now.year, now.month - i, 1);
      final monthName = months[targetMonth.month - 1];
      monthNames.add(monthName);

      double monthTotal = 0;
      for (var order in _allOrders) {
        final orderDate = DateTime.parse(order['createdAt']);
        if (orderDate.year == targetMonth.year &&
            orderDate.month == targetMonth.month) {
          monthTotal += (order['totalAmount'] as num).toDouble();
        }
      }
      revenue.add(monthTotal);
    }

    _monthlyRevenueData = revenue;
    _monthNames = monthNames;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(child: Sidebar(activePage: 'Report', isDrawer: true))
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: 'Report')),
          Expanded(
            child: Container(
              color: AppColors.mainBackground,
              child: Column(
                children: [
                  if (_isLoading) const LinearProgressIndicator(),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(isMobile ? 16 : 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const DashboardHeader(showSearch: false),
                          const SizedBox(height: 32),
                          if (isMobile)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Analytics Report',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textBlack,
                                      ),
                                ),
                                const SizedBox(height: 16),
                                _buildTypeSelector(),
                              ],
                            )
                          else
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Analytics Report',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textBlack,
                                      ),
                                ),
                                _buildTypeSelector(),
                              ],
                            ),
                          const SizedBox(height: 24),
                          _ReportSummaryRow(
                            franchiseCount: _franchiseCount,
                            growthStats: _calculateGrowthStats(),
                          ),
                          const SizedBox(height: 32),
                          if (isMobile)
                            Column(
                              children: [
                                _buildRevenueChart(),
                                const SizedBox(height: 24),
                                ProfitByCategoryChart(
                                    categoryData: _categoryData),
                              ],
                            )
                          else
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 2, child: _buildRevenueChart()),
                                const SizedBox(width: 24),
                                Expanded(
                                    flex: 1,
                                    child: ProfitByCategoryChart(
                                        categoryData: _categoryData)),
                              ],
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
    );
  }

  Widget _buildTypeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _TypeButton(
            label: 'Weekly',
            isActive: _selectedPeriod == 'Weekly',
            onTap: () => setState(() => _selectedPeriod = 'Weekly'),
          ),
          _TypeButton(
            label: 'Monthly',
            isActive: _selectedPeriod == 'Monthly',
            onTap: () => setState(() => _selectedPeriod = 'Monthly'),
          ),
          _TypeButton(
            label: 'Yearly',
            isActive: _selectedPeriod == 'Yearly',
            onTap: () => setState(() => _selectedPeriod = 'Yearly'),
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueChart() {
    if (_monthlyRevenueData.isEmpty) return const SizedBox.shrink();

    double maxRevenue =
        _monthlyRevenueData.reduce((curr, next) => curr > next ? curr : next);
    if (maxRevenue == 0)
      maxRevenue = 100; // Fallback to avoid division by zero or empty view
    final double maxY = (maxRevenue * 1.2).ceilToDouble(); // Add 20% headroom

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Revenue Growth',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 300,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => Colors.blueGrey,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        '₹${rod.toY.toInt()}',
                        const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        int index = value.toInt();
                        if (index >= 0 && index < _monthNames.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(_monthNames[index],
                                style: const TextStyle(
                                    color: AppColors.textGray, fontSize: 12)),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(_monthlyRevenueData.length, (index) {
                  return _makeGroupData(index, _monthlyRevenueData[index]);
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  BarChartGroupData _makeGroupData(int x, double y) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: x % 2 == 0 ? AppColors.primary : AppColors.secondary,
          width: 40,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(6),
            topRight: Radius.circular(6),
          ),
        ),
      ],
    );
  }
}

class _TypeButton extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  const _TypeButton(
      {required this.label, required this.isActive, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isActive
              ? [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2))
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? AppColors.primary : AppColors.textGray,
            fontSize: 13,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _ReportSummaryRow extends StatelessWidget {
  final int franchiseCount;
  final Map<String, int> growthStats;
  const _ReportSummaryRow(
      {required this.franchiseCount, required this.growthStats});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = 3;
        if (constraints.maxWidth < 600) {
          crossAxisCount = 1;
        }

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: (crossAxisCount == 1) ? 2.0 : 2.0,
          children: [
            _SummaryCard(
              title: 'Active Franchises',
              value: franchiseCount.toString(),
              icon: Icons.business_center_outlined,
              color: AppColors.primary,
            ),
            _SummaryCard(
              title: 'Customer Growth',
              value: growthStats['total'].toString(),
              icon: Icons.trending_up,
              color: AppColors.secondary,
              isBreakdown: true,
              online: growthStats['online']!,
              franchise: growthStats['franchise']!,
              offline: growthStats['offline']!,
            ),
            const _SummaryCard(
              title: 'Conversion Rate',
              value: '3.5%',
              icon: Icons.pie_chart,
              color: Colors.orange,
            ),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool isBreakdown;
  final int online;
  final int franchise;
  final int offline;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.isBreakdown = false,
    this.online = 0,
    this.franchise = 0,
    this.offline = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textGray,
                        fontSize: 11,
                      ),
                    ),
                    Text(
                      value,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isBreakdown) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _miniStat('Online', online),
                _miniStat('Franchise', franchise),
                _miniStat('Offline', offline),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _miniStat(String label, int count) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: AppColors.textBlack,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: AppColors.textGray,
          ),
        ),
      ],
    );
  }
}
