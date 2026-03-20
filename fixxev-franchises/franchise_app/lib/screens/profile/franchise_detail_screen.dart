import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:franchise_app/core/api_service.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

class FranchiseDetailScreen extends StatefulWidget {
  const FranchiseDetailScreen({super.key});

  @override
  State<FranchiseDetailScreen> createState() => _FranchiseDetailScreenState();
}

class _FranchiseDetailScreenState extends State<FranchiseDetailScreen> {
  final ApiService _apiService = ApiService();
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = true;
  bool _isSaving = false;
  Map<String, dynamic>? _profile;

  final TextEditingController _descriptionController = TextEditingController();
  String _profileImage = '';
  List<String> _galleryImages = [];
  List<Map<String, dynamic>> _technicians = [];

  // Working Hours State
  final List<Map<String, dynamic>> _workingHours = [
    {
      'day': 'Monday',
      'open': '09:00 AM',
      'close': '07:00 PM',
      'isClosed': false,
    },
    {
      'day': 'Tuesday',
      'open': '09:00 AM',
      'close': '07:00 PM',
      'isClosed': false,
    },
    {
      'day': 'Wednesday',
      'open': '09:00 AM',
      'close': '07:00 PM',
      'isClosed': false,
    },
    {
      'day': 'Thursday',
      'open': '09:00 AM',
      'close': '07:00 PM',
      'isClosed': false,
    },
    {
      'day': 'Friday',
      'open': '09:00 AM',
      'close': '07:00 PM',
      'isClosed': false,
    },
    {
      'day': 'Saturday',
      'open': '09:00 AM',
      'close': '07:00 PM',
      'isClosed': false,
    },
    {
      'day': 'Sunday',
      'open': '09:00 AM',
      'close': '01:00 PM',
      'isClosed': true,
    },
  ];

  // Additional Features
  final List<Map<String, dynamic>> _features = [
    {'name': 'Waiting Lounge', 'value': false},
    {'name': 'Free WiFi', 'value': false},
    {'name': 'Drinking Water', 'value': false},
    {'name': 'Air Conditioning', 'value': false},
    {'name': 'CCTV Security', 'value': false},
    {'name': 'Card/Digital Payment', 'value': false},
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final data = await _apiService.getProfile();
      setState(() {
        _profile = data;
        _descriptionController.text = data['description'] ?? '';
        _profileImage = data['profileImage'] ?? '';
        _galleryImages = List<String>.from(data['galleryImages'] ?? []);

        if (data['businessHours'] != null &&
            (data['businessHours'] as List).isNotEmpty) {
          final savedHours = data['businessHours'] as List;
          for (int i = 0; i < _workingHours.length; i++) {
            final found = savedHours.firstWhere(
              (h) => h['day'] == _workingHours[i]['day'],
              orElse: () => null,
            );
            if (found != null) {
              _workingHours[i] = Map<String, dynamic>.from(found);
            }
          }
        }

        if (data['additionalFeatures'] != null &&
            (data['additionalFeatures'] as List).isNotEmpty) {
          final savedFeatures = data['additionalFeatures'] as List;
          for (int i = 0; i < _features.length; i++) {
            final found = savedFeatures.firstWhere(
              (f) => f['name'] == _features[i]['name'],
              orElse: () => null,
            );
            if (found != null) {
              _features[i] = Map<String, dynamic>.from(found);
            }
          }
        }

        if (data['technicians'] != null) {
          _technicians = List<Map<String, dynamic>>.from(
            (data['technicians'] as List).map(
              (t) => Map<String, dynamic>.from(t),
            ),
          );
        }

        if (data['latitude'] != null && data['longitude'] != null) {
          // Check if values are valid numbers before using
          final lat = data['latitude'];
          final lng = data['longitude'];
          if (lat != 0.0 && lng != 0.0) {
            _currentLocation = LatLng(lat.toDouble(), lng.toDouble());
            _isLocationSet = true;
          }
        }

        _isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickProfileImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final bytes = await image.readAsBytes();
      try {
        final url = await _apiService.uploadFile(bytes, image.name);
        setState(() => _profileImage = url);
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    }
  }

  Future<void> _addGalleryImage() async {
    if (_galleryImages.length >= 5) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Max 5 gallery images allowed')));
      return;
    }
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final bytes = await image.readAsBytes();
      try {
        final url = await _apiService.uploadFile(bytes, image.name);
        setState(() => _galleryImages.add(url));
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isSaving = true);
    try {
      await _apiService.updateProfile({
        'description': _descriptionController.text,
        'profileImage': _profileImage,
        'galleryImages': _galleryImages,
        'businessHours': _workingHours,
        'additionalFeatures': _features,
        'technicians': _technicians,
        if (_isLocationSet) ...{
          'latitude': _currentLocation.latitude,
          'longitude': _currentLocation.longitude,
        },
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Profile updated successfully!')));
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Update failed: $e')));
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Manage Franchise Details'),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_isSaving)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            TextButton(
              onPressed: _saveProfile,
              child: const Text(
                'SAVE',
                style: TextStyle(
                  color: AppColors.primaryBlack,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildReadOnlySection(),
            const SizedBox(height: 24),
            _buildMarketingSection(),
            const SizedBox(height: 24),
            _buildWorkingHoursSection(),
            const SizedBox(height: 24),
            _buildLocationConfigSection(),
            const SizedBox(height: 24),
            _buildFeaturesSection(),
            const SizedBox(height: 24),
            _buildTechniciansSection(),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildReadOnlySection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified, color: Colors.green, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Approved Details',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Spacer(),
              Text(
                _profile?['status'] ?? 'Pending',
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          _buildInfoRow('Franchise Name', _profile?['name'] ?? ''),
          _buildInfoRow('Owner Name', _profile?['ownerName'] ?? ''),
          _buildInfoRow('Email', _profile?['email'] ?? ''),
          _buildInfoRow('Location', _profile?['location'] ?? ''),
          const SizedBox(height: 8),
          const Text(
            'Note: Approved details cannot be changed. Contact admin for corrections.',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 11,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarketingSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Display Information',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 16),
          const Text(
            'Main Profile Image',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _pickProfileImage,
            child: Container(
              height: 150,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                image: _profileImage.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(_profileImage),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: _profileImage.isEmpty
                  ? const Icon(Icons.add_a_photo, size: 40, color: Colors.grey)
                  : null,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Description',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _descriptionController,
            maxLines: null,
            minLines: 5,
            decoration: InputDecoration(
              hintText:
                  'Describe your workshop and specializations in detail...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              filled: true,
              fillColor: Colors.grey[50],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Gallery Images (Max 5)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              Text(
                '${_galleryImages.length}/5',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 80,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ..._galleryImages.asMap().entries.map((entry) {
                  return Stack(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          image: DecorationImage(
                            image: NetworkImage(entry.value),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 2,
                        right: 10,
                        child: GestureDetector(
                          onTap: () => setState(
                            () => _galleryImages.removeAt(entry.key),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
                if (_galleryImages.length < 5)
                  GestureDetector(
                    onTap: _addGalleryImage,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.grey[300]!,
                          style: BorderStyle.none,
                        ),
                      ),
                      child: const Icon(Icons.add, color: Colors.grey),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkingHoursSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Working Hours',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 16),
          ..._workingHours.map((h) => _buildDayRow(h)),
        ],
      ),
    );
  }

  Widget _buildDayRow(Map<String, dynamic> h) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              h['day'],
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: h['isClosed']
                ? const Text(
                    'Closed',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : Row(
                    children: [
                      _buildTimeChip(
                        h['open'],
                        (val) => setState(() => h['open'] = val),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: Text('-'),
                      ),
                      _buildTimeChip(
                        h['close'],
                        (val) => setState(() => h['close'] = val),
                      ),
                    ],
                  ),
          ),
          Switch(
            value: !h['isClosed'],
            onChanged: (val) => setState(() => h['isClosed'] = !val),
            activeColor: AppColors.primaryBlack,
          ),
        ],
      ),
    );
  }

  Widget _buildTimeChip(String time, Function(String) onSelect) {
    return GestureDetector(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.now(),
        );
        if (picked != null) {
          onSelect(picked.format(context));
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(time, style: const TextStyle(fontSize: 12)),
      ),
    );
  }

  LatLng _currentLocation = const LatLng(20.5937, 78.9629); // India Center
  final MapController _mapController = MapController();
  bool _isLocationSet = false;

  Widget _buildLocationConfigSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Workshop Location',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              if (!_isLocationSet)
                TextButton.icon(
                  onPressed: _getCurrentLocation,
                  icon: const Icon(Icons.my_location, size: 16),
                  label: const Text('Use Current Location'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 250,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _currentLocation,
                      initialZoom: 5,
                      onTap: (tapPosition, point) {
                        setState(() {
                          _currentLocation = point;
                          _isLocationSet = true;
                        });
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.fixxev.franchise_app',
                      ),
                      if (_isLocationSet)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _currentLocation,
                              width: 80,
                              height: 80,
                              child: const Icon(
                                Icons.location_on,
                                color: Colors.red,
                                size: 40,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: const Text(
                        'Tap map to set location',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLocationSet) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Location set: ${_currentLocation.latitude.toStringAsFixed(6)}, ${_currentLocation.longitude.toStringAsFixed(6)}',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check service only if not on web or if we want to be very safe
    try {
      // isLocationServiceEnabled is sometimes not implemented on Web platform channel
      if (!kIsWeb) {
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Location services are disabled.')),
          );
          return;
        }
      }
    } catch (e) {
      debugPrint('Error checking location service: $e');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Location permissions are denied')),
        );
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Location permissions are permanently denied, we cannot request permissions.',
          ),
        ),
      );
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: kIsWeb
            ? null
            : const LocationSettings(accuracy: LocationAccuracy.high),
      );
      setState(() {
        _currentLocation = LatLng(position.latitude, position.longitude);
        _isLocationSet = true;
        _mapController.move(_currentLocation, 15);
      });
    } catch (e) {
      debugPrint('Error getting position: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not find your exact location. Please tap on the map to set it manually.',
          ),
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  Widget _buildFeaturesSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Additional Facilities',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Text(
            'Select facilities available at your center',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: _features.map((f) {
              return FilterChip(
                label: Text(f['name']),
                selected: f['value'],
                onSelected: (val) => setState(() => f['value'] = val),
                backgroundColor: AppColors.primaryBlack.withOpacity(0.1),
                selectedColor: AppColors.primaryBlack.withOpacity(0.2),
                checkmarkColor: AppColors.primaryBlack,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTechniciansSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Our Technicians',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              TextButton.icon(
                onPressed: _showAddTechnicianDialog,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add New'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_technicians.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'No technicians added yet',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _technicians.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                final t = _technicians[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundImage:
                        t['image'] != null && t['image'].toString().isNotEmpty
                        ? NetworkImage(t['image'])
                        : null,
                    child: t['image'] == null || t['image'].toString().isEmpty
                        ? const Icon(Icons.person)
                        : null,
                  ),
                  title: Text(t['name'] ?? ''),
                  subtitle: Text(
                    '${t['specialization'] ?? ''} • ${t['experience'] ?? ''} Exp',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () =>
                        setState(() => _technicians.removeAt(index)),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  void _showAddTechnicianDialog() {
    final nameController = TextEditingController();
    final specController = TextEditingController();
    final expController = TextEditingController();
    String tempImageUrl = '';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Technician'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () async {
                    final XFile? image = await _picker.pickImage(
                      source: ImageSource.gallery,
                    );
                    if (image != null) {
                      final bytes = await image.readAsBytes();
                      final url = await _apiService.uploadFile(
                        bytes,
                        image.name,
                      );
                      setDialogState(() => tempImageUrl = url);
                    }
                  },
                  child: CircleAvatar(
                    radius: 30,
                    backgroundImage: tempImageUrl.isNotEmpty
                        ? NetworkImage(tempImageUrl)
                        : null,
                    child: tempImageUrl.isEmpty
                        ? const Icon(Icons.add_a_photo)
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'FullName'),
                ),
                TextField(
                  controller: specController,
                  decoration: const InputDecoration(
                    labelText: 'Specialization (e.g. Battery Expert)',
                  ),
                ),
                TextField(
                  controller: expController,
                  decoration: const InputDecoration(
                    labelText: 'Experience (e.g. 5 Years)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  setState(() {
                    _technicians.add({
                      'name': nameController.text,
                      'specialization': specController.text,
                      'experience': expController.text,
                      'image': tempImageUrl,
                      'rating': 4.5,
                    });
                  });
                  Navigator.pop(context);
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
