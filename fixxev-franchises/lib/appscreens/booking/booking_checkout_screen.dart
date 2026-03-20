import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/services/api_service.dart';
import 'package:fixxev/core/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:go_router/go_router.dart';

class BookingCheckoutScreen extends StatefulWidget {
  final Map<String, dynamic> franchise;

  const BookingCheckoutScreen({super.key, required this.franchise});

  @override
  State<BookingCheckoutScreen> createState() => _BookingCheckoutScreenState();
}

class _BookingCheckoutScreenState extends State<BookingCheckoutScreen> {
  final ApiService _apiService = ApiService();
  int _currentStep = 0;

  // Step 1: Services
  List<Map<String, dynamic>> _availableServices = [];
  final List<Map<String, dynamic>> _selectedServices = [];
  bool _isLoadingServices = true;

  // Step 2: Date & Time
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  List<String> _availableSlots = [];
  String? _selectedSlot;
  bool _isLoadingSlots = false;

  // Step 3: Address & Summary
  List<Map<String, dynamic>> _userAddresses = [];
  Map<String, dynamic>? _selectedAddress;
  bool _isLoadingAddresses = true;
  bool _isBooking = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await _loadServices();
    await _loadAddresses();
  }

  Future<void> _loadServices() async {
    try {
      final services = await _apiService.getServices();
      setState(() {
        _availableServices = List<Map<String, dynamic>>.from(services);
        _isLoadingServices = false;
      });
    } catch (e) {
      setState(() => _isLoadingServices = false);
    }
  }

  Future<void> _loadAddresses() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null) return;

    try {
      final addresses = await _apiService.getAddresses(authProvider.user!.uid);
      setState(() {
        _userAddresses = List<Map<String, dynamic>>.from(addresses);
        if (_userAddresses.isNotEmpty) {
          _selectedAddress = _userAddresses.firstWhere(
            (a) => a['isDefault'] == true,
            orElse: () => _userAddresses.first,
          );
        }
        _isLoadingAddresses = false;
      });
    } catch (e) {
      setState(() => _isLoadingAddresses = false);
    }
  }

  Future<void> _loadSlots(DateTime date) async {
    setState(() => _isLoadingSlots = true);
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(date);
      final data = await _apiService.getAvailableSlots(
        widget.franchise['_id'],
        dateStr,
      );
      setState(() {
        _availableSlots = List<String>.from(data['availableSlots']);
        _isLoadingSlots = false;
      });
    } catch (e) {
      setState(() => _isLoadingSlots = false);
    }
  }

  double get _totalAmount {
    return _selectedServices.fold(
      0.0,
      (sum, item) =>
          sum + (double.tryParse(item['price']?.toString() ?? '0') ?? 0.0),
    );
  }

  Future<void> _placeBooking() async {
    if (_selectedAddress == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a service address')),
      );
      return;
    }

    setState(() => _isBooking = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    try {
      final bookingData = {
        'userId': authProvider.user!.uid,
        'franchiseId': widget.franchise['_id'],
        'services': _selectedServices
            .map(
              (s) => {
                'serviceId': s['_id'],
                'serviceName': s['title'],
                'price': double.tryParse(s['price']?.toString() ?? '0') ?? 0,
                'serviceImage': s['image'],
              },
            )
            .toList(),
        'appointmentDate': _selectedDay!.toIso8601String(),
        'timeSlot': _selectedSlot,
        'totalAmount': _totalAmount,
        'userDetails': {
          'name': authProvider.user!.displayName,
          'email': authProvider.user!.email,
          'phone': authProvider.user?.phoneNumber,
          'image': authProvider.user?.photoURL,
        },
        'franchiseDetails': {
          'name': widget.franchise['name'],
          'address': widget.franchise['address'],
          'phone':
              widget.franchise['mobileNumber'] ?? widget.franchise['mobile'],
        },
        'address': _selectedAddress,
      };

      await _apiService.createBooking(bookingData);

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('Booking Successful!'),
            content: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle, color: Colors.green, size: 64),
                SizedBox(height: 16),
                Text(
                  'Your appointment has been scheduled successfully. You will receive real-time updates.',
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop(); // Close dialog
                  context.go('/app/home'); // Go to home
                },
                child: const Text('Go to Home'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      setState(() => _isBooking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Book Appointment',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildStepper(),
          Expanded(child: _buildStepContent()),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildStepper() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      child: Row(
        children: [
          _stepIndicator(0, 'Services'),
          _stepDivider(0),
          _stepIndicator(1, 'Schedule'),
          _stepDivider(1),
          _stepIndicator(2, 'Checkout'),
        ],
      ),
    );
  }

  Widget _stepIndicator(int step, String label) {
    bool isActive = _currentStep >= step;
    return Expanded(
      child: Column(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: isActive
                ? AppColors.primaryBlue
                : Colors.grey[300],
            child: Text(
              '${step + 1}',
              style: TextStyle(
                color: isActive ? Colors.white : Colors.grey[600],
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isActive ? Colors.black87 : Colors.grey[500],
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepDivider(int afterStep) {
    bool isActive = _currentStep > afterStep;
    return Container(
      width: 40,
      height: 2,
      margin: const EdgeInsets.only(bottom: 14),
      color: isActive ? AppColors.primaryBlue : Colors.grey[300],
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildServiceSelection();
      case 1:
        return _buildDateSelection();
      case 2:
        return _buildSummary();
      default:
        return Container();
    }
  }

  Widget _buildServiceSelection() {
    if (_isLoadingServices) {
      return const Center(child: CircularProgressIndicator());
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWide = constraints.maxWidth > 500;
        final double hPadding = constraints.maxWidth * 0.05;

        return GridView.builder(
          padding: EdgeInsets.symmetric(
            horizontal: hPadding > 20 ? hPadding : 20,
            vertical: 24,
          ),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isWide ? 2 : 1,
            mainAxisExtent: 110,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: _availableServices.length,
          itemBuilder: (context, index) {
            final service = _availableServices[index];
            final isSelected = _selectedServices.any(
              (s) => s['_id'] == service['_id'],
            );

            return InkWell(
              onTap: () {
                setState(() {
                  if (!isSelected) {
                    _selectedServices.add(service);
                  } else {
                    _selectedServices.removeWhere(
                      (s) => s['_id'] == service['_id'],
                    );
                  }
                });
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryBlue
                        : Colors.grey[200]!,
                    width: 2,
                  ),
                  color: isSelected
                      ? AppColors.primaryBlue.withOpacity(0.04)
                      : Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    // Service Image
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: service['image'] != null
                          ? Image.network(
                              service['image'],
                              width: 65,
                              height: 65,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                    width: 65,
                                    height: 65,
                                    color: Colors.grey[100],
                                    child: const Icon(
                                      Icons.build_outlined,
                                      color: Colors.grey,
                                    ),
                                  ),
                            )
                          : Container(
                              width: 65,
                              height: 65,
                              color: Colors.grey[100],
                              child: const Icon(
                                Icons.build_outlined,
                                color: Colors.grey,
                              ),
                            ),
                    ),
                    const SizedBox(width: 14),
                    // Service Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            service['title'] ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            service['description'] ?? '',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                              height: 1.3,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Price and Selection
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '₹${service['price'] ?? '0'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryBlue,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Icon(
                          isSelected
                              ? Icons.check_circle_rounded
                              : Icons.add_circle_outline_rounded,
                          color: isSelected
                              ? AppColors.primaryBlue
                              : Colors.grey[300],
                          size: 24,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDateSelection() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Appointment Date',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TableCalendar(
            firstDay: DateTime.now(),
            lastDay: DateTime.now().add(const Duration(days: 30)),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
                _selectedSlot = null;
              });
              _loadSlots(selectedDay);
            },
            calendarStyle: CalendarStyle(
              selectedDecoration: const BoxDecoration(
                color: AppColors.primaryBlue,
                shape: BoxShape.circle,
              ),
              todayDecoration: BoxDecoration(
                color: AppColors.primaryBlue.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              todayTextStyle: const TextStyle(color: AppColors.primaryBlue),
            ),
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'Select Available Slot',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          if (_selectedDay == null)
            const Center(child: Text('Please select a date first'))
          else if (_isLoadingSlots)
            const Center(child: CircularProgressIndicator())
          else if (_availableSlots.isEmpty)
            const Center(child: Text('No slots available for this date'))
          else
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _availableSlots.map((slot) {
                bool isSelected = _selectedSlot == slot;
                return GestureDetector(
                  onTap: () => setState(() => _selectedSlot = slot),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryBlue
                          : Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      slot,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummarySection(
            'Service Center',
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.location_on,
                color: AppColors.primaryBlue,
              ),
              title: Text(widget.franchise['name'] ?? ''),
              subtitle: Text(widget.franchise['address'] ?? ''),
            ),
          ),
          const SizedBox(height: 24),
          _buildSummarySection(
            'Selected Services',
            Column(
              children: _selectedServices
                  .map(
                    (s) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: AppColors.primaryBlue,
                      ),
                      title: Text(s['title']),
                      trailing: Text('₹${s['price'] ?? '0'}'),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 24),
          _buildSummarySection(
            'Appointment Details',
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event, color: AppColors.primaryBlue),
              title: Text(
                DateFormat('EEEE, MMM dd, yyyy').format(_selectedDay!),
              ),
              subtitle: Text('Time: $_selectedSlot'),
            ),
          ),
          const SizedBox(height: 24),
          _buildSummarySection(
            'Service Address',
            _isLoadingAddresses
                ? const CircularProgressIndicator()
                : _userAddresses.isEmpty
                ? TextButton(
                    onPressed: () => context.push('/app/addresses'),
                    child: const Text('Add Address'),
                  )
                : Column(
                    children: _userAddresses.map((addr) {
                      bool isSelected = _selectedAddress?['_id'] == addr['_id'];
                      return GestureDetector(
                        onTap: () => setState(() => _selectedAddress = addr),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primaryBlue
                                  : Colors.grey[300]!,
                              width: isSelected ? 2 : 1,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            color: isSelected
                                ? AppColors.primaryBlue.withOpacity(0.05)
                                : Colors.white,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSelected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                color: isSelected
                                    ? AppColors.primaryBlue
                                    : Colors.grey,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      addr['label'] ?? 'Home',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      '${addr['line1']}, ${addr['city']}',
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 24),
          _buildSummarySection(
            'Payment Summary',
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Amount To Pay',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '₹$_totalAmount',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryBlue,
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

  Widget _buildSummarySection(String title, Widget content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Colors.grey[500],
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        content,
      ],
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(24),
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
      child: Row(
        children: [
          if (_currentStep > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _currentStep--),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text('Back'),
              ),
            ),
          if (_currentStep > 0) const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: _canContinue()
                  ? (_currentStep < 2
                        ? () => setState(() => _currentStep++)
                        : _placeBooking)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _isBooking
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(_currentStep < 2 ? 'Continue' : 'Book Now'),
            ),
          ),
        ],
      ),
    );
  }

  bool _canContinue() {
    if (_currentStep == 0) return _selectedServices.isNotEmpty;
    if (_currentStep == 1) return _selectedDay != null && _selectedSlot != null;
    return _selectedAddress != null;
  }
}
