import 'package:geolocator/geolocator.dart';

class CampusLocationService {
  // SPU Campus boundaries (approximate)
  static const double _campusLatMin = -26.1150;  
  static const double _campusLatMax = -26.1020;  
  static const double _campusLonMin = 28.0520;   
  static const double _campusLonMax = 28.0620;   
  
  // Campus locations for SafeWalk
  static const List<String> campusLocations = [
    // Residences
    'Kopano Residence',
    'Ametis Residence', 
    'Ithemba Residence',
    'Ubuntu Residence',
    'YCrescent Residence',
    'South Point Residence',
    'Student Village',
    // Main campus areas
    'South Campus Main Gate',
    'North Campus Main Gate', 
    'Central Campus',
    'Library',
    'Student Centre',
    'Sport Centre',
    'Rathaga',
    'Mhudi Precinct',
    'Medical School',
    'Science Building',
    'Engineering Building',
    'Art Centre',
    'Commerce Building',
    'Law Building',
    // Off-campus nearby locations
    'Campus Square Mall',
    'Melville',
    'Auckland Park',
    'Bus Station',
    'Train Station',
  ];

  // Location coordinates for campus locations
  static const Map<String, Map<String, double>> locationCoordinates = {
    'South Campus Main Gate': {'lat': -26.1086, 'lng': 28.0567},
    'North Campus Main Gate': {'lat': -26.1045, 'lng': 28.0580},
    'Library': {'lat': -26.1070, 'lng': 28.0575},
    'Student Centre': {'lat': -26.1065, 'lng': 28.0570},
    'Sport Centre': {'lat': -26.1090, 'lng': 28.0590},
    'Medical School': {'lat': -26.1100, 'lng': 28.0560},
    'Science Building': {'lat': -26.1060, 'lng': 28.0585},
    'Engineering Building': {'lat': -26.1055, 'lng': 28.0580},
    // Add more coordinates as needed
  };

  /// Check if coordinates are within campus boundaries
  static bool isWithinCampus(double latitude, double longitude) {
    return latitude >= _campusLatMin &&
           latitude <= _campusLatMax &&
           longitude >= _campusLonMin &&
           longitude <= _campusLonMax;
  }

  /// Get coordinates for a campus location
  static Map<String, double>? getLocationCoordinates(String locationName) {
    return locationCoordinates[locationName];
  }

  /// Calculate estimated walking time between two campus locations (in minutes)
  static int getEstimatedWalkingTime(String startLocation, String endLocation) {
    final startCoords = getLocationCoordinates(startLocation);
    final endCoords = getLocationCoordinates(endLocation);
    
    if (startCoords == null || endCoords == null) {
      return 15; // Default 15 minutes if coordinates not found
    }
    
    // Calculate distance using Haversine formula
    final distance = Geolocator.distanceBetween(
      startCoords['lat']!,
      startCoords['lng']!,
      endCoords['lat']!,
      endCoords['lng']!,
    );
    
    // Assume average walking speed of 5 km/h = 1.39 m/s
    // Add some buffer time for campus navigation
    final walkingTimeSeconds = (distance / 1.39) * 1.2; // 20% buffer
    return (walkingTimeSeconds / 60).ceil().clamp(5, 30); // Min 5, max 30 minutes
  }

  /// Get safe walking route suggestions
  static List<String> getSafeWalkingRoute(String startLocation, String endLocation) {
    // This would integrate with campus security's preferred routes
    // For now, return basic suggestions
    return [
      'Use well-lit pathways',
      'Stay on main campus roads',
      'Avoid shortcuts through isolated areas',
      'Walk in groups when possible',
    ];
  }

  /// Check if location is a high-security area
  static bool isHighSecurityArea(String locationName) {
    const highSecurityAreas = [
      'Medical School',
      'Science Building',
      'Engineering Building',
      'Library',
    ];
    return highSecurityAreas.contains(locationName);
  }

  /// Get security contact for specific area
  static String getSecurityContact(String locationName) {
    if (isHighSecurityArea(locationName)) {
      return '0800-SAFETY (0800-723389)';
    }
    return '0800-SAFETY (0800-723389)'; // General campus security
  }

  /// Validate SafeWalk route for safety
  static Map<String, dynamic> validateSafeWalkRoute(
    String startLocation, 
    String endLocation,
    DateTime scheduledTime,
  ) {
    final validation = <String, dynamic>{
      'isValid': true,
      'warnings': <String>[],
      'recommendations': <String>[],
      'estimatedDuration': getEstimatedWalkingTime(startLocation, endLocation),
    };

    // Check time of day
    final hour = scheduledTime.hour;
    if (hour < 6 || hour > 22) {
      validation['warnings'].add('Walking during late/early hours - extra security recommended');
    }

    // Check if route involves high-security areas
    if (isHighSecurityArea(startLocation) || isHighSecurityArea(endLocation)) {
      validation['recommendations'].add('High-security area - ID card required');
    }

    // Check distance
    final duration = validation['estimatedDuration'] as int;
    if (duration > 20) {
      validation['warnings'].add('Long walking distance - consider alternative transport');
    }

    return validation;
  }

  /// Get nearby emergency points
  static List<String> getNearbyEmergencyPoints(String locationName) {
    // This would be integrated with actual campus emergency infrastructure
    return [
      'Emergency Call Box - ${locationName}',
      'Security Patrol Point',
      'Campus Health Centre',
      'Main Security Office',
    ];
  }
}
