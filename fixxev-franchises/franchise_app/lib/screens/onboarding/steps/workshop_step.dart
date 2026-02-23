part of '../onboarding_screen.dart';

class WorkshopStep extends StatefulWidget {
  final VoidCallback onNext;

  const WorkshopStep({super.key, required this.onNext});

  @override
  State<WorkshopStep> createState() => _WorkshopStepState();
}

class _WorkshopStepState extends State<WorkshopStep> {
  final ApiService _apiService = ApiService();
  bool _isLoading = false;

  // Dropdown States
  String? _workshopType;
  String? _maxVehicles;
  String? _technicianCount;

  // Toggles
  bool pickupDrop = false;
  bool chargingFacility = false;
  bool spareParts = false;
  bool diagnostics = false;

  Future<void> _handleSubmit() async {
    if (_workshopType == null || _maxVehicles == null || _technicianCount == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select all options")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('franchise_id');
      if (id == null) throw Exception("Session expired. Please restart.");

      await _apiService.updateFranchise(id, {
        'workshopDetails': {
          'workshopType': _workshopType,
          'maxVehiclesPerDay': _maxVehicles,
          'technicianCount': _technicianCount,
          'facilities': {
             'pickupDrop': pickupDrop,
             'evCharging': chargingFacility,
             'spareParts': spareParts,
             'softwareDiagnostics': diagnostics
          }
        },
        // Update tech count at root level too if needed for sorting/display
        'techCount': int.tryParse(_technicianCount!.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0
      });

      widget.onNext();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Workshop Capability', style: AppTextStyles.heading1),
          const SizedBox(height: 24),

          _buildDropdown(
            'Workshop Type', 
            ['General Service', 'Battery Specialist', 'Denting/Painting'],
            _workshopType,
            (v) => setState(() => _workshopType = v)
          ),
          const SizedBox(height: 16),
          _buildDropdown(
            'Max Vehicles / Day', 
            ['1-5', '5-10', '10+'],
            _maxVehicles,
             (v) => setState(() => _maxVehicles = v)
          ),
          const SizedBox(height: 16),
          _buildDropdown(
            'Technician Count', 
            ['1', '2-5', '5+'],
            _technicianCount,
             (v) => setState(() => _technicianCount = v)
          ),

          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 24),
          Text(
            'Facilities Available',
            style: AppTextStyles.heading2.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 16),

          _buildSwitch(
            'Pickup/Drop Availability',
            pickupDrop,
            (v) => setState(() => pickupDrop = v),
          ),
          _buildSwitch(
            'EV Charging Facility',
            chargingFacility,
            (v) => setState(() => chargingFacility = v),
          ),
          _buildSwitch(
            'Spare Parts Stock',
            spareParts,
            (v) => setState(() => spareParts = v),
          ),
          _buildSwitch(
            'Software Diagnostic Tools',
            diagnostics,
            (v) => setState(() => diagnostics = v),
          ),

          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleSubmit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlack,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _isLoading 
                ? const SizedBox(width:20, height:20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text('Next Step', style: AppTextStyles.buttonLarge),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown(String label, List<String> items, String? value, ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.secondaryGrey,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.inputFill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.inputBorder),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              hint: const Text('Select Option'),
              value: value,
              items: items
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSwitch(String title, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          title,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.primaryBlack,
            fontWeight: FontWeight.w500,
          ),
        ),
        value: value,
        onChanged: onChanged,
        activeColor: AppColors.primaryGreen,
      ),
    );
  }
}
