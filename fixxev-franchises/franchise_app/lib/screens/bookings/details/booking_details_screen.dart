import 'package:franchise_app/core/api_service.dart';
import 'package:franchise_app/core/url_fixer.dart';
import 'package:flutter/material.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

class BookingDetailsScreen extends StatefulWidget {
  final String bookingId;

  const BookingDetailsScreen({super.key, required this.bookingId});

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  final Dio _dio = Dio(BaseOptions(baseUrl: ApiService().baseUrl));
  Map<String, dynamic>? _booking;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBooking();
  }

  Future<void> _loadBooking() async {
    setState(() => _isLoading = true);
    try {
      final response = await _dio.get('bookings/${widget.bookingId}');
      setState(() {
        _booking = response.data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStatus(String status) async {
    try {
      await _dio.put(
        'bookings/${widget.bookingId}/status',
        data: {'status': status},
      );
      _loadBooking();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Status updated to $status')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update status')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_booking == null)
      return const Scaffold(body: Center(child: Text('Booking not found')));

    final status = _booking!['status'] ?? 'pending';
    final user = _booking!['userDetails'] ?? {};
    final date = DateTime.parse(_booking!['appointmentDate']);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text('Booking #${_booking!['bookingId']}'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusHeader(status),
            const SizedBox(height: 24),
            _buildSectionTitle('Customer Details'),
            _buildInfoCard([
              _buildDetailRow(Icons.person, 'Name', user['name'] ?? 'N/A'),
              _buildDetailRow(Icons.phone, 'Mobile', user['phone'] ?? 'N/A'),
              _buildDetailRow(Icons.email, 'Email', user['email'] ?? 'N/A'),
            ]),
            const SizedBox(height: 24),
            _buildSectionTitle('Appointment Details'),
            _buildInfoCard([
              _buildDetailRow(
                Icons.event,
                'Date',
                DateFormat('EEEE, MMM dd').format(date),
              ),
              _buildDetailRow(
                Icons.access_time,
                'Time',
                _booking!['timeSlot'] ?? 'N/A',
              ),
            ]),
            const SizedBox(height: 24),
            _buildSectionTitle('Services'),
            Column(
              children: (_booking!['services'] as List)
                  .map((s) => _buildServiceCard(s))
                  .toList(),
            ),
            const SizedBox(height: 32),
            _buildActionButtons(status),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusHeader(String status) {
    Color color = Colors.amber;
    if (status == 'confirmed') color = Colors.green;
    if (status == 'in-progress') color = Colors.blue;
    if (status == 'completed') color = Colors.grey;
    if (status == 'cancelled') color = Colors.red;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text(
            status.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Current Status',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(String currentStatus) {
    return Column(
      children: [
        if (currentStatus == 'pending') ...[
          _actionButton(
            'Confirm Booking',
            Colors.green,
            () => _updateStatus('confirmed'),
          ),
          const SizedBox(height: 12),
          _actionButton(
            'Cancel Booking',
            Colors.red,
            () => _updateStatus('cancelled'),
            isOutline: true,
          ),
        ],
        if (currentStatus == 'confirmed') ...[
          _actionButton(
            'Start Service',
            AppColors.primaryGreen,
            () => _updateStatus('in-progress'),
          ),
        ],
        if (currentStatus == 'in-progress') ...[
          _actionButton(
            'Mark as Completed',
            Colors.blue,
            () => _updateStatus('completed'),
          ),
        ],
      ],
    );
  }

  Widget _actionButton(
    String label,
    Color color,
    VoidCallback onPressed, {
    bool isOutline = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: isOutline
          ? OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: color),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                label,
                style: TextStyle(color: color, fontWeight: FontWeight.bold),
              ),
            )
          : ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildInfoCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey[400]),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: Colors.black54)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold),
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard(Map<String, dynamic> service) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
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
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: service['serviceImage'] != null
                ? Image.network(
                    UrlFixer.getImageUrl(service['serviceImage']),
                    width: 70,
                    height: 70,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 70,
                        height: 70,
                        color: Colors.grey[100],
                        child: Icon(
                          Icons.broken_image,
                          color: Colors.grey[400],
                        ),
                      );
                    },
                  )
                : Container(
                    width: 70,
                    height: 70,
                    color: Colors.grey[100],
                    child: Icon(
                      Icons.build_circle_outlined,
                      color: Colors.grey[400],
                    ),
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service['serviceName'] ?? 'Unknown Service',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '₹${service['price'] ?? 0}',
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
