import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:the_meet_app/models/location_prediction.dart';
import 'package:the_meet_app/models/location_prediction_list.dart';

class MapService {
  String? _apiKey;
  
  Future<void> _loadApiKey() async {
    try {
      _apiKey = await const MethodChannel('com.themeetapp/google_maps')
          .invokeMethod<String>('getGoogleMapsApiKey');
    } catch (e) {
      _apiKey = 'AIzaSyAQ17kkP9aDARg3KumcY7teBGK3EB_AVnY';
    }
  }

  Future<LocationPredictionList> getLocationPredictions(String input) async {
    if (input.length < 3) {
      return const LocationPredictionList([]);
    }
    
    if (_apiKey == null) {
      await _loadApiKey();
    }
    
    try {
      final response = await http.get(Uri.parse(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json'
        '?input=$input&key=$_apiKey&types=establishment|geocode'
      ));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          final predictions = (data['predictions'] as List)
              .map((p) => LocationPrediction(
                    p['place_id'] as String,
                    p['description'] as String,
                  ))
              .toList();
          return LocationPredictionList(predictions);
        }
      }
    } catch (e) {
      print('Error getting predictions: $e');
    }
    return const LocationPredictionList([]);
  }

  Future<Map<String, dynamic>> getCurrentLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition();
      
      if (_apiKey == null) {
        await _loadApiKey();
      }
      
      final response = await http.get(Uri.parse(
        'https://maps.googleapis.com/maps/api/geocode/json'
        '?latlng=${position.latitude},${position.longitude}'
        '&key=$_apiKey'
      ));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          return {
            'address': data['results'][0]['formatted_address'] as String,
            'latitude': position.latitude,
            'longitude': position.longitude,
          };
        }
      }
      throw Exception('Failed to get location details');
    } catch (e) {
      print('Error getting location: $e');
      throw Exception('Failed to get current location');
    }
  }

  Future<Map<String, dynamic>> getPlaceCoordinates(String placeId) async {
    if (_apiKey == null) {
      await _loadApiKey();
    }
    
    try {
      final response = await http.get(Uri.parse(
        'https://maps.googleapis.com/maps/api/place/details/json'
        '?place_id=$placeId&key=$_apiKey&fields=geometry'
      ));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          final location = data['result']['geometry']['location'];
          return {
            'latitude': location['lat'],
            'longitude': location['lng'],
          };
        }
      }
      throw Exception('Failed to get place coordinates');
    } catch (e) {
      print('Error getting place coordinates: $e');
      throw Exception('Failed to get place coordinates');
    }
  }
}
