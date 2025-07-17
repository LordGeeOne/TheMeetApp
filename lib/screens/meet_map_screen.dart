import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as flutter_provider;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/models/chat.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/widgets/navigation/consistent_app_bar.dart';
import 'package:the_meet_app/screens/messages_screens/chat_screen.dart';
import 'package:the_meet_app/services/service_locator.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';

// Helper class removed - simplifying the screen

class MeetMapScreen extends StatefulWidget {
  final Meet meet;

  const MeetMapScreen({
    super.key,
    required this.meet,
  });

  @override
  State<MeetMapScreen> createState() => _MeetMapScreenState();
}

class _MeetMapScreenState extends State<MeetMapScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  
  // Map configuration
  late CameraPosition _initialCameraPosition;
  final Set<Marker> _markers = {};
  
  // Directions
  final Set<Polyline> _polylines = {};
  
  // States
  bool _isLoading = true;
  bool _directionsLoaded = false;
  bool _directionsRequested = false;
  String? _apiKey;
  
  // Location data
  LatLng? _userLocation;
  LatLng? _meetLocation;
  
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
      _userMarkerIcon = await BitmapDescriptor.fromAssetImage(
        const ImageConfiguration(size: Size(64, 64)),
        'assets/images/user_marker.png',
      );
      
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
    final meetLat = widget.meet.latitude;
    final meetLng = widget.meet.longitude;
    
    // Load custom markers first
    await _loadCustomMarkers();
    
    // Set meet location if coordinates are available
    _meetLocation = (meetLat != 0 && meetLng != 0)
        ? LatLng(meetLat, meetLng)
        : null;
    
    // Load the API key
    await _loadApiKey();
    
    // Initialize map position based on meet location or default
    _initialCameraPosition = _meetLocation != null
        ? CameraPosition(target: _meetLocation!, zoom: 14.0)
        : const CameraPosition(
            target: LatLng(-29.0, 24.0), // Default to South Africa
            zoom: 6.0,
          );
    
    // Get the current user location
    await _getUserLocation();
    
    // Add the meet location marker if available
    if (_meetLocation != null) {
      _markers.add(
        Marker(
          markerId: const MarkerId('meet_location'),
          position: _meetLocation!,
          icon: _meetMarkerIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(
            title: widget.meet.title,
            snippet: widget.meet.location,
          ),
        ),
      );
    }
    
    // Add user location marker if available
    if (_userLocation != null) {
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
      
      // Get directions from user location to meet location
      if (_meetLocation != null) {
        await _getDirections();
      }
    }
    
    setState(() {
      _isLoading = false;
    });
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
      
      // Add new user marker with custom icon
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
  
  Future<void> _getDirections() async {
    if (_userLocation == null || _meetLocation == null || _apiKey == null) {
      return;
    }
    
    // Prevent multiple simultaneous directions requests
    if (_directionsRequested) {
      return;
    }
    
    _directionsRequested = true;
    
    try {
      // Construct the URL for the Directions API with optimized parameters
      final directionsUrl = Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json?'
        'origin=${_userLocation!.latitude},${_userLocation!.longitude}'
        '&destination=${_meetLocation!.latitude},${_meetLocation!.longitude}'
        '&mode=walking' // Specify walking mode to optimize for campus use
        '&alternatives=false' // Don't request alternative routes to save API quota
        '&key=$_apiKey'
      );
      
      // Make the request with timeout
      final response = await http.get(directionsUrl).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Directions request timed out');
        },
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['status'] == 'OK') {
          // Decode polyline points
          if (data['routes'].isNotEmpty) {
            final points = PolylinePoints()
                .decodePolyline(data['routes'][0]['overview_polyline']['points']);
            
            List<LatLng> polylineCoordinates = [];
            for (var point in points) {
              polylineCoordinates.add(LatLng(point.latitude, point.longitude));
            }
            
            setState(() {
              _polylines.clear(); // Clear existing polylines first
              _polylines.add(
                Polyline(
                  polylineId: const PolylineId('directions'),
                  color: Theme.of(context).primaryColor,
                  points: polylineCoordinates,
                  width: 4,
                ),
              );
              _directionsLoaded = true;
            });
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed to get directions: ${data['status']}')),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to connect to directions service')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error getting directions: $e')),
        );
      }
    } finally {
      _directionsRequested = false; // Reset flag regardless of success/failure
    }
  }
  
  Future<void> _navigateToMeetChat() async {
    if (!mounted) return;

    final authProvider = flutter_provider.Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.uid ?? '';
    final isParticipant = widget.meet.isParticipant(userId);
    final isCreator = widget.meet.isCreator(userId);
    
    // Only allow access to the chat if the user has joined the meet or is the creator
    if (!(isParticipant || isCreator)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Join the meet to access the chat'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      String chatId = widget.meet.chatId;
      
      // Create chat object with current meet participant data
      final currentChat = Chat(
        id: chatId,
        meetId: widget.meet.id,
        meetTitle: widget.meet.title,
        meetType: widget.meet.type,
        participantIds: widget.meet.participantIds,
        lastMessage: '',
        lastMessageTime: DateTime.now(),
        unreadCount: 0,
      );
      
      // Update the persistent storage with current participant information
      try {
        if (ServiceLocator.isInitialized) {
          // Update the chat with current participant data in local storage
          await persistentChatService.updateMeetChatParticipants(chatId, currentChat);
          // Also refresh from server to ensure we have the latest data
          await persistentChatService.refreshChatParticipants(chatId, widget.meet.id);
        }
      } catch (e) {
        print('Warning: Could not update chat participants in storage: $e');
        // Continue anyway - this is just a sync optimization
      }
      
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatDetailScreen(
              chatId: chatId,
              chat: currentChat,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error accessing chat: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  @override
  void dispose() {
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    // Determine color based on meet type
    Color typeColor = Colors.blueGrey;
    switch (widget.meet.type.toLowerCase()) {
      case 'coffee':
        typeColor = Colors.brown;
        break;
      case 'study':
        typeColor = Colors.indigo;
        break;
      case 'meal':
        typeColor = Colors.orange;
        break;
      case 'activity':
        typeColor = Colors.green;
        break;
    }
    
    return Scaffold(
      appBar: ConsistentAppBar(
        title: widget.meet.title,
        backgroundColor: typeColor,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          // Map
          _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : GoogleMap(
              initialCameraPosition: _initialCameraPosition,
              markers: _markers,
              polylines: _polylines,
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
              compassEnabled: false,
              rotateGesturesEnabled: false,
              tiltGesturesEnabled: false,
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
              },
            ),
            
          // Full-width bottom modal to hide Google branding
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Handle bar
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).dividerColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    
                    // Meet information
                    Text(
                      widget.meet.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.meet.location,
                      style: TextStyle(
                        fontSize: 16,
                        color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    // Action buttons row
                    Row(
                      children: [
                        // Recenter button
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              if (_userLocation != null) {
                                final controller = await _controller.future;
                                controller.animateCamera(CameraUpdate.newLatLngZoom(
                                  _userLocation!,
                                  15,
                                ));
                              } else {
                                await _getUserLocation();
                                if (_userLocation != null) {
                                  final controller = await _controller.future;
                                  controller.animateCamera(CameraUpdate.newLatLngZoom(
                                    _userLocation!,
                                    15,
                                  ));
                                  // Trigger directions if we have both locations
                                  if (_meetLocation != null && !_directionsLoaded) {
                                    await _getDirections();
                                  }
                                }
                              }
                            },
                            icon: const Icon(Icons.my_location, size: 20),
                            label: const Text('My Location'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                              foregroundColor: Theme.of(context).primaryColor,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: BorderSide(color: Theme.of(context).primaryColor.withOpacity(0.3)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        
                        // Directions button
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _directionsLoaded 
                              ? () async {
                                  // Zoom to fit both markers in view
                                  if (_userLocation != null && _meetLocation != null) {
                                    final controller = await _controller.future;
                                    
                                    final bounds = LatLngBounds(
                                      southwest: LatLng(
                                        _userLocation!.latitude < _meetLocation!.latitude 
                                            ? _userLocation!.latitude 
                                            : _meetLocation!.latitude,
                                        _userLocation!.longitude < _meetLocation!.longitude 
                                            ? _userLocation!.longitude 
                                            : _meetLocation!.longitude,
                                      ),
                                      northeast: LatLng(
                                        _userLocation!.latitude > _meetLocation!.latitude 
                                            ? _userLocation!.latitude 
                                            : _meetLocation!.latitude,
                                        _userLocation!.longitude > _meetLocation!.longitude 
                                            ? _userLocation!.longitude 
                                            : _meetLocation!.longitude,
                                      ),
                                    );
                                    
                                    controller.animateCamera(CameraUpdate.newLatLngBounds(
                                      bounds,
                                      70,
                                    ));
                                  }
                                } 
                              : _directionsRequested 
                                ? null
                                : () async {
                                    await _getDirections();
                                  },
                            icon: _directionsRequested 
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Icon(
                                  Icons.directions,
                                  size: 20,
                                  color: _directionsLoaded ? Colors.white : typeColor,
                                ),
                            label: Text(_directionsLoaded ? 'View Route' : 'Get Directions'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _directionsLoaded ? Theme.of(context).primaryColor : typeColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        
                        // Chat button
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _navigateToMeetChat(),
                            icon: const Icon(Icons.chat_bubble_outline, size: 20),
                            label: const Text('Chat'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).primaryColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    
                    // Add some bottom padding to ensure full coverage
                    SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}