import 'package:flutter/foundation.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/config_provider.dart';
import 'package:the_meet_app/services/meet_service.dart';
import 'package:geolocator/geolocator.dart';

class MeetProvider with ChangeNotifier {
  final MeetService _meetService;
  List<Meet> _upcomingMeets = [];
  List<Meet> _nearbyMeets = [];
  List<Meet> _meetsByType = [];
  Meet? _selectedMeet;
  bool _isLoading = false;
  String _currentMeetType = '';
  
  // User location for nearby calculations
  double _userLatitude = 37.7749;  // Default to San Francisco
  double _userLongitude = -122.4194;
  
  MeetProvider({required ConfigProvider configProvider})
      : _meetService = MeetService(configProvider) {
    _getUserLocation();
    refreshMeets();
  }
  
  // Getters
  List<Meet> get upcomingMeets => _upcomingMeets;
  List<Meet> get nearbyMeets => _nearbyMeets;
  List<Meet> get meetsByType => _meetsByType;
  Meet? get selectedMeet => _selectedMeet;
  bool get isLoading => _isLoading;
  String get currentMeetType => _currentMeetType;
  
  // Refresh all meet data
  Future<void> refreshMeets() async {
    _isLoading = true;
    notifyListeners();
    
    await Future.wait([
      _loadUpcomingMeets(),
      _loadNearbyMeets(),
    ]);
    
    _isLoading = false;
    notifyListeners();
  }
  
  // Load upcoming meets
  Future<void> _loadUpcomingMeets() async {
    try {
      _upcomingMeets = await _meetService.getUpcomingMeets();
      notifyListeners();
    } catch (e) {
      print('Error loading upcoming meets: $e');
    }
  }
  
  // Load nearby meets based on user location
  Future<void> _loadNearbyMeets() async {
    try {
      _nearbyMeets = await _meetService.getNearbyMeets(_userLatitude, _userLongitude);
      notifyListeners();
    } catch (e) {
      print('Error loading nearby meets: $e');
    }
  }
  
  // Load meets by type
  Future<void> loadMeetsByType(String type) async {
    _isLoading = true;
    _currentMeetType = type;
    notifyListeners();
    
    try {
      _meetsByType = await _meetService.getMeetsByType(type);
    } catch (e) {
      print('Error loading meets by type: $e');
      _meetsByType = [];
    }
    
    _isLoading = false;
    notifyListeners();
  }
  
  // Get meet details
  Future<void> getMeetDetails(String meetId) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _selectedMeet = await _meetService.getMeetById(meetId);
    } catch (e) {
      print('Error getting meet details: $e');
    }
    
    _isLoading = false;
    notifyListeners();
  }
  
  // Create a new meet
  Future<String?> createMeet(Meet meet) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final meetId = await _meetService.createMeet(meet);
      
      if (meetId != null) {
        // Add this meet to our list if successful
        await refreshMeets();
      }
      
      _isLoading = false;
      notifyListeners();
      return meetId;
    } catch (e) {
      print('Error creating meet: $e');
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }
  
  // Join a meet
  Future<bool> joinMeet(String meetId, String userId) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final success = await _meetService.joinMeet(meetId, userId);
      
      if (success) {
        // Refresh data if successful
        await refreshMeets();
        
        // Update selected meet if we're viewing it
        if (_selectedMeet?.id == meetId) {
          await getMeetDetails(meetId);
        }
      }
      
      _isLoading = false;
      notifyListeners();
      return success;
    } catch (e) {
      print('Error joining meet: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
  
  // Leave a meet
  Future<bool> leaveMeet(String meetId, String userId) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final success = await _meetService.leaveMeet(meetId, userId);
      
      if (success) {
        // Refresh data if successful
        await refreshMeets();
        
        // Update selected meet if we're viewing it
        if (_selectedMeet?.id == meetId) {
          await getMeetDetails(meetId);
        }
      }
      
      _isLoading = false;
      notifyListeners();
      return success;
    } catch (e) {
      print('Error leaving meet: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
  
  // Delete a meet
  Future<bool> deleteMeet(String meetId) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final success = await _meetService.deleteMeet(meetId);
      
      if (success) {
        // Clear selected meet if it was deleted
        if (_selectedMeet?.id == meetId) {
          _selectedMeet = null;
        }
        
        // Refresh data if successful
        await refreshMeets();
      }
      
      _isLoading = false;
      notifyListeners();
      return success;
    } catch (e) {
      print('Error deleting meet: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
  
  // Get user location for nearby meets
  Future<void> _getUserLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // Location services are disabled, use default location
        return;
      }
      
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          // Permissions are denied, use default location
          return;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        // Permissions are permanently denied, use default location
        return;
      }
      
      // Get the current position
      Position position = await Geolocator.getCurrentPosition();
      _userLatitude = position.latitude;
      _userLongitude = position.longitude;
      
      // Refresh nearby meets with new location
      _loadNearbyMeets();
    } catch (e) {
      print('Error getting user location: $e');
    }
  }
}