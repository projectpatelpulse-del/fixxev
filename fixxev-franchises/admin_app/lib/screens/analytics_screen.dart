import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final ApiService _apiService = ApiService();
  Map<String, dynamic>? _data;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAnalytics();
  }

  Future<void> _fetchAnalytics() async {
    setState(() => _isLoading = true);
    try {
      final data = await _apiService.getAnalytics();
      setState(() {
        _data = data;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Analytics Error: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_data == null) {
      return const Scaffold(
        body: Center(child: Text('Failed to load analytics')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Platform Analytics',
          style: GoogleFonts.plusJakartaSans(
            color: const Color(0xFF1E293B),
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF4F46E5)),
            onPressed: _fetchAnalytics,
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Key Metrics Section
            _buildSectionHeader('Key Performance Indicators'),
            const SizedBox(height: 16),
            _buildMetricsGrid(),

            const SizedBox(height: 32),

            // 2 & 3. Trends & Distribution
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth > 900) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: _buildRevenueTrends()),
                      const SizedBox(width: 24),
                      Expanded(child: _buildBookingDistribution()),
                    ],
                  );
                }
                return Column(
                  children: [
                    _buildRevenueTrends(),
                    const SizedBox(height: 24),
                    _buildBookingDistribution(),
                  ],
                );
              },
            ),

            const SizedBox(height: 32),

            // 4 & 5. Franchise & User Growth
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth > 900) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildFranchisePerformance()),
                      const SizedBox(width: 24),
                      Expanded(child: _buildUserGrowth()),
                    ],
                  );
                }
                return Column(
                  children: [
                    _buildFranchisePerformance(),
                    const SizedBox(height: 24),
                    _buildUserGrowth(),
                  ],
                );
              },
            ),

            const SizedBox(height: 32),

            // 6 & 7. Services & Vehicles
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth > 900) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildPopularServices()),
                      const SizedBox(width: 24),
                      Expanded(child: _buildVehicleDistribution()),
                    ],
                  );
                }
                return Column(
                  children: [
                    _buildPopularServices(),
                    const SizedBox(height: 24),
                    _buildVehicleDistribution(),
                  ],
                );
              },
            ),

            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF1E293B),
      ),
    );
  }

  Widget _buildMetricsGrid() {
    final overview = _data!['overview'];
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: MediaQuery.of(context).size.width > 1200
          ? 4
          : (MediaQuery.of(context).size.width > 600 ? 2 : 1),
      childAspectRatio: 2.5,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      children: [
        _buildMetricCard(
          'Total Revenue',
          '₹${overview['totalRevenue']}',
          Icons.payments_rounded,
          const Color(0xFF4F46E5),
        ),
        _buildMetricCard(
          'Total Bookings',
          '${overview['totalBookings']}',
          Icons.calendar_today_rounded,
          const Color(0xFF10B981),
        ),
        _buildMetricCard(
          'Total Users',
          '${overview['totalUsers']}',
          Icons.people_rounded,
          const Color(0xFFF59E0B),
        ),
        _buildMetricCard(
          'Franchises',
          '${overview['totalFranchises']}',
          Icons.store_rounded,
          const Color(0xFFEF4444),
        ),
      ],
    );
  }

  Widget _buildMetricCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: const Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueTrends() {
    final trends = _data!['trends'];
    final labels = trends['labels'] as List;
    final revenue = trends['revenue'] as List;

    return _buildChartContainer(
      'Revenue Trends (Last 7 Days)',
      height: 350,
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (value.toInt() < labels.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        labels[value.toInt()],
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                    );
                  }
                  return const Text('');
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(
                revenue.length,
                (i) => FlSpot(i.toDouble(), (revenue[i] as num).toDouble()),
              ),
              isCurved: true,
              color: const Color(0xFF4F46E5),
              barWidth: 4,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: const Color(0xFF4F46E5).withOpacity(0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingDistribution() {
    final stats = _data!['bookingStats'];
    return _buildChartContainer(
      'Booking Status',
      height: 350,
      child: PieChart(
        PieChartData(
          sectionsSpace: 4,
          centerSpaceRadius: 40,
          sections: [
            PieChartSectionData(
              value: (stats['pending'] as num).toDouble(),
              title: 'Pending',
              color: Colors.orange,
              radius: 50,
              titleStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            PieChartSectionData(
              value: (stats['completed'] as num).toDouble(),
              title: 'Done',
              color: Colors.green,
              radius: 50,
              titleStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            PieChartSectionData(
              value: (stats['cancelled'] as num).toDouble(),
              title: 'Cancel',
              color: Colors.red,
              radius: 50,
              titleStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            PieChartSectionData(
              value:
                  (stats['inProgress'] as num).toDouble() +
                  (stats['confirmed'] as num).toDouble(),
              title: 'Active',
              color: Colors.blue,
              radius: 50,
              titleStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFranchisePerformance() {
    final franchises = _data!['performance']['franchises'] as List;
    return _buildChartContainer(
      'Top Franchises (by Revenue)',
      height: 350,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: franchises.length,
        separatorBuilder: (_, __) => const Divider(),
        itemBuilder: (context, index) {
          final f = franchises[index];
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFF1F5F9),
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  color: Color(0xFF4F46E5),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(
              f['name'],
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('Bookings: ${f['bookings']}'),
            trailing: Text(
              '₹${f['revenue']}',
              style: const TextStyle(
                color: Color(0xFF10B981),
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildUserGrowth() {
    final growth = _data!['trends']['userGrowth'] as List;
    final labels = _data!['trends']['labels'] as List;

    return _buildChartContainer(
      'User Growth (New Users)',
      height: 350,
      child: BarChart(
        BarChartData(
          gridData: const FlGridData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (value.toInt() < labels.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        labels[value.toInt()],
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                    );
                  }
                  return const Text('');
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(
            growth.length,
            (i) => BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: (growth[i] as num).toDouble(),
                  color: const Color(0xFFF59E0B),
                  width: 16,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPopularServices() {
    final services = _data!['performance']['services'] as List;
    return _buildChartContainer(
      'Most Popular Services',
      height: 350,
      child: BarChart(
        BarChartData(
          gridData: const FlGridData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (value.toInt() < services.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        services[value.toInt()]['name']
                            .toString()
                            .split(' ')
                            .first,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                    );
                  }
                  return const Text('');
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(
            services.length,
            (i) => BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: (services[i]['count'] as num).toDouble(),
                  color: const Color(0xFF4F46E5),
                  width: 24,
                  borderRadius: BorderRadius.circular(8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVehicleDistribution() {
    final vehicles = _data!['performance']['vehicles'] as List;
    return _buildChartContainer(
      'Service Distribution by Model',
      height: 350,
      child: PieChart(
        PieChartData(
          sectionsSpace: 2,
          centerSpaceRadius: 0,
          sections: vehicles.map((v) {
            return PieChartSectionData(
              value: (v['count'] as num).toDouble(),
              title: '${v['model']}',
              radius: 100,
              titleStyle: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              color: Colors
                  .primaries[vehicles.indexOf(v) % Colors.primaries.length],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildChartContainer(
    String title, {
    required Widget child,
    double height = 300,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(height: height - 80, child: child),
        ],
      ),
    );
  }
}
