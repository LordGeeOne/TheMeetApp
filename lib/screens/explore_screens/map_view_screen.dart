import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';
import '../../models/meet.dart';
import '../../pages/meet_details/meet_details_page.dart';

class MapScreen extends StatefulWidget {
  final List<Meet>? meets; // Optional for explore view
  final Meet? meet; // Optional for single meet view
  final String searchQuery;
  final String? selectedType;
  final DateTime? selectedDate;

  const MapScreen({
    super.key,
    this.meets,
    this.meet,
    this.searchQuery = '',
    this.selectedType,
    this.selectedDate,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  
  // Map configuration
  late CameraPosition _initialCameraPosition;
  final Set<Marker> _markers = {};
  
  // States
  bool _isLoading = true;
  String? _apiKey;
  
  // Location data
  LatLng? _userLocation;
  
  // Custom marker icons
  BitmapDescriptor? _userMarkerIcon;
  BitmapDescriptor? _meetMarkerIcon;

  @override
  void initState() {
    super.initState();
    _initializeMapData();
  }
  
  Future<void> _loadCustomMarkers() async {
    try {
      // Load custom marker icons
      // Use user_marker.png for user location
      _userMarkerIcon = await BitmapDescriptor.fromAssetImage(
        const ImageConfiguration(size: Size(64, 64)),
        'assets/images/user_marker.png',
      );
      
      // Use destination_marker.png for meet locations with valid coordinates
      _meetMarkerIcon = await BitmapDescriptor.fromAssetImage(
        const ImageConfiguration(size: Size(64, 64)),
        'assets/images/destination_marker.png',
      );
    } catch (e) {
      print('Error loading custom markers: $e');
      // Fallback to default markers if custom ones fail to load
      _userMarkerIcon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue);
      _meetMarkerIcon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
    }
  }
  
  Future<void> _initializeMapData() async {
    // Load custom markers first
    await _loadCustomMarkers();
    
    // Load the API key
    await _loadApiKey();
    
    // Initialize map position to default (South Africa)
    _initialCameraPosition = const CameraPosition(
      target: LatLng(-29.0, 24.0), // Default to South Africa
      zoom: 6.0,
    );
    
    // Get the current user location
    await _getUserLocation();
    
    // Add markers for filtered meets
    _addMeetMarkers();
    
    setState(() {
      _isLoading = false;
    });
  }
  
  void _addMeetMarkers() {
    if (widget.meets == null) return;
    
    // Filter meets based on search criteria
    final filteredMeets = widget.meets!.where((meet) {
      // Apply search query filter
      if (widget.searchQuery.isNotEmpty) {
        final query = widget.searchQuery.toLowerCase();
        if (!meet.title.toLowerCase().contains(query) &&
            !meet.description.toLowerCase().contains(query) &&
            !meet.location.toLowerCase().contains(query)) {
          return false;
        }
      }
      
      // Apply type filter
      if (widget.selectedType != null && widget.selectedType != 'All') {
        if (meet.type.toLowerCase() != widget.selectedType!.toLowerCase()) {
          return false;
        }
      }
      
      // Apply date filter
      if (widget.selectedDate != null) {
        final meetDate = DateTime(meet.time.year, meet.time.month, meet.time.day);
        final filterDate = DateTime(widget.selectedDate!.year, widget.selectedDate!.month, widget.selectedDate!.day);
        if (!meetDate.isAtSameMomentAs(filterDate)) {
          return false;
        }
      }
      
      // Only show meets with valid coordinates
      return meet.latitude != 0.0 && meet.longitude != 0.0;
    }).toList();
    
    // Add markers for filtered meets
    for (final meet in filteredMeets) {
      // Use destination marker for meet locations with valid coordinates
      BitmapDescriptor markerIcon = _meetMarkerIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
      
      _markers.add(
        Marker(
          markerId: MarkerId('meet_${meet.id}'),
          position: LatLng(meet.latitude, meet.longitude),
          icon: markerIcon,
          infoWindow: InfoWindow(
            title: meet.title,
            snippet: '${meet.type} • ${meet.location}',
          ),
          onTap: () {
            // You can add navigation to meet details here
            _showMeetBottomSheet(meet);
          },
        ),
      );
    }
  }
  
  void _showMeetBottomSheet(Meet meet) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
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
            // Header with meet type badge
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      meet.type.toUpperCase(),
                      style: const TextStyle(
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
            
            // Content
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    meet.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Description
                  Text(
                    meet.description,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black54,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Details with icons
                  _buildInfoRow(Icons.location_on, meet.location),
                  const SizedBox(height: 8),
                  _buildInfoRow(Icons.calendar_today, meet.getFormattedDate()),
                  const SizedBox(height: 8),
                  _buildInfoRow(Icons.group, '${meet.participantCount}/${meet.maxParticipants} participants'),
                  const SizedBox(height: 8),
                  _buildInfoRow(Icons.info_outline, 'Status: ${meet.status}'),
                  const SizedBox(height: 24),
                  
                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.close),
                          label: const Text('Close'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.grey[600],
                            side: BorderSide(color: Colors.grey[300]!),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _navigateToMeetDetails(meet);
                          },
                          icon: const Icon(Icons.arrow_forward),
                          label: const Text('Go to Meet'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            elevation: 2,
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
      ),
    );
  }
  
  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: Theme.of(context).primaryColor,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
  
  void _navigateToMeetDetails(Meet meet) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MeetDetailScreen(meetId: meet.id),
      ),
    );
  }
  
  // Load API key from AndroidManifest metadata - Cache it statically to avoid repeated loading
  static String? _cachedApiKey;
  
  Future<void> _loadApiKey() async {
    // Return cached key if already loaded
    if (_cachedApiKey != null) {
      _apiKey = _cachedApiKey;
      return;
    }
    
    try {
      // Access the Google Maps API key from the platform
      _apiKey = await const MethodChannel('com.themeetapp/google_maps')
          .invokeMethod<String>('getGoogleMapsApiKey');
      _cachedApiKey = _apiKey; // Cache for future use
    } catch (e) {
      // Fallback to the hardcoded key in case of failure
      _apiKey = 'AIzaSyAQ17kkP9aDARg3KumcY7teBGK3EB_AVnY';
      _cachedApiKey = _apiKey; // Cache fallback key too
    }
  }
  
  Future<void> _getUserLocation() async {
    try {
      // Check location permissions only once per session
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          // If permission denied, show a message
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Location permissions are denied')),
            );
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        // If permission permanently denied, show settings option
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Location permissions are permanently denied, please enable them in settings'),
              action: SnackBarAction(
                label: 'Settings',
                onPressed: () {
                  openAppSettings();
                },
              ),
            ),
          );
        }
        return;
      }

      // Get the current position with optimized accuracy for battery saving
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium, // Changed from high to medium for battery saving
        timeLimit: const Duration(seconds: 10), // Add timeout to prevent hanging
      );

      if (mounted) {
        setState(() {
          _userLocation = LatLng(position.latitude, position.longitude);
          // Update the user marker with the new location
          _updateUserMarker();
          // Update camera position to user location
          _initialCameraPosition = CameraPosition(
            target: _userLocation!,
            zoom: 15.0,
          );
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error getting location: $e')),
        );
      }
    }
  }
  
  void _updateUserMarker() {
    if (_userLocation != null) {
      // Remove existing user marker if it exists
      _markers.removeWhere((marker) => marker.markerId.value == 'user_location');
      
      // Add new user marker with custom user marker icon
      _markers.add(
        Marker(
          markerId: const MarkerId('user_location'),
          position: _userLocation!,
          icon: _userMarkerIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          infoWindow: const InfoWindow(
            title: 'Your Location',
          ),
        ),
      );
    }
  }
  
  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading 
      ? const Center(child: CircularProgressIndicator())
      : GoogleMap(
          initialCameraPosition: _initialCameraPosition,
          markers: _markers,
          myLocationEnabled: false,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: true,
          mapToolbarEnabled: false,
          compassEnabled: true,
          rotateGesturesEnabled: true,
          tiltGesturesEnabled: true,
          scrollGesturesEnabled: true,
          zoomGesturesEnabled: true,
          buildingsEnabled: false,
          trafficEnabled: false,
          mapType: MapType.normal,
          onMapCreated: (GoogleMapController controller) {
            _controller.complete(controller);
            // Apply custom map style to remove POIs and create a clean, professional look
            controller.setMapStyle('''
            [
              {
                "featureType": "poi",
                "stylers": [
                  {
                    "visibility": "off"
                  }
                ]
              },
              {
                "featureType": "poi.business",
                "stylers": [
                  {
                    "visibility": "off"
                  }
                ]
              },
              {
                "featureType": "poi.park",
                "stylers": [
                  {
                    "visibility": "off"
                  }
                ]
              },
              {
                "featureType": "poi.place_of_worship",
                "stylers": [
                  {
                    "visibility": "off"
                  }
                ]
              },
              {
                "featureType": "poi.school",
                "stylers": [
                  {
                    "visibility": "off"
                  }
                ]
              },
              {
                "featureType": "poi.medical",
                "stylers": [
                  {
                    "visibility": "off"
                  }
                ]
              },
              {
                "featureType": "poi.government",
                "stylers": [
                  {
                    "visibility": "off"
                  }
                ]
              },
              {
                "featureType": "poi.attraction",
                "stylers": [
                  {
                    "visibility": "off"
                  }
                ]
              },
              {
                "featureType": "poi.sports_complex",
                "stylers": [
                  {
                    "visibility": "off"
                  }
                ]
              },
              {
                "featureType": "transit",
                "stylers": [
                  {
                    "visibility": "off"
                  }
                ]
              },
              {
                "featureType": "transit.station",
                "stylers": [
                  {
                    "visibility": "off"
                  }
                ]
              },
              {
                "featureType": "administrative.land_parcel",
                "stylers": [
                  {
                    "visibility": "off"
                  }
                ]
              },
              {
                "featureType": "administrative.neighborhood",
                "stylers": [
                  {
                    "visibility": "off"
                  }
                ]
              },
              {
                "featureType": "road",
                "elementType": "labels.text",
                "stylers": [
                  {
                    "color": "#666666"
                  },
                  {
                    "weight": 0.5
                  }
                ]
              },
              {
                "featureType": "road",
                "elementType": "geometry",
                "stylers": [
                  {
                    "color": "#ffffff"
                  }
                ]
              },
              {
                "featureType": "road.highway",
                "elementType": "geometry",
                "stylers": [
                  {
                    "color": "#f5f5f5"
                  }
                ]
              },
              {
                "featureType": "road.arterial",
                "elementType": "geometry",
                "stylers": [
                  {
                    "color": "#ffffff"
                  }
                ]
              },
              {
                "featureType": "landscape",
                "stylers": [
                  {
                    "color": "#f8f8f8"
                  }
                ]
              },
              {
                "featureType": "water",
                "stylers": [
                  {
                    "color": "#e1f2ff"
                  }
                ]
              }
            ]
            ''');
            
            // Move camera to user location if available
            if (_userLocation != null) {
              controller.animateCamera(CameraUpdate.newCameraPosition(
                CameraPosition(
                  target: _userLocation!,
                  zoom: 15.0,
                ),
              ));
            }
          },
        );
  }
}
