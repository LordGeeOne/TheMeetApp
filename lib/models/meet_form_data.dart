import 'package:flutter/material.dart';
import 'dart:io';

class MeetFormData {
  String title;
  String description;
  String location;
  double latitude;
  double longitude;
  int maxParticipants;
  bool isChatEnabled;
  DateTime meetDate;
  TimeOfDay meetTime;
  File? coverImageFile;
  String? uploadError;

  MeetFormData({
    this.title = '',
    this.description = '',
    this.location = '',
    this.latitude = 0.0,
    this.longitude = 0.0,
    this.maxParticipants = 5,
    this.isChatEnabled = true,
    DateTime? meetDate,
    TimeOfDay? meetTime,
    this.coverImageFile,
    this.uploadError,
  }) : meetDate = meetDate ?? DateTime.now(),
       meetTime = meetTime ?? _getInitialTime();

  static TimeOfDay _getInitialTime() {
    final now = DateTime.now();
    return TimeOfDay(
      hour: (now.hour + ((now.minute + 30) ~/ 60)) % 24,
      minute: (now.minute + 30) % 60
    );
  }

  DateTime get meetDateTime {
    return DateTime(
      meetDate.year,
      meetDate.month,
      meetDate.day,
      meetTime.hour,
      meetTime.minute,
    );
  }

  bool isValid() {
    return title.trim().isNotEmpty &&
           description.trim().isNotEmpty &&
           location.trim().isNotEmpty &&
           meetDateTime.isAfter(DateTime.now().add(const Duration(minutes: 15)));
  }

  Map<String, dynamic> toLocationMap() {
    return {
      'address': location,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  Map<String, dynamic> toAdditionalDetails(String meetType) {
    return {
      'imageUrl': coverImageFile == null ? 'default_cover' : '',
      'meetType': meetType,
      'isChatEnabled': isChatEnabled,
    };
  }
}
