import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:video_player/video_player.dart';
import 'package:fixxev/core/services/api_service.dart';
import 'package:fixxev/core/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'dart:developer' as developer;
import 'package:intl/intl.dart';

class VehicleScreen extends StatefulWidget {
  const VehicleScreen({super.key});

  @override
  State<VehicleScreen> createState() => _VehicleScreenState();
}

class _VehicleScreenState extends State<VehicleScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _vehicles = [];
  Map<String, dynamic>? _selectedVehicle;
  bool _isLoading = true;
  late VideoPlayerController _videoController;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
    _fetchVehicles();
  }

  void _initializeVideo() {
    _videoController = VideoPlayerController.asset('assets/videos/screen1.mp4')
      ..initialize().then((_) {
        _videoController.setLooping(true);
        _videoController.setVolume(0);
        _videoController.play();
        setState(() {});
      });
  }

  Future<void> _fetchVehicles() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final user = authProvider.user;
      if (user != null) {
        final vehicles = await _apiService.getVehicles(user.uid);
        setState(() {
          _vehicles = vehicles;
          if (_vehicles.isNotEmpty) {
            // Restore last selected vehicle or default
            _selectedVehicle = _vehicles.firstWhere(
              (v) => v['isDefault'] == true,
              orElse: () => _vehicles.first,
            );
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      developer.log('Error fetching vehicles: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _videoController.dispose();
    super.dispose();
  }

  void _navigateToAddVehicle() async {
    final result = await context.push<bool>('/app/add-vehicle');
    if (result == true) {
      _fetchVehicles();
    }
  }

  Future<void> _updateVehicleData(Map<String, dynamic> data) async {
    if (_selectedVehicle == null) return;

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final updated = await _apiService.updateVehicle(
        _selectedVehicle!['_id'],
        data,
      );
      Navigator.pop(context); // hide loading
      setState(() {
        _selectedVehicle = updated;
        // update in list too
        int idx = _vehicles.indexWhere((v) => v['_id'] == updated['_id']);
        if (idx != -1) _vehicles[idx] = updated;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vehicle updated successfully')),
      );
    } catch (e) {
      Navigator.pop(context); // hide loading
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Update failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              if (_vehicles.isEmpty)
                _buildEmptyVehicleState()
              else ...[
                _buildSelectedVehicleCard(),
                const SizedBox(height: 24),
                _buildBatteryStatus(),
                const SizedBox(height: 24),
                _buildTitle('Maintenance'),
                _buildMaintenanceInfo(),
                const SizedBox(height: 24),
                _buildTitle('Warranty & Insurance'),
                _buildWarrantyInsurance(),
                const SizedBox(height: 24),
                _buildTitle('Parts History'),
                _buildPartsHistory(),
                const SizedBox(height: 24),
                _buildTitle('Service Records'),
                _buildServiceRecords(),
                const SizedBox(height: 32),
                _buildAddSwitchVehicle(),
              ],
              const SizedBox(height: 32),
              _buildEVTips(),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'My Vehicle',
          style: AppTextStyles.heading2.copyWith(fontWeight: FontWeight.w900),
        ),
        TextButton.icon(
          onPressed: _navigateToAddVehicle,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add Vehicle'),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primaryBlue,
            textStyle: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyVehicleState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          const Icon(Icons.electric_car_rounded, size: 80, color: Colors.grey),
          const SizedBox(height: 16),
          const Text(
            'No Vehicle Added',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Add your vehicle to track maintenance, battery, and more.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _navigateToAddVehicle,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Add My First Vehicle',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w900,
          color: AppColors.textDark,
        ),
      ),
    );
  }

  Widget _buildSelectedVehicleCard() {
    if (_selectedVehicle == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _selectedVehicle!['plateNumber'] ?? '',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.black87,
                    ),
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 20,
                        color: Colors.grey,
                      ),
                      onPressed: () {},
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 20,
                        color: Colors.redAccent,
                      ),
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Delete Vehicle'),
                            content: const Text(
                              'Are you sure you want to remove this vehicle?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text(
                                  'Delete',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        );

                        if (confirm == true) {
                          try {
                            await _apiService.deleteVehicle(
                              _selectedVehicle!['_id'],
                            );
                            _fetchVehicles();
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: $e')),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedVehicle!['model'] ?? '',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textDark,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_selectedVehicle!['brand']} • ${_selectedVehicle!['year'] ?? ''}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Active',
                          style: TextStyle(
                            color: AppColors.primaryBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Container(
                    height: 100,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          AppColors.primaryBlue.withOpacity(0.1),
                          Colors.white.withOpacity(0),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _selectedVehicle!['photoURL'] != null
                        ? Image.network(
                            _selectedVehicle!['photoURL'],
                            fit: BoxFit.cover,
                          )
                        : (_videoController.value.isInitialized
                              ? FittedBox(
                                  fit: BoxFit.cover,
                                  child: SizedBox(
                                    width: _videoController.value.size.width,
                                    height: _videoController.value.size.height,
                                    child: VideoPlayer(_videoController),
                                  ),
                                )
                              : const Icon(
                                  Icons.directions_car_filled_rounded,
                                  size: 80,
                                  color: AppColors.primaryBlue,
                                )),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey[100]),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                Text(
                  'VIN:',
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
                const SizedBox(width: 8),
                Text(
                  _selectedVehicle!['vin']?.isNotEmpty == true
                      ? _selectedVehicle!['vin']
                      : 'Not Provided',
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBatteryStatus() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Battery Level',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${_selectedVehicle?['batteryLevel'] ?? 100}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Padding(
                        padding: EdgeInsets.only(bottom: 6),
                        child: Icon(Icons.bolt, color: Colors.amber, size: 24),
                      ),
                    ],
                  ),
                ],
              ),
              Container(height: 50, width: 1, color: Colors.white24),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Est. Range',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_selectedVehicle?['range'] ?? 0} km',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMaintenanceInfo() {
    final m = _selectedVehicle?['maintenance'] ?? {};
    final lastService = m['lastServiceDate'] != null
        ? DateFormat('dd MMM yyyy').format(DateTime.parse(m['lastServiceDate']))
        : 'None';
    final nextDue = m['nextServiceDue'] != null
        ? DateFormat('dd MMM yyyy').format(DateTime.parse(m['nextServiceDue']))
        : 'Schedule Now';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildInfoColumn('Last Service', lastService),
              Container(width: 1, height: 40, color: Colors.grey[200]),
              _buildInfoColumn('Next Due', nextDue),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Service Type',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    m['serviceType'] ?? 'Setup Maintenance',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              ElevatedButton(
                onPressed: _showMaintenanceModal,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondaryGreen.withOpacity(0.1),
                  elevation: 0,
                  foregroundColor: AppColors.secondaryGreen,
                ),
                child: const Text('Update'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showMaintenanceModal() {
    final lastController = TextEditingController();
    final nextController = TextEditingController();
    final typeController = TextEditingController();

    if (_selectedVehicle?['maintenance'] != null) {
      final m = _selectedVehicle!['maintenance'];
      if (m['lastServiceDate'] != null)
        lastController.text = m['lastServiceDate'].substring(0, 10);
      if (m['nextServiceDue'] != null)
        nextController.text = m['nextServiceDue'].substring(0, 10);
      typeController.text = m['serviceType'] ?? '';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Maintenance Info',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildTextField(
              lastController,
              'Last Service Date (YYYY-MM-DD)',
              Icons.calendar_today,
            ),
            _buildTextField(
              nextController,
              'Next Due Date (YYYY-MM-DD)',
              Icons.event,
            ),
            _buildTextField(typeController, 'Service Type', Icons.build),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                _updateVehicleData({
                  'maintenance': {
                    'lastServiceDate': lastController.text,
                    'nextServiceDue': nextController.text,
                    'serviceType': typeController.text,
                  },
                });
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildWarrantyInsurance() {
    final w = _selectedVehicle?['warranty'] ?? {};
    final i = _selectedVehicle?['insurance'] ?? {};

    return Row(
      children: [
        Expanded(
          child: _buildCardItem(
            icon: Icons.verified_outlined,
            title: 'Warranty',
            subtitle: w['provider'] ?? 'Not Linked',
            color: AppColors.primaryBlue,
            action: 'Edit',
            onTap: _showWarrantyModal,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildCardItem(
            icon: Icons.security_outlined,
            title: 'Insurance',
            subtitle: i['provider'] ?? 'Not Linked',
            color: AppColors.secondaryGreen,
            action: 'Edit',
            onTap: _showInsuranceModal,
          ),
        ),
      ],
    );
  }

  void _showWarrantyModal() {
    final providerC = TextEditingController();
    final expiryC = TextEditingController();
    final policyC = TextEditingController();

    if (_selectedVehicle?['warranty'] != null) {
      providerC.text = _selectedVehicle!['warranty']['provider'] ?? '';
      expiryC.text =
          _selectedVehicle!['warranty']['expiryDate']?.substring(0, 10) ?? '';
      policyC.text = _selectedVehicle!['warranty']['policyNumber'] ?? '';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Warranty Info',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildTextField(providerC, 'Provider', Icons.business),
            _buildTextField(
              expiryC,
              'Expiry Date (YYYY-MM-DD)',
              Icons.calendar_today,
            ),
            _buildTextField(policyC, 'Policy Number', Icons.numbers),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                _updateVehicleData({
                  'warranty': {
                    'provider': providerC.text,
                    'expiryDate': expiryC.text,
                    'policyNumber': policyC.text,
                  },
                });
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showInsuranceModal() {
    final providerC = TextEditingController();
    final expiryC = TextEditingController();
    final policyC = TextEditingController();

    if (_selectedVehicle?['insurance'] != null) {
      providerC.text = _selectedVehicle!['insurance']['provider'] ?? '';
      expiryC.text =
          _selectedVehicle!['insurance']['expiryDate']?.substring(0, 10) ?? '';
      policyC.text = _selectedVehicle!['insurance']['policyNumber'] ?? '';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Insurance Info',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildTextField(providerC, 'Provider', Icons.business),
            _buildTextField(
              expiryC,
              'Expiry Date (YYYY-MM-DD)',
              Icons.calendar_today,
            ),
            _buildTextField(policyC, 'Policy Number', Icons.numbers),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                _updateVehicleData({
                  'insurance': {
                    'provider': providerC.text,
                    'expiryDate': expiryC.text,
                    'policyNumber': policyC.text,
                  },
                });
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildPartsHistory() {
    final parts = _selectedVehicle?['partsHistory'] as List? ?? [];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          if (parts.isEmpty)
            const Text(
              'No parts history found for this vehicle.',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            )
          else
            Column(
              children: parts
                  .map(
                    (p) => ListTile(
                      title: Text(p['partName'] ?? 'Unknown Part'),
                      subtitle: Text(
                        'Replaced: ${p['replaceDate']?.substring(0, 10) ?? 'N/A'}',
                      ),
                      trailing: Text('₹${p['cost'] ?? 0}'),
                    ),
                  )
                  .toList(),
            ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _showAddPartModal,
            icon: const Icon(Icons.add),
            label: const Text('Add Part'),
          ),
        ],
      ),
    );
  }

  void _showAddPartModal() {
    final nameC = TextEditingController();
    final dateC = TextEditingController();
    final costC = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Add Part History',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildTextField(nameC, 'Part Name', Icons.settings),
            _buildTextField(
              dateC,
              'Replace Date (YYYY-MM-DD)',
              Icons.calendar_today,
            ),
            _buildTextField(
              costC,
              'Cost',
              Icons.currency_rupee,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                final parts = List.from(
                  _selectedVehicle?['partsHistory'] ?? [],
                );
                parts.add({
                  'partName': nameC.text,
                  'replaceDate': dateC.text,
                  'cost': double.tryParse(costC.text) ?? 0,
                });
                _updateVehicleData({'partsHistory': parts});
                Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceRecords() {
    final records = _selectedVehicle?['serviceRecords'] as List? ?? [];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          if (records.isEmpty)
            const Text(
              'No service records found.',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            )
          else
            Column(
              children: records
                  .map(
                    (r) => ListTile(
                      title: Text(r['type'] ?? 'General Service'),
                      subtitle: Text(
                        '${r['date']?.substring(0, 10) ?? 'N/A'} • ${r['odometer'] ?? 0} km',
                      ),
                      trailing: Text('₹${r['cost'] ?? 0}'),
                    ),
                  )
                  .toList(),
            ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _showAddServiceRecordModal,
            icon: const Icon(Icons.add),
            label: const Text('Add Record'),
          ),
        ],
      ),
    );
  }

  void _showAddServiceRecordModal() {
    final dateC = TextEditingController();
    final typeC = TextEditingController();
    final costC = TextEditingController();
    final odoC = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Add Service Record',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildTextField(
              dateC,
              'Service Date (YYYY-MM-DD)',
              Icons.calendar_today,
            ),
            _buildTextField(typeC, 'Service Type', Icons.build),
            _buildTextField(
              costC,
              'Cost',
              Icons.currency_rupee,
              keyboardType: TextInputType.number,
            ),
            _buildTextField(
              odoC,
              'Odometer (km)',
              Icons.speed,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                final records = List.from(
                  _selectedVehicle?['serviceRecords'] ?? [],
                );
                records.add({
                  'date': dateC.text,
                  'type': typeC.text,
                  'cost': double.tryParse(costC.text) ?? 0,
                  'odometer': double.tryParse(odoC.text) ?? 0,
                });
                _updateVehicleData({'serviceRecords': records});
                Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoColumn(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildCardItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required String action,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Text(
              action.toUpperCase(),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocuments() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 2.5,
      children: [
        _buildDocItem('RC Card', false),
        _buildDocItem('Insurance', false),
        _buildDocItem('PUC Cert', false),
        _buildDocItem('Invoices', false),
      ],
    );
  }

  Widget _buildDocItem(String title, bool isUploaded) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isUploaded
              ? AppColors.primaryBlue.withOpacity(0.3)
              : Colors.grey[200]!,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isUploaded ? Icons.description : Icons.upload_file,
            color: isUploaded ? AppColors.primaryBlue : Colors.grey,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isUploaded ? AppColors.primaryBlue : Colors.grey[600],
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddSwitchVehicle() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              _showSwitchVehicleModal();
            },
            icon: const Icon(Icons.swap_horiz),
            label: const Text('Switch Vehicle'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _navigateToAddVehicle,
            icon: const Icon(Icons.add),
            label: const Text('Add Another'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showSwitchVehicleModal() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Switch Vehicle',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 16),
            if (_vehicles.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No vehicles found'),
                ),
              ),
            Expanded(
              child: ListView.builder(
                itemCount: _vehicles.length,
                itemBuilder: (context, index) {
                  final v = _vehicles[index];
                  return ListTile(
                    leading: const Icon(
                      Icons.electric_car,
                      color: AppColors.primaryBlue,
                    ),
                    title: Text(v['model']),
                    subtitle: Text(v['plateNumber']),
                    trailing: _selectedVehicle?['_id'] == v['_id']
                        ? const Icon(
                            Icons.check_circle,
                            color: AppColors.secondaryGreen,
                          )
                        : null,
                    onTap: () {
                      setState(() => _selectedVehicle = v);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEVTips() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.secondaryGreen.withOpacity(0.1), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.secondaryGreen.withOpacity(0.2)),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.lightbulb_outline,
            color: AppColors.secondaryGreen,
            size: 32,
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'EV Care Tip',
                  style: TextStyle(
                    color: AppColors.secondaryGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Keep battery between 20-80% for longevity.',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint,
    IconData icon, {
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: AppColors.primaryBlue, size: 20),
          hintText: hint,
          filled: true,
          fillColor: Colors.grey[50],
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[200]!),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[100]!),
          ),
        ),
      ),
    );
  }
}
