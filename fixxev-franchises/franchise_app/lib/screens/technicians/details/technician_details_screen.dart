import 'package:flutter/material.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:franchise_app/models/technician_model.dart';
import 'package:franchise_app/core/api_service.dart';
import 'package:google_fonts/google_fonts.dart';

class TechnicianDetailsScreen extends StatefulWidget {
  final String id;

  const TechnicianDetailsScreen({super.key, required this.id});

  @override
  State<TechnicianDetailsScreen> createState() =>
      _TechnicianDetailsScreenState();
}

class _TechnicianDetailsScreenState extends State<TechnicianDetailsScreen> {
  final ApiService _apiService = ApiService();
  Technician? _technician;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTechnician();
  }

  Future<void> _loadTechnician() async {
    try {
      final profile = await _apiService.getProfile();
      if (profile['technicians'] != null) {
        final List techsJson = profile['technicians'];

        // Try to find technician by checking both 'id' and '_id' fields
        final techData = techsJson.firstWhere(
          (t) => (t['id'] == widget.id || t['_id'] == widget.id),
          orElse: () => null,
        );

        if (techData != null) {
          setState(() {
            _technician = Technician.fromJson(techData);
            _isLoading = false;
          });
        } else {
          debugPrint('Technician not found. Looking for ID: ${widget.id}');
          debugPrint(
            'Available IDs: ${techsJson.map((t) => t['id'] ?? t['_id']).toList()}',
          );
          setState(() => _isLoading = false);
        }
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint('Error loading technician: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_technician == null)
      return const Scaffold(body: Center(child: Text('Technician not found')));

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text(
          'Technician Detail',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
            color: Colors.black,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
              color: Colors.white,
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: const Color(0xFFF1F5F9),
                    backgroundImage: _technician!.imageUrl.isNotEmpty
                        ? NetworkImage(_technician!.imageUrl)
                        : null,
                    child: _technician!.imageUrl.isEmpty
                        ? Icon(Icons.person, color: Colors.grey[400], size: 50)
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _technician!.name,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _technician!.specialization,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF4F46E5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Info Sections
            _buildInfoCard('Professional Information', [
              _buildInfoRow(
                Icons.history_edu_rounded,
                'Experience',
                _technician!.experience,
              ),
              _buildInfoRow(
                Icons.star_rounded,
                'Rating',
                '${_technician!.rating} / 5.0',
              ),
            ]),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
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
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF64748B),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: const Color(0xFF475569)),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: const Color(0xFF94A3B8),
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  color: const Color(0xFF1E293B),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
