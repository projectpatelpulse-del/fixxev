import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

class ServicesScreen extends StatefulWidget {
  final String? initialCategory;

  const ServicesScreen({super.key, this.initialCategory});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<String> _categories = [
    'All',
    'Maintenance',
    'Repairs',
    'Cleaning',
    'Roadside',
    'Inspection',
  ];

  final List<Map<String, dynamic>> _allServices = [
    {
      'id': 's1',
      'title': 'General EV Checkup',
      'description':
          'Comprehensive 50-point inspection including battery health check, motor diagnostics, and fluid top-ups.',
      'category': 'Inspection',
      'price': '₹499',
      'duration': '45 mins',
      'rating': 4.8,
      'image': Icons.health_and_safety,
      'color': Colors.blue,
    },
    {
      'id': 's2',
      'title': 'High-Speed Charging',
      'description':
          'Book a slot at our premium DC fast charging stations. Up to 150kW charging speeds.',
      'category': 'Maintenance',
      'price': '₹15/kWh',
      'duration': '30-60 mins',
      'rating': 4.9,
      'image': Icons.electrical_services,
      'color': Colors.green,
    },
    {
      'id': 's3',
      'title': 'Brake Pad Replacement',
      'description':
          'Professional replacement of worn-out brake pads with genuine OEM parts. Includes caliper check.',
      'category': 'Repairs',
      'price': '₹1,299',
      'duration': '2 hours',
      'rating': 4.7,
      'image': Icons.disc_full,
      'color': Colors.red,
    },
    {
      'id': 's4',
      'title': 'Deep Interior Cleaning',
      'description':
          'Complete interior detailing: vacuuming, upholstery shampoo, dashboard polishing, and sanitization.',
      'category': 'Cleaning',
      'price': '₹899',
      'duration': '1.5 hours',
      'rating': 4.6,
      'image': Icons.cleaning_services,
      'color': Colors.purple,
    },
    {
      'id': 's5',
      'title': 'Emergency Towing',
      'description':
          '24/7 flatbed towing service to the nearest charging station or service center within 20km.',
      'category': 'Roadside',
      'price': '₹1,499',
      'duration': '30 mins ETA',
      'rating': 4.9,
      'image': Icons.car_crash,
      'color': Colors.orange,
    },
    {
      'id': 's6',
      'title': 'Tire Rotation & Alignment',
      'description':
          'Improve tire life and vehicle handling with precision 3D wheel alignment and rotation.',
      'category': 'Maintenance',
      'price': '₹799',
      'duration': '1 hour',
      'rating': 4.5,
      'image': Icons.tire_repair,
      'color': Colors.teal,
    },
    {
      'id': 's7',
      'title': 'Software Update',
      'description':
          'Official firmware updates for BMS, motor controller, and infotainment system.',
      'category': 'Maintenance',
      'price': '₹299',
      'duration': '30 mins',
      'rating': 4.8,
      'image': Icons.system_update,
      'color': Colors.indigo,
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _categories.length, vsync: this);

    // Auto-select tab if initialCategory is provided
    if (widget.initialCategory != null) {
      // Find index or mapping logic.
      // For now, simple mapping:
      int index = 0;
      if (widget.initialCategory!.contains('Checkup')) index = 5; // Inspection
      if (widget.initialCategory!.contains('Charging'))
        index = 1; // Maintenance (or separate charging tab if needed)
      if (widget.initialCategory!.contains('Repair')) index = 2; // Repairs

      // Safety check
      if (index < _categories.length) {
        // Using a post-frame callback to ensure controller is attached
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _tabController.animateTo(index);
        });
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Our Services',
          style: AppTextStyles.heading3.copyWith(
            fontWeight: FontWeight.w900,
            color: AppColors.textDark,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primaryBlue,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppColors.primaryBlue,
          indicatorWeight: 3,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
          tabs: _categories.map((c) => Tab(text: c)).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _categories
            .map((category) => _buildServiceList(category))
            .toList(),
      ),
    );
  }

  Widget _buildServiceList(String category) {
    List<Map<String, dynamic>> filteredList;
    if (category == 'All') {
      filteredList = _allServices;
    } else {
      filteredList = _allServices
          .where((s) => s['category'] == category)
          .toList();
    }

    if (filteredList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No services found in $category',
              style: TextStyle(color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: filteredList.length,
      itemBuilder: (context, index) {
        return _buildServiceCard(filteredList[index]);
      },
    );
  }

  Widget _buildServiceCard(Map<String, dynamic> service) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[100]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image / Header
          Container(
            height: 140,
            decoration: BoxDecoration(
              color: (service['color'] as Color).withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Stack(
              children: [
                Center(
                  child: Icon(
                    service['image'] as IconData,
                    size: 64,
                    color: (service['color'] as Color).withOpacity(0.8),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          service['rating'].toString(),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        service['title'],
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      service['price'],
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  service['description'],
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 13,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 16,
                      color: Colors.grey[500],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      service['duration'],
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    OutlinedButton(
                      onPressed: () {
                        // Go to service detail (placeholder) OR Book directly
                        context.go(
                          '/app/bookings',
                        ); // Direct to booking for now
                      },
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        side: const BorderSide(color: AppColors.primaryBlue),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Book Now',
                        style: TextStyle(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
