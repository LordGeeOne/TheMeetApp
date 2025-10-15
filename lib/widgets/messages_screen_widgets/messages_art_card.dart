import 'package:flutter/material.dart';
import '../common/base_art_card.dart';
import 'messages_view_switcher.dart';

class MessagesArtCard extends StatelessWidget {
  final bool isSearchVisible;
  final TextEditingController searchController;
  final String searchQuery;
  final Function(String) onSearch;
  final VoidCallback onClearSearch;
  final String selectedFilter;
  final Function(String) onFilterSelected;
  final TabController tabController;
  final List<String> messageFilters;
  final VoidCallback onToggleSearch;
  final Function(double)? onCollapse;
  final AnimationController? externalCollapseController;
  final int unreadCount;

  const MessagesArtCard({
    super.key,
    required this.isSearchVisible,
    required this.searchController,
    required this.searchQuery,
    required this.onSearch,
    required this.onClearSearch,
    required this.selectedFilter,
    required this.onFilterSelected,
    required this.tabController,
    required this.messageFilters,
    required this.onToggleSearch,
    required this.unreadCount,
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
          color: isSelected
              ? Colors.white.withOpacity(0.2)
              : Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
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
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: messageFilters
            .map((filter) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _buildFilterChip(
                    label: filter,
                    isSelected: selectedFilter == filter,
                    onTap: () => onFilterSelected(filter),
                  ),
                ))
            .toList(),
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
      child: MessagesViewSwitcher(tabController: tabController),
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
      searchHint: 'Search messages...',
      buildFilters: _buildFilters,
      buildViewSwitcher: _buildViewSwitcher,
    );
  }
}
