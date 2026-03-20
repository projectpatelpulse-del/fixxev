import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:go_router/go_router.dart';
import 'package:fixxev/core/services/api_service.dart';

class MapScreen extends StatefulWidget {
  final bool showControls;
  final List<dynamic>? franchises;
  const MapScreen({super.key, this.showControls = true, this.franchises});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  double _radius = 50.0;
  final double _maxRadius = 1000.0;
  bool _isLoading = true;
  LatLng? _currentPosition;
  List<dynamic> _allFranchises = [];
  List<dynamic> _filteredFranchises = [];
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      if (widget.franchises != null) {
        setState(() {
          _allFranchises = widget.franchises!;
        });
      } else {
        final franchises = await _apiService.getFranchises();
        setState(() {
          _allFranchises = franchises;
        });
      }
      await _getUserLocation();
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _getUserLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _isLoading = false);
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => _isLoading = false);
        return;
      }
    }

    Position position = await Geolocator.getCurrentPosition();
    setState(() {
      _currentPosition = LatLng(position.latitude, position.longitude);
      _isLoading = false;
    });

    _mapController.move(_currentPosition!, 12);
    _filterFranchises();
  }

  void _filterFranchises() {
    if (_currentPosition == null) {
      setState(() {
        _filteredFranchises = List.from(_allFranchises);
      });
      return;
    }

    setState(() {
      _filteredFranchises = _allFranchises.where((f) {
        double lat = (f['latitude'] ?? 0.0).toDouble();
        double lng = (f['longitude'] ?? 0.0).toDouble();
        if (lat == 0 || lng == 0) return false;

        double distanceInMeters = Geolocator.distanceBetween(
          _currentPosition!.latitude,
          _currentPosition!.longitude,
          lat,
          lng,
        );

        f['distanceVal'] = distanceInMeters / 1000;
        f['distance'] = '${(distanceInMeters / 1000).toStringAsFixed(1)} km';

        return (distanceInMeters / 1000) <= _radius;
      }).toList();

      _filteredFranchises.sort(
        (a, b) =>
            (a['distanceVal'] as double).compareTo(b['distanceVal'] as double),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 1. Flutter Map Layer (Replacing WebView)
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentPosition ?? const LatLng(20.5937, 78.9629),
              initialZoom: 5,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png',
                subdomains: const ['a', 'b', 'c', 'd'],
              ),

              // Search Radius Circle
              if (_currentPosition != null)
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: _currentPosition!,
                      radius: _radius * 1000,
                      useRadiusInMeter: true,
                      color: AppColors.primaryBlue.withOpacity(0.1),
                      borderColor: AppColors.primaryBlue,
                      borderStrokeWidth: 1,
                    ),
                  ],
                ),

              // Franchise Markers
              MarkerLayer(
                markers: [
                  // User Presence
                  if (_currentPosition != null)
                    Marker(
                      point: _currentPosition!,
                      width: 40,
                      height: 40,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Container(
                            width: 15,
                            height: 15,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryBlue,
                              shape: BoxShape.circle,
                              border: Border.fromBorderSide(
                                BorderSide(color: Colors.white, width: 2),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Center Markers
                  ..._filteredFranchises.map((f) {
                    return Marker(
                      point: LatLng(
                        (f['latitude'] ?? 0.0).toDouble(),
                        (f['longitude'] ?? 0.0).toDouble(),
                      ),
                      width: 40,
                      height: 40,
                      child: GestureDetector(
                        onTap: () =>
                            context.push('/app/centers/detail', extra: f),
                        child: const Icon(
                          Icons.location_on,
                          color: AppColors.primaryBlue,
                          size: 35,
                        ),
                      ),
                    );
                  }).toList(),
                ],
              ),
            ],
          ),

          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            ),

          // 2. Top Controls
          if (widget.showControls)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: Colors.black12, blurRadius: 10),
                          ],
                        ),
                        child: const Icon(
                          Icons.arrow_back,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: AppColors.primaryBlue,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _currentPosition != null
                                    ? 'Centers Near You'
                                    : 'Locating...',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 3. Bottom Radius & Carousel
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.white,
                    Colors.white.withOpacity(0.9),
                    Colors.transparent,
                  ],
                  stops: const [0.6, 0.8, 1.0],
                ),
              ),
              padding: const EdgeInsets.only(bottom: 20, top: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Search Radius',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${_radius.toInt()} km',
                              style: const TextStyle(
                                color: AppColors.primaryBlue,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _radius,
                          min: 5.0,
                          max: _maxRadius,
                          activeColor: AppColors.primaryBlue,
                          onChanged: (value) {
                            setState(() => _radius = value);
                          },
                          onChangeEnd: (value) => _filterFranchises(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_filteredFranchises.isNotEmpty)
                    SizedBox(
                      height: 110,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: _filteredFranchises.length,
                        itemBuilder: (context, index) {
                          final f = _filteredFranchises[index];
                          return GestureDetector(
                            onTap: () {
                              _mapController.move(
                                LatLng(
                                  (f['latitude'] ?? 0.0).toDouble(),
                                  (f['longitude'] ?? 0.0).toDouble(),
                                ),
                                15,
                              );
                            },
                            child: Container(
                              width: 250,
                              margin: const EdgeInsets.only(right: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.grey[200]!),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      f['profileImage'] ??
                                          'https://images.unsplash.com/photo-1486006396193-471e6144cf0e?auto=format&fit=crop&w=100&q=80',
                                      width: 60,
                                      height: 60,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          f['name'] ?? 'Workshop',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          f['distance'] ?? '',
                                          style: const TextStyle(
                                            color: AppColors.primaryBlue,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.info_outline,
                                      size: 20,
                                      color: Colors.grey,
                                    ),
                                    onPressed: () => context.push(
                                      '/app/centers/detail',
                                      extra: f,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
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
}
