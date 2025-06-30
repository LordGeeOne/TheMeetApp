import 'package:flutter/material.dart';
import 'package:the_meet_app/models/location_prediction.dart';
import 'package:the_meet_app/models/location_prediction_list.dart';

class LocationPickerField extends StatelessWidget {
  final TextEditingController controller;
  final LocationPredictionList predictions;
  final bool isLoading;
  final Function(String) onChanged;
  final Function(LocationPrediction) onLocationSelected;
  final VoidCallback onGetCurrentLocation;
  final bool isGettingCurrentLocation;
  final Color? accentColor;

  const LocationPickerField({
    super.key,
    required this.controller,
    required this.predictions,
    required this.isLoading,
    required this.onChanged,
    required this.onLocationSelected,
    required this.onGetCurrentLocation,
    required this.isGettingCurrentLocation,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveAccentColor = accentColor ?? Theme.of(context).primaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: controller,
          decoration: InputDecoration(
            labelText: 'Location',
            hintText: 'Enter location',
            filled: true,
            fillColor: Colors.grey.shade50,
            errorStyle: const TextStyle(height: 0),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: effectiveAccentColor),
            ),
            prefixIcon: Icon(Icons.location_on, color: effectiveAccentColor),
            suffixIcon: IconButton(
              icon: Icon(
                Icons.my_location,
                color: isGettingCurrentLocation 
                    ? effectiveAccentColor 
                    : effectiveAccentColor.withOpacity(0.5),
              ),
              onPressed: onGetCurrentLocation,
            ),
          ),
          onChanged: onChanged,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter a location';
            }
            return null;
          },
        ),
        if (isLoading)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(effectiveAccentColor),
              ),
            ),
          ),
        if (predictions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.grey.shade300,
              ),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: predictions.length,
              itemBuilder: (context, index) {
                final prediction = predictions[index];
                return ListTile(
                  visualDensity: VisualDensity.compact,
                  leading: Icon(
                    Icons.location_on_outlined,
                    color: effectiveAccentColor.withOpacity(0.7),
                    size: 20,
                  ),
                  title: Text(
                    prediction.description,
                    style: const TextStyle(fontSize: 14),
                  ),
                  onTap: () => onLocationSelected(prediction),
                );
              },
            ),
          ),
      ],
    );
  }
}
