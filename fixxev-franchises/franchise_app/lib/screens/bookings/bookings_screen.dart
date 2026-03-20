import 'package:franchise_app/core/api_service.dart';
import 'package:flutter/material.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:franchise_app/core/app_text_styles.dart';
import 'package:franchise_app/models/booking_model.dart';
import 'package:franchise_app/widgets/common/dark_stat_card.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:franchise_app/screens/bookings/widgets/booking_card.dart';

class BookingsScreen extends StatefulWidget {
  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Dio _dio = Dio(BaseOptions(baseUrl: ApiService().baseUrl));
  List<Booking> _bookings = [];
  double _totalRevenue = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    final prefs = await SharedPreferences.getInstance();
    final franchiseId =
        prefs.getString('franchise_id') ?? '696f38bc234900fccddfb757';
    setState(() => _isLoading = true);
    try {
      final response = await _dio.get('bookings/franchise/$franchiseId');
      setState(() {
        _bookings =
            (response.data as List).map((b) => Booking.fromJson(b)).toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _totalRevenue = _bookings
            .where((b) => b.status == 'completed')
            .fold(0.0, (sum, b) => sum + b.totalAmount);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text('Bookings', style: AppTextStyles.heading2),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primaryGreen,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppColors.primaryGreen,
          isScrollable: true,
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Pending'),
            Tab(text: 'In Progress'),
            Tab(text: 'Completed'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildStats(),
                const SizedBox(height: 16),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildBookingList(_bookings),
                      _buildBookingList(
                        _bookings
                            .where(
                              (b) =>
                                  b.status == 'pending' ||
                                  b.status == 'confirmed',
                            )
                            .toList(),
                      ),
                      _buildBookingList(
                        _bookings
                            .where((b) => b.status == 'in-progress')
                            .toList(),
                      ),
                      _buildBookingList(
                        _bookings
                            .where((b) => b.status == 'completed')
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStats() {
    return Container(
      height: 185,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          DarkStatCard(
            title: 'Total Bookings',
            value: _bookings.length.toString(),
            icon: Icons.today,
          ),
          const SizedBox(width: 8),
          DarkStatCard(
            title: 'Total Revenue',
            value: '₹${_totalRevenue.toStringAsFixed(0)}',
            icon: Icons.currency_rupee_rounded,
          ),
          const SizedBox(width: 8),
          DarkStatCard(
            title: 'In Progress',
            value: _bookings
                .where((b) => b.status == 'in-progress')
                .length
                .toString(),
            icon: Icons.handyman,
          ),
          const SizedBox(width: 8),
          DarkStatCard(
            title: 'Completed',
            value: _bookings
                .where((b) => b.status == 'completed')
                .length
                .toString(),
            icon: Icons.check_circle,
          ),
        ],
      ),
    );
  }

  Widget _buildBookingList(List<Booking> list) {
    if (list.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadBookings,
        child: ListView(
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.2),
            Center(
              child: Column(
                children: [
                  Icon(
                    Icons.assignment_outlined,
                    size: 64,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text('No bookings found', style: AppTextStyles.bodyLarge),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadBookings,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final booking = list[index];
          return BookingCard(
            booking: booking,
            onTap: () => context.push('/booking-details/${booking.id}'),
          );
        },
      ),
    );
  }
}
