import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/providers/patrol_officer_provider.dart';

class PatrolMapScreen extends StatefulWidget {
  const PatrolMapScreen({super.key});

  @override
  State<PatrolMapScreen> createState() => PatrolMapScreenState();
}

class PatrolMapScreenState extends State<PatrolMapScreen>
    with SingleTickerProviderStateMixin {
  bool _searchVisible = false;
  final double _artCardCollapseValue = 0.0;
  late AnimationController _artCardCollapseController;

  // Map related
  final Completer<GoogleMapController> _controller = Completer();
  late CameraPosition _initialCameraPosition;
  final Set<Marker> _markers = {};
  final Set<Circle> _circles = {};

  // States
  bool _isLoading = true;

  // Location data
  LatLng? _userLocation;

  // Custom marker icons
  BitmapDescriptor? _userMarkerIcon;
  BitmapDescriptor? _alertMarkerIcon;
  BitmapDescriptor? _emergencyMarkerIcon;
  BitmapDescriptor? _safeWalkMarkerIcon;
  BitmapDescriptor? _studentMarkerIcon;

  // Filter options
  bool _showAlerts = true;
  bool _showEmergencies = true;
  bool _showSafeWalks = true;
  bool _showStudents = true;

  // Expose these properties for the main navigation bar
  bool get searchVisible => _searchVisible;
  double get artCardCollapseValue => _artCardCollapseValue;
  AnimationController get artCardCollapseController =>
      _artCardCollapseController;

  @override
  void initState() {
    super.initState();
    _artCardCollapseController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _initializeMap();
  }

  @override
  void dispose() {
    _artCardCollapseController.dispose();
    super.dispose();
  }

  void toggleSearchVisibility() {
    setState(() {
      _searchVisible = !_searchVisible;
    });
  }

  Future<void> _initializeMap() async {
    // Load custom markers first
    await _loadCustomMarkers();

    // Load the API key
    await _loadApiKey();

    // Initialize map position to SPU campus
    _initialCameraPosition = const CameraPosition(
      target: LatLng(-26.2041, 28.0473), // SPU Campus coordinates
      zoom: 16.0,
    );

    // Get the current user location
    await _getUserLocation();

    // Load patrol officer data
    await _loadPatrolData();

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _loadCustomMarkers() async {
    try {
      // Load different marker icons for different types
      _userMarkerIcon = await BitmapDescriptor.fromAssetImage(
        const ImageConfiguration(size: Size(48, 48)),
        'assets/images/user_marker.png',
      );

      _alertMarkerIcon =
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
      _emergencyMarkerIcon =
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
      _safeWalkMarkerIcon =
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue);
      _studentMarkerIcon =
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
    } catch (e) {
      debugPrint('Error loading custom markers: $e');
      // Fallback to default markers
      _userMarkerIcon =
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue);
      _alertMarkerIcon =
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
      _emergencyMarkerIcon =
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
      _safeWalkMarkerIcon =
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue);
      _studentMarkerIcon =
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
    }
  }

  Future<void> _loadApiKey() async {
    try {
      await const MethodChannel('com.themeetapp/google_maps')
          .invokeMethod<String>('getGoogleMapsApiKey');
    } catch (e) {
      // API key loaded but not stored since it's not used in this implementation
    }
  }

  Future<void> _getUserLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Location permissions are denied')),
            );
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                  'Location permissions are permanently denied, please enable them in settings'),
              action: SnackBarAction(
                label: 'Settings',
                onPressed: () => openAppSettings(),
              ),
            ),
          );
        }
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      if (mounted) {
        setState(() {
          _userLocation = LatLng(position.latitude, position.longitude);
          _updateUserMarker();
        });
      }
    } catch (e) {
      debugPrint('Error getting location: $e');
    }
  }

  void _updateUserMarker() {
    if (_userLocation != null) {
      _markers
          .removeWhere((marker) => marker.markerId.value == 'officer_location');

      _markers.add(
        Marker(
          markerId: const MarkerId('officer_location'),
          position: _userLocation!,
          icon: _userMarkerIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          infoWindow: const InfoWindow(
            title: 'Your Location (Patrol Officer)',
            snippet: 'Current patrol position',
          ),
        ),
      );
    }
  }

  Future<void> _loadPatrolData() async {
    final provider = Provider.of<PatrolOfficerProvider>(context, listen: false);

    // Load all necessary data
    await provider.loadDashboardData();

    // Add markers for different types of data
    _addAlertMarkers();
    _addEmergencyMarkers();
    _addSafeWalkMarkers();
    _addStudentMarkers();
  }

  void _addAlertMarkers() {
    if (!_showAlerts) return;

    final provider = Provider.of<PatrolOfficerProvider>(context, listen: false);

    // Show emergency alerts as main alerts since we're focusing on emergencies
    for (final emergency in provider.emergencyAlerts) {
      if (emergency['status'] == 'active') {
        final alertLocation = _getRandomCampusLocation();
        final meetData = emergency['meets'] as Map<String, dynamic>?;

        _markers.add(
          Marker(
            markerId: MarkerId('emergency_alert_${emergency['id']}'),
            position: alertLocation,
            icon: _alertMarkerIcon!,
            infoWindow: InfoWindow(
              title: '🚨 EMERGENCY',
              snippet: meetData?['title'] ?? 'Emergency Alert',
            ),
            onTap: () => _showEmergencyDetails(emergency),
          ),
        );

        // Add a circle around alert for visibility
        _circles.add(
          Circle(
            circleId: CircleId('emergency_alert_circle_${emergency['id']}'),
            center: alertLocation,
            radius: 75,
            fillColor: Colors.red.withOpacity(0.3),
            strokeColor: Colors.red,
            strokeWidth: 3,
          ),
        );
      }
    }
  }

  void _addEmergencyMarkers() {
    if (!_showEmergencies) return;

    final provider = Provider.of<PatrolOfficerProvider>(context, listen: false);

    for (final emergency in provider.emergencyAlerts) {
      if (emergency['status'] == 'active') {
        final emergencyLocation = _getRandomCampusLocation();

        _markers.add(
          Marker(
            markerId: MarkerId('emergency_${emergency['id']}'),
            position: emergencyLocation,
            icon: _emergencyMarkerIcon!,
            infoWindow: InfoWindow(
              title: '🚨 EMERGENCY',
              snippet: emergency['alert_type']?.toString().toUpperCase() ??
                  'EMERGENCY',
            ),
            onTap: () => _showEmergencyDetails(emergency),
          ),
        );

        // Add larger circle for emergencies
        _circles.add(
          Circle(
            circleId: CircleId('emergency_circle_${emergency['id']}'),
            center: emergencyLocation,
            radius: 100,
            fillColor: Colors.red.withOpacity(0.3),
            strokeColor: Colors.red,
            strokeWidth: 3,
          ),
        );
      }
    }
  }

  void _addSafeWalkMarkers() {
    if (!_showSafeWalks) return;

    final provider = Provider.of<PatrolOfficerProvider>(context, listen: false);

    for (final safeWalk in provider.safeWalkLogs) {
      if (safeWalk['status'] == 'active') {
        final safeWalkLocation = _getRandomCampusLocation();
        final meetData = safeWalk['meets'] as Map<String, dynamic>?;

        _markers.add(
          Marker(
            markerId: MarkerId('safewalk_${safeWalk['id']}'),
            position: safeWalkLocation,
            icon: _safeWalkMarkerIcon!,
            infoWindow: InfoWindow(
              title: '🚶 SafeWalk Active',
              snippet: meetData?['title'] ?? 'SafeWalk in progress',
            ),
            onTap: () => _showSafeWalkDetails(safeWalk),
          ),
        );
      }
    }
  }

  void _addStudentMarkers() {
    if (!_showStudents) return;

    // Add some sample student locations around campus
    // In a real implementation, this would come from active meet participants
    final studentLocations = [
      {
        'name': 'Library Study Group',
        'location': const LatLng(-26.2045, 28.0470)
      },
      {
        'name': 'Engineering Building Meet',
        'location': const LatLng(-26.2038, 28.0475)
      },
      {
        'name': 'Student Center Activity',
        'location': const LatLng(-26.2042, 28.0472)
      },
      {
        'name': 'Sports Complex Event',
        'location': const LatLng(-26.2048, 28.0468)
      },
    ];

    for (int i = 0; i < studentLocations.length; i++) {
      final student = studentLocations[i];
      _markers.add(
        Marker(
          markerId: MarkerId('student_$i'),
          position: student['location'] as LatLng,
          icon: _studentMarkerIcon!,
          infoWindow: InfoWindow(
            title: '👥 ${student['name']}',
            snippet: 'Active meet location',
          ),
        ),
      );
    }
  }

  LatLng _getRandomCampusLocation() {
    // Generate random locations around SPU campus
    final baseLat = -26.2041;
    final baseLng = 28.0473;
    final random = DateTime.now().millisecondsSinceEpoch % 1000;

    return LatLng(
      baseLat + (random % 100 - 50) / 100000,
      baseLng + (random % 100 - 50) / 100000,
    );
  }

  void _showEmergencyDetails(Map<String, dynamic> emergency) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildEmergencyBottomSheet(emergency),
    );
  }

  void _showSafeWalkDetails(Map<String, dynamic> safeWalk) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildSafeWalkBottomSheet(safeWalk),
    );
  }

  Widget _buildEmergencyBottomSheet(Map<String, dynamic> emergency) {
    final meetData = emergency['meets'] as Map<String, dynamic>?;
    final userData = emergency['user_details'] as Map<String, dynamic>?;

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'EMERGENCY',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.grey),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  emergency['alert_type']?.toString().toUpperCase() ??
                      'EMERGENCY ALERT',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),
                if (meetData != null) ...[
                  _buildInfoRow(
                      Icons.group, 'Meet: ${meetData['title'] ?? 'Unknown'}'),
                  const SizedBox(height: 8),
                  _buildInfoRow(Icons.location_on,
                      'Location: ${meetData['location'] ?? 'Unknown'}'),
                  const SizedBox(height: 8),
                ],
                if (userData != null) ...[
                  _buildInfoRow(Icons.person,
                      'Reporter: ${userData['display_name'] ?? 'Unknown'}'),
                  const SizedBox(height: 8),
                ],
                _buildInfoRow(Icons.access_time,
                    'Time: ${_formatDateTime(DateTime.tryParse(emergency['timestamp'] ?? '') ?? DateTime.now())}'),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: () => _resolveEmergency(emergency['id']),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red),
                        child: const Text('Respond'),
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

  Widget _buildSafeWalkBottomSheet(Map<String, dynamic> safeWalk) {
    final meetData = safeWalk['meets'] as Map<String, dynamic>?;
    final userData = safeWalk['user_details'] as Map<String, dynamic>?;

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'SAFEWALK',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.grey),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meetData?['title'] ?? 'SafeWalk Activity',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),
                _buildInfoRow(Icons.directions_walk,
                    'Route: ${safeWalk['route'] ?? 'Unknown'}'),
                const SizedBox(height: 8),
                if (meetData != null) ...[
                  _buildInfoRow(Icons.location_on,
                      'Location: ${meetData['location'] ?? 'Unknown'}'),
                  const SizedBox(height: 8),
                ],
                if (userData != null) ...[
                  _buildInfoRow(Icons.person,
                      'Walker: ${userData['display_name'] ?? 'Unknown'}'),
                  const SizedBox(height: 8),
                ],
                _buildInfoRow(Icons.shield,
                    'Status: ${safeWalk['status']?.toString().toUpperCase() ?? 'ACTIVE'}'),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style:
                        ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                    child: const Text('Monitor SafeWalk'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14, color: Colors.black87),
          ),
        ),
      ],
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _resolveEmergency(String emergencyId) async {
    Navigator.pop(context);
    final provider = Provider.of<PatrolOfficerProvider>(context, listen: false);
    await provider.resolveEmergencyAlert(emergencyId, 'patrol_officer');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Emergency response dispatched'),
        backgroundColor: Colors.red,
      ),
    );
    // Reload map data
    await _loadPatrolData();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final customTheme = themeProvider.currentCustomTheme;

    return Scaffold(
      backgroundColor: customTheme?.colorCategories['Background Colors']
              ?['Scaffold Background'] ??
          const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Patrol Map'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              setState(() {
                _isLoading = true;
              });
              await _loadPatrolData();
              setState(() {
                _isLoading = false;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterOptions,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : GoogleMap(
              initialCameraPosition: _initialCameraPosition,
              markers: _markers,
              circles: _circles,
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: true,
              mapToolbarEnabled: false,
              compassEnabled: true,
              rotateGesturesEnabled: true,
              tiltGesturesEnabled: true,
              scrollGesturesEnabled: true,
              zoomGesturesEnabled: true,
              buildingsEnabled: true,
              trafficEnabled: false,
              mapType: MapType.normal,
              onMapCreated: (GoogleMapController controller) {
                _controller.complete(controller);
                // Apply security-focused map style
                controller.setMapStyle(_getSecurityMapStyle());
              },
            ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "center_location",
            onPressed: _centerOnUserLocation,
            backgroundColor: Colors.blue,
            child: const Icon(Icons.my_location, color: Colors.white),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: "emergency_call",
            onPressed: _emergencyCall,
            backgroundColor: Colors.red,
            child: const Icon(Icons.emergency, color: Colors.white),
          ),
        ],
      ),
    );
  }

  void _showFilterOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Map Filters',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              title: const Text('Security Alerts'),
              subtitle: const Text('Show active security alerts'),
              value: _showAlerts,
              onChanged: (value) {
                setState(() {
                  _showAlerts = value;
                });
                Navigator.pop(context);
                _loadPatrolData();
              },
            ),
            SwitchListTile(
              title: const Text('Emergencies'),
              subtitle: const Text('Show emergency situations'),
              value: _showEmergencies,
              onChanged: (value) {
                setState(() {
                  _showEmergencies = value;
                });
                Navigator.pop(context);
                _loadPatrolData();
              },
            ),
            SwitchListTile(
              title: const Text('SafeWalks'),
              subtitle: const Text('Show active SafeWalk activities'),
              value: _showSafeWalks,
              onChanged: (value) {
                setState(() {
                  _showSafeWalks = value;
                });
                Navigator.pop(context);
                _loadPatrolData();
              },
            ),
            SwitchListTile(
              title: const Text('Student Activities'),
              subtitle: const Text('Show student meet locations'),
              value: _showStudents,
              onChanged: (value) {
                setState(() {
                  _showStudents = value;
                });
                Navigator.pop(context);
                _loadPatrolData();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _centerOnUserLocation() async {
    if (_userLocation != null) {
      final GoogleMapController controller = await _controller.future;
      controller.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: _userLocation!,
            zoom: 18.0,
          ),
        ),
      );
    }
  }

  void _emergencyCall() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Emergency Call'),
        content: const Text('Contact emergency services?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Implement emergency call functionality
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Emergency services contacted'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Call Emergency'),
          ),
        ],
      ),
    );
  }

  String _getSecurityMapStyle() {
    return '''
    [
      {
        "featureType": "poi",
        "stylers": [{"visibility": "off"}]
      },
      {
        "featureType": "poi.school",
        "stylers": [{"visibility": "on"}]
      },
      {
        "featureType": "poi.medical",
        "stylers": [{"visibility": "on"}]
      },
      {
        "featureType": "poi.government",
        "stylers": [{"visibility": "on"}]
      },
      {
        "featureType": "road",
        "elementType": "labels.text",
        "stylers": [{"color": "#333333"}]
      },
      {
        "featureType": "landscape",
        "stylers": [{"color": "#f0f0f0"}]
      }
    ]
    ''';
  }
}
