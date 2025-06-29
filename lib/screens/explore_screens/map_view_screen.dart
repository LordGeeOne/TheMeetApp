import 'package:flutter/material.dart';
import '../../models/meet.dart';

class MapScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.only(top: 200), // Increased padding for art card
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 20),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.map,
                size: 48,
                color: Colors.grey,
              ),
              const SizedBox(height: 16),
              Text(
                meet != null
                    ? 'Single Meet Map View'
                    : 'Explore Map View with ${meets?.length ?? 0} meets',
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
              if (searchQuery.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Search: $searchQuery',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ],
              if (selectedType != null && selectedType != 'All') ...[
                const SizedBox(height: 8),
                Text(
                  'Type: $selectedType',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ],
              if (selectedDate != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Date: ${selectedDate!.day}/${selectedDate!.month}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
