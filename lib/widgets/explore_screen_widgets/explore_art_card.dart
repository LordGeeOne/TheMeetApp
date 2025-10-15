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
    this.externalCollapseController,
  });

  Widget _buildFilterChips(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          ...meetTypes.map((type) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.3),
                      width: 1,
                    ),
                    color: selectedType == type
                        ? Colors.white.withOpacity(0.2)
                        : Colors.white.withOpacity(0.1),
                  ),
                  child: InkWell(
                    onTap: () => onTypeSelected(true, type),
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      child: Text(
                        type,
                        style: TextStyle(
                          color: selectedType == type
                              ? Colors.white
                              : Colors.white.withOpacity(0.7),
                          fontSize: 14,
                          fontWeight: selectedType == type
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ),
              )),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 1,
              ),
              color: selectedDate != null
                  ? Colors.white.withOpacity(0.2)
                  : Colors.white.withOpacity(0.1),
            ),
            child: InkWell(
              onTap: () => onDateSelected(selectedDate == null),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Text(
                  selectedDate == null
                      ? 'Date'
                      : '${selectedDate!.day}/${selectedDate!.month}',
                  style: TextStyle(
                    color: selectedDate != null
                        ? Colors.white
                        : Colors.white.withOpacity(0.7),
                    fontSize: 14,
                    fontWeight: selectedDate != null
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildViewSwitcher() {
    return Theme(
      data: ThemeData(
        tabBarTheme: const TabBarThemeData(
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
      externalCollapseController: externalCollapseController,
      searchHint: 'Search meets...',
      buildFilters: () => _buildFilterChips(context),
      buildViewSwitcher: _buildViewSwitcher,
    );
  }
}
