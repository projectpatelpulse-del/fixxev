import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';
import 'franchise_map_screen.dart';
import '../booking/booking_checkout_screen.dart';
import 'package:fixxev/core/utils/url_fixer.dart';

class FranchiseDetailScreen extends StatefulWidget {
  final Map<String, dynamic> franchise;

  const FranchiseDetailScreen({super.key, required this.franchise});

  @override
  State<FranchiseDetailScreen> createState() => _FranchiseDetailScreenState();
}

class _FranchiseDetailScreenState extends State<FranchiseDetailScreen> {
  int _currentImageIndex = 0;

  @override
  Widget build(BuildContext context) {
    final franchise = widget.franchise;
    final workshop = franchise['workshopDetails'] ?? {};
    final facilities = workshop['facilities'] ?? {};
    final galleryRaw = List<String>.from(franchise['galleryImages'] ?? []);
    final profileImage = franchise['profileImage'] ?? '';
    if (profileImage.isNotEmpty && !galleryRaw.contains(profileImage)) {
      galleryRaw.insert(0, profileImage);
    }
    final gallery = galleryRaw.map((url) => UrlFixer.getImageUrl(url)).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(gallery),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(franchise),
                  const SizedBox(height: 24),
                  _buildQuickStats(franchise),
                  const SizedBox(height: 32),
                  if (franchise['yearsInBusiness'] != null ||
                      workshop['maxVehiclesPerDay'] != null) ...[
                    _buildSectionTitle('Experience & Capacity'),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        if (franchise['yearsInBusiness'] != null)
                          Expanded(
                            child: _buildInfoCard(
                              Icons.history_edu_rounded,
                              '${franchise['yearsInBusiness']}',
                              'In Business',
                            ),
                          ),
                        if (franchise['yearsInBusiness'] != null &&
                            workshop['maxVehiclesPerDay'] != null)
                          const SizedBox(width: 12),
                        if (workshop['maxVehiclesPerDay'] != null)
                          Expanded(
                            child: _buildInfoCard(
                              Icons.car_repair_rounded,
                              '${workshop['maxVehiclesPerDay']}',
                              'Daily Capacity',
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 32),
                  ],
                  _buildSectionTitle('About this Center'),
                  const SizedBox(height: 12),
                  _buildDescriptionBox(franchise),
                  const SizedBox(height: 32),
                  _buildSectionTitle('Services Available'),
                  const SizedBox(height: 16),
                  _buildServicesList(franchise['services']),
                  const SizedBox(height: 32),
                  _buildSectionTitle('Expert Technicians'),
                  const SizedBox(height: 8),
                  if (franchise['technicians'] != null &&
                      franchise['technicians'] is List &&
                      (franchise['technicians'] as List).isNotEmpty) ...[
                    _buildTechnicianCarousel(franchise['technicians'] as List),
                  ] else
                    Text(
                      'Team details not shared yet.',
                      style: TextStyle(color: Colors.grey[500], fontSize: 13),
                    ),
                  const SizedBox(height: 32),
                  _buildSectionTitle('Workshop Location'),
                  const SizedBox(height: 12),
                  _buildAddressSection(franchise),
                  const SizedBox(height: 32),
                  if (franchise['additionalFeatures'] != null &&
                      franchise['additionalFeatures'] is List &&
                      (franchise['additionalFeatures'] as List).isNotEmpty) ...[
                    _buildSectionTitle('Facilities & Amenities'),
                    const SizedBox(height: 16),
                    _buildAmenities(franchise['additionalFeatures'] as List),
                    const SizedBox(height: 32),
                  ],
                  _buildSectionTitle('Service Capabilities'),
                  const SizedBox(height: 16),
                  _buildFacilities(facilities),
                  const SizedBox(height: 32),
                  _buildOpeningHours(franchise['businessHours']),
                  const SizedBox(height: 120),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomSheet: _buildBottomAction(context, franchise),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.5,
      ),
    );
  }

  Widget _buildServicesList(dynamic services) {
    if (services == null || (services as List).isEmpty) {
      return Text(
        'No specific services listed yet.',
        style: TextStyle(color: Colors.grey[500], fontSize: 13),
      );
    }

    final servicesList = List<dynamic>.from(services);
    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 60,
      ),
      itemCount: servicesList.length,
      itemBuilder: (context, index) {
        final s = servicesList[index];
        if (s is! Map) return const SizedBox.shrink();

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Row(
            children: [
              const SizedBox(width: 8),
              _buildServiceImage(s['image']),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      s['title'] ?? 'Service',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '₹${s['price'] ?? '0'}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDescriptionBox(Map<String, dynamic> franchise) {
    final desc = franchise['description'] ?? '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryBlue.withOpacity(0.1)),
      ),
      child: Text(
        desc.isNotEmpty
            ? desc
            : 'No detailed description provided by the workshop owner yet.',
        style: TextStyle(
          color: desc.isNotEmpty ? Colors.black87 : Colors.grey[500],
          height: 1.6,
          fontSize: 14,
          fontStyle: desc.isNotEmpty ? FontStyle.normal : FontStyle.italic,
        ),
      ),
    );
  }

  Widget _buildAddressSection(Map<String, dynamic> franchise) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_on,
                color: AppColors.primaryBlue,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${franchise['address'] ?? franchise['location'] ?? 'Address not available'}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${franchise['city'] ?? ''}, ${franchise['state'] ?? ''} - ${franchise['pincode'] ?? ''}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (franchise['email'] != null ||
              franchise['mobileNumber'] != null) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12.0),
              child: Divider(),
            ),
            Row(
              children: [
                const Icon(Icons.email_outlined, color: Colors.grey, size: 18),
                const SizedBox(width: 12),
                Text(
                  franchise['email'] ?? 'Not specified',
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
            Row(
              children: [
                const Icon(Icons.phone_outlined, color: Colors.grey, size: 18),
                const SizedBox(width: 12),
                Text(
                  franchise['mobileNumber'] ??
                      franchise['mobile'] ??
                      'Not specified',
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ],
          if (franchise['gstNumber'] != null &&
              franchise['gstNumber'].toString().isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12.0),
              child: Divider(),
            ),
            Row(
              children: [
                const Icon(
                  Icons.assignment_outlined,
                  color: Colors.grey,
                  size: 18,
                ),
                const SizedBox(width: 12),
                Text(
                  'GST: ${franchise['gstNumber']}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(List<String> gallery) {
    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      backgroundColor: AppColors.primaryBlue,
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: CircleAvatar(
          backgroundColor: Colors.white.withOpacity(0.9),
          child: const BackButton(color: Colors.black),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: gallery.isEmpty
            ? Container(
                decoration: const BoxDecoration(
                  gradient: AppColors.blueGradient,
                ),
                child: const Icon(
                  Icons.ev_station_rounded,
                  size: 80,
                  color: Colors.white,
                ),
              )
            : Stack(
                children: [
                  PageView.builder(
                    onPageChanged: (index) =>
                        setState(() => _currentImageIndex = index),
                    itemCount: gallery.length,
                    itemBuilder: (context, index) {
                      return Image.network(
                        UrlFixer.getImageUrl(gallery[index]),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.grey[200],
                          child: const Icon(
                            Icons.broken_image,
                            color: Colors.grey,
                          ),
                        ),
                      );
                    },
                  ),
                  if (gallery.length > 1)
                    Positioned(
                      bottom: 20,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: gallery.asMap().entries.map((entry) {
                          return Container(
                            width: 8.0,
                            height: 8.0,
                            margin: const EdgeInsets.symmetric(horizontal: 4.0),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(
                                _currentImageIndex == entry.key ? 0.9 : 0.4,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _buildHeader(Map<String, dynamic> franchise) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                franchise['name'] ?? 'Service Center',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  (franchise['category'] ?? 'EV Expert').toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primaryBlue,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    size: 18,
                    color: AppColors.primaryBlue,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${franchise['location'] ?? ''}, ${franchise['city'] ?? ''}, ${franchise['state'] ?? ''} - ${franchise['pincode'] ?? ''}',
                      style: TextStyle(
                        color: Colors.grey[700],
                        height: 1.4,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.amber[50],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
              const SizedBox(width: 4),
              Text(
                (franchise['rating'] ?? 5.0).toString(),
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickStats(Map<String, dynamic> franchise) {
    bool isApproved =
        franchise['status'] == 'Approved' || franchise['status'] == 'Active';

    // Priority to actual technician array count
    final technicians = franchise['technicians'] as List?;
    final int techCount = technicians != null && technicians.isNotEmpty
        ? technicians.length
        : (franchise['technicianCount'] ?? 0);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildStatItem(Icons.groups_rounded, '$techCount', 'Technicians'),
        _buildStatItem(
          Icons.timer_rounded,
          franchise['serviceWaitTime'] ?? '1-2 Days',
          'Wait Time',
        ),
        _buildStatItem(
          isApproved ? Icons.verified_rounded : Icons.pending_actions_rounded,
          isApproved ? 'Certified' : 'Pending',
          'Status',
          color: isApproved ? Colors.green : Colors.orange,
        ),
      ],
    );
  }

  Widget _buildStatItem(
    IconData icon,
    String value,
    String label, {
    Color? color,
  }) {
    return Container(
      width: 100,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Column(
        children: [
          Icon(icon, color: color ?? AppColors.primaryBlue, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            textAlign: TextAlign.center,
          ),
          Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildAmenities(List<dynamic> features) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: features.where((f) => f is Map && f['value'] == true).map((f) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            (f as Map)['name'] ?? '',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTechnicianCarousel(List<dynamic> technicians) {
    return SizedBox(
      height: 180,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: technicians.length,
        itemBuilder: (context, index) {
          final t = technicians[index];
          if (t is! Map) return const SizedBox.shrink();

          return Container(
            width: 140,
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey[100]!),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 35,
                  backgroundColor: AppColors.primaryBlue.withOpacity(0.1),
                  backgroundImage:
                      t['image'] != null && t['image'].toString().isNotEmpty
                      ? NetworkImage(UrlFixer.getImageUrl(t['image']))
                      : null,
                  child: t['image'] == null || t['image'].toString().isEmpty
                      ? const Icon(Icons.person, color: AppColors.primaryBlue)
                      : null,
                  onBackgroundImageError: (exception, stackTrace) {
                    print('Image error: $exception');
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  t['name'] ?? 'Expert',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${t['specialization'] ?? 'Technician'}${t['experience'] != null ? " • ${t['experience']}" : ""}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 10),
                      Text(
                        ' ${(t['rating'] ?? 4.5)}',
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFacilities(dynamic facilities) {
    final facilityMap = {
      'pickupDrop': {'icon': Icons.local_shipping, 'label': 'Pickup & Drop'},
      'evCharging': {'icon': Icons.bolt, 'label': 'EV Charging'},
      'spareParts': {'icon': Icons.settings, 'label': 'Genuine Spares'},
      'softwareDiagnostics': {'icon': Icons.computer, 'label': 'Diagnostics'},
    };

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: facilityMap.entries.map((entry) {
        final hasFacility = (facilities is Map)
            ? facilities[entry.key] == true
            : false;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: hasFacility
                ? AppColors.primaryBlue.withOpacity(0.05)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasFacility
                  ? AppColors.primaryBlue.withOpacity(0.2)
                  : Colors.grey[200]!,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                entry.value['icon'] as IconData,
                size: 18,
                color: hasFacility ? AppColors.primaryBlue : Colors.grey[400],
              ),
              const SizedBox(width: 8),
              Text(
                entry.value['label'] as String,
                style: TextStyle(
                  fontSize: 12,
                  color: hasFacility ? AppColors.primaryBlue : Colors.grey[500],
                  fontWeight: hasFacility ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildOpeningHours(dynamic businessHours) {
    if (businessHours == null ||
        businessHours is! List ||
        businessHours.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(16),
        ),
        child: _buildHourRow('Mon - Sat', '09:00 AM - 07:00 PM', true),
      );
    }

    final hoursList = List<dynamic>.from(businessHours);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Business Hours',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: hoursList.map((h) {
              if (h is! Map) return const SizedBox.shrink();
              final isLast = hoursList.indexOf(h) == hoursList.length - 1;
              return Column(
                children: [
                  _buildHourRow(
                    h['day'],
                    h['isClosed'] ? 'Closed' : '${h['open']} - ${h['close']}',
                    !h['isClosed'],
                  ),
                  if (!isLast) const Divider(height: 24),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildHourRow(String day, String time, bool isAvailable) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(day, style: const TextStyle(fontWeight: FontWeight.w500)),
        Text(
          time,
          style: TextStyle(
            color: isAvailable ? Colors.black87 : Colors.red,
            fontWeight: isAvailable ? FontWeight.normal : FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomAction(
    BuildContext context,
    Map<String, dynamic> franchise,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            _buildQuickActionButton(Icons.phone, () async {
              final phone =
                  franchise['mobileNumber'] ?? franchise['mobile'] ?? '';
              if (phone.isNotEmpty) {
                final Uri launchUri = Uri(scheme: 'tel', path: phone);
                await launchUrl(launchUri);
              }
            }),
            const SizedBox(width: 12),
            _buildQuickActionButton(Icons.map, () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      FranchiseMapScreen(franchise: franchise),
                ),
              );
            }),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          BookingCheckoutScreen(franchise: franchise),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Book Appointment',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 56,
        width: 56,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(icon, color: AppColors.primaryBlue),
      ),
    );
  }

  Widget _buildInfoCard(IconData icon, String value, String label) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[100]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryBlue, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(color: Colors.grey[500], fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceImage(String? url) {
    final fixedUrl = UrlFixer.getImageUrl(url);
    if (fixedUrl.isEmpty) {
      return const Icon(
        Icons.settings_suggest_rounded,
        size: 20,
        color: AppColors.primaryBlue,
      );
    }
    return Image.network(
      fixedUrl,
      width: 30,
      height: 30,
      errorBuilder: (context, error, stackTrace) => const Icon(
        Icons.settings_suggest_rounded,
        size: 20,
        color: AppColors.primaryBlue,
      ),
    );
  }
}
