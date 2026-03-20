import 'dart:async';
import 'package:flutter/material.dart';
import 'package:franchise_app/core/api_service.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:franchise_app/core/socket_service.dart';
import 'package:franchise_app/screens/notifications/notifications_screen.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:animate_do/animate_do.dart';
import 'package:google_fonts/google_fonts.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final Dio _dio = Dio(BaseOptions(baseUrl: ApiService().baseUrl));
  StreamSubscription? _inventorySubscription;
  Map<String, dynamic>? _dashboardData;
  bool _isLoading = true;
  final PageController _pageController = PageController(viewportFraction: 0.85);

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _inventorySubscription = SocketService().inventoryUpdateStream.listen(
      (_) => _loadDashboardData(),
    );
  }

  @override
  void dispose() {
    _inventorySubscription?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('franchise_id') ?? '696f38bc234900fccddfb757';
      final response = await _dio.get('franchises/dashboard/$id');
      setState(() {
        _dashboardData = response.data;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final franchise = _dashboardData?['franchise'] ?? {};
    final stats = _dashboardData?['stats'] ?? {};
    final recentBookings = _dashboardData?['recentBookings'] as List? ?? [];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        toolbarHeight: 80,
        backgroundColor: Colors.white,
        elevation: 0,
        title: FadeInLeft(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome Back,',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                franchise['name'] ?? 'Fixxev Partner',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  color: AppColors.primaryBlack,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        actions: [
          FadeInRight(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                icon: const Icon(
                  Icons.notifications_active_outlined,
                  color: Colors.black,
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const FranchiseNotificationsScreen(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Featured Animated Stats Carousel
              const SizedBox(height: 10),
              SizedBox(
                height: 180,
                child: PageView(
                  controller: _pageController,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    FadeInUp(
                      delay: const Duration(milliseconds: 100),
                      child: _buildFeaturedCard(
                        'Total Bookings',
                        '${stats['totalBookings'] ?? 0}',
                        '${stats['completedBookings'] ?? 0} Completed',
                        Icons.calendar_month_outlined,
                        [const Color(0xFF1E1E1E), const Color(0xFF000000)],
                      ),
                    ),
                    FadeInUp(
                      delay: const Duration(milliseconds: 150),
                      child: _buildFeaturedCard(
                        'Total Revenue',
                        '₹${_dashboardData?['revenue']?['total'] ?? 0}',
                        'Lifetime Earnings',
                        Icons.currency_rupee_rounded,
                        [
                          const Color(0xFF0F2027),
                          const Color(0xFF203A43),
                          const Color(0xFF2C5364),
                        ],
                      ),
                    ),
                    FadeInUp(
                      delay: const Duration(milliseconds: 200),
                      child: _buildFeaturedCard(
                        "Today's Revenue",
                        '₹${_dashboardData?['revenue']?['today'] ?? 0}',
                        'Generated Today',
                        Icons.today_rounded,
                        [const Color(0xFFF2994A), const Color(0xFFF2C94C)],
                      ),
                    ),
                    FadeInUp(
                      delay: const Duration(milliseconds: 250),
                      child: _buildFeaturedCard(
                        'Total Services',
                        '${stats['serviceCount'] ?? 0}',
                        'Active offerings',
                        Icons.build_circle_outlined,
                        [const Color(0xFF11998e), const Color(0xFF38ef7d)],
                      ),
                    ),
                    FadeInUp(
                      delay: const Duration(milliseconds: 300),
                      child: _buildFeaturedCard(
                        'Total Technicians',
                        '${stats['technicianCount'] ?? 0}',
                        'Expert team on duty',
                        Icons.people_outline_rounded,
                        [const Color(0xFF00B4DB), const Color(0xFF0083B0)],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // 2. Business Overviews Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Business Overviews',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildOverviewGrid(stats),

              const SizedBox(height: 32),

              // 3. Recent Job Pipeline
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Service Pipeline',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    TextButton(
                      onPressed: () {},
                      child: Text(
                        'View Flow',
                        style: TextStyle(color: Colors.blue[700]),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _buildModernPipeline(stats),

              const SizedBox(height: 32),

              // 4. Recent Activity
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Recent Service Bookings',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (recentBookings.isEmpty)
                const Center(child: Text('No active bookings'))
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: recentBookings.take(5).length,
                  itemBuilder: (context, index) {
                    final b = recentBookings[index];
                    return FadeInUp(
                      delay: Duration(milliseconds: index * 100),
                      child: _buildModernBookingTile(b),
                    );
                  },
                ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturedCard(
    String title,
    String value,
    String sub,
    IconData icon,
    List<Color> colors,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: colors.last.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title.toUpperCase(),
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              Icon(icon, color: Colors.white, size: 20),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                sub,
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.white60,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewGrid(Map stats) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 1.1,
        children: [
          _buildSummaryCard(
            'Bookings',
            '${stats['pendingBookings'] ?? 0} Pending',
            Icons.calendar_today_rounded,
            Colors.orange[50]!,
            Colors.orange[700]!,
          ),
          _buildSummaryCard(
            'Technicians',
            '${stats['technicianCount'] ?? 0} On Duty',
            Icons.people_outline_rounded,
            Colors.blue[50]!,
            Colors.blue[700]!,
          ),
          _buildSummaryCard(
            'Services',
            '${stats['serviceCount'] ?? 0} Active',
            Icons.build_circle_outlined,
            Colors.green[50]!,
            Colors.green[700]!,
          ),
          _buildSummaryCard(
            'Inventory',
            '${stats['lowStockCount'] ?? 0} Low Stock',
            Icons.inventory_2_outlined,
            Colors.purple[50]!,
            Colors.purple[700]!,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    String title,
    String val,
    IconData icon,
    Color bg,
    Color iconColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Colors.black87,
                ),
              ),
              Text(
                val,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModernPipeline(Map stats) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.grey[100]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildFlowStep(
            'Pending',
            stats['pendingBookings']?.toString() ?? '0',
            Colors.orange,
          ),
          _buildFlowArrow(),
          _buildFlowStep(
            'Ongoing',
            stats['ongoingBookings']?.toString() ?? '0',
            Colors.blue,
          ),
          _buildFlowArrow(),
          _buildFlowStep(
            'Done',
            stats['completedBookings']?.toString() ?? '0',
            Colors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildFlowStep(String l, String c, Color col) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: col.withOpacity(0.08),
            shape: BoxShape.circle,
          ),
          child: Text(
            c,
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              color: col,
              fontSize: 18,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.black54,
          ),
        ),
      ],
    );
  }

  Widget _buildFlowArrow() {
    return Icon(Icons.chevron_right_rounded, color: Colors.grey[300]);
  }

  Widget _buildModernBookingTile(dynamic b) {
    final status = (b['status'] ?? 'pending').toString().toLowerCase();
    Color statusCol = Colors.orange;
    if (status == 'confirmed') statusCol = Colors.green;
    if (status == 'in-progress') statusCol = Colors.blue;
    if (status == 'completed') statusCol = AppColors.primaryGreen;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.electric_scooter_rounded,
              color: Colors.grey[400],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b['userDetails']?['name'] ?? 'Customer',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                Text(
                  b['vehicleDetails']?['model'] ?? 'EV Vehicle',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: statusCol.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              status.toUpperCase(),
              style: GoogleFonts.plusJakartaSans(
                color: statusCol,
                fontWeight: FontWeight.bold,
                fontSize: 9,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
