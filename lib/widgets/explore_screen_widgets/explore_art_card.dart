import 'package:flutter/material.dart';
import '../common/base_art_card.dart';
import 'explore_view_switcher.dart';

class ExploreArtCard extends StatelessWidget {
  final bool isSearchVisible;
  final TextEditingController searchController;
  final String searchQuery;
  final Function(String) onSearch;
  final VoidCallback onClearSearch;
  final String selectedType;
  final DateTime? selectedDate;
  final Function(bool, String) onTypeSelected;
  final Function(bool) onDateSelected;
  final TabController tabController;
  final List<String> meetTypes;
  final VoidCallback onToggleSearch;
  final Function(double)? onCollapse;
  final AnimationController? externalCollapseController;

  const ExploreArtCard({
    super.key,
    required this.isSearchVisible,
    required this.searchController,
    required this.searchQuery,
    required this.onSearch,
    required this.onClearSearch,
    required this.selectedType,
    required this.selectedDate,
    required this.onTypeSelected,
    required this.onDateSelected,
    required this.tabController,
    required this.meetTypes,
    required this.onToggleSearch,
    this.onCollapse,
    this.externalCollapseController,
  });

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF667eea) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white.withOpacity(0.7),
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Column(
      children: [
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(left: 4),
          child: Row(
            children: [
              ...meetTypes.map((type) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _buildFilterChip(
                  label: type,
                  isSelected: selectedType == type,
                  onTap: () => onTypeSelected(selectedType != type, type),
                ),
              )),
              _buildFilterChip(
                label: selectedDate == null 
                    ? 'Date' 
                    : '${selectedDate!.day}/${selectedDate!.month}',
                isSelected: selectedDate != null,
                onTap: () => onDateSelected(selectedDate == null),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildViewSwitcher() {
    return Theme(
      data: ThemeData(
        tabBarTheme: const TabBarTheme(
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
        ),
      ),
      child: ExploreViewSwitcher(tabController: tabController),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BaseArtCard(
      isSearchVisible: isSearchVisible,
      searchController: searchController,
      searchQuery: searchQuery,
      onSearch: onSearch,
      onClearSearch: onClearSearch,
      onToggleSearch: onToggleSearch,
      onCollapse: onCollapse,
      externalCollapseController: externalCollapseController,
      searchHint: 'Search meets...',
      buildFilters: _buildFilters,
      buildViewSwitcher: _buildViewSwitcher,
    );
  }
}
