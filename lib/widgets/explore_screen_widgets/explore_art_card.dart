import 'package:flutter/material.dart';
import 'explore_view_switcher.dart';

class ExploreArtCard extends StatefulWidget {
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
  });

  @override
  State<ExploreArtCard> createState() => _ExploreArtCardState();
}

class _ExploreArtCardState extends State<ExploreArtCard> {
  bool _isFiltersExpanded = false;

  String _getFilterText() {
    List<String> activeFilters = [];
    
    if (widget.selectedType != 'All') {
      activeFilters.add(widget.selectedType);
    }
    
    if (widget.selectedDate != null) {
      activeFilters.add('${widget.selectedDate!.day}/${widget.selectedDate!.month}');
    }
    
    if (activeFilters.isEmpty) {
      return 'Filters';
    } else if (activeFilters.length == 1) {
      return activeFilters.first;
    } else {
      return '${activeFilters.length} filters';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
          ),
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(32),
            bottomRight: Radius.circular(32),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 20, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search Bar with Integrated Filters
              if (widget.isSearchVisible)
                Container(
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.3),
                      width: 1,
                    ),
                    color: Colors.white.withOpacity(0.1),
                  ),
                  child: Row(
                    children: [
                      // Search icon
                      Padding(
                        padding: const EdgeInsets.only(left: 16, right: 8),
                        child: Icon(
                          Icons.search,
                          color: Colors.white.withOpacity(0.7),
                          size: 20,
                        ),
                      ),
                      
                      // Search input
                      Expanded(
                        child: TextField(
                          controller: widget.searchController,
                          onChanged: widget.onSearch,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            height: 1.4,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search meets...',
                            hintStyle: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 14,
                              height: 1.4,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                      
                      // Clear button (if search has text)
                      if (widget.searchQuery.isNotEmpty)
                        IconButton(
                          icon: Icon(
                            Icons.clear,
                            color: Colors.white.withOpacity(0.7),
                            size: 18,
                          ),
                          onPressed: widget.onClearSearch,
                          visualDensity: VisualDensity.compact,
                        ),
                      
                      // Vertical divider
                      Container(
                        height: 24,
                        width: 1,
                        color: Colors.white.withOpacity(0.3),
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      
                      // Filter dropdown button
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _isFiltersExpanded = !_isFiltersExpanded;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _getFilterText(),
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.7),
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                _isFiltersExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                                color: Colors.white.withOpacity(0.7),
                                size: 16,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Expanded Filter Options
              if (_isFiltersExpanded) ...[
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(left: 4),
                  child: Row(
                    children: [
                      // Meet Type Filter
                      ...widget.meetTypes.map((type) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(
                            type,
                            style: TextStyle(
                              color: widget.selectedType == type 
                                  ? Colors.white
                                  : Colors.white.withOpacity(0.7),
                              fontSize: 14,
                              fontWeight: widget.selectedType == type 
                                  ? FontWeight.w600 
                                  : FontWeight.w400,
                            ),
                          ),
                          selected: widget.selectedType == type,
                          onSelected: (selected) => widget.onTypeSelected(selected, type),
                          backgroundColor: Colors.transparent,
                          selectedColor: const Color(0xFF667eea),
                          checkmarkColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          side: BorderSide(
                            color: Colors.white.withOpacity(0.3),
                            width: 1,
                          ),
                          surfaceTintColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          visualDensity: VisualDensity.compact,
                          showCheckmark: false,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      )).toList(),

                      // Date Filter
                      FilterChip(
                        label: Text(
                          widget.selectedDate == null 
                              ? 'Date' 
                              : '${widget.selectedDate!.day}/${widget.selectedDate!.month}',
                          style: TextStyle(
                            color: widget.selectedDate != null 
                                ? Colors.white
                                : Colors.white.withOpacity(0.7),
                            fontSize: 14,
                            fontWeight: widget.selectedDate != null 
                                ? FontWeight.w600 
                                : FontWeight.w400,
                          ),
                        ),
                        selected: widget.selectedDate != null,
                        onSelected: widget.onDateSelected,
                        backgroundColor: Colors.transparent,
                        selectedColor: const Color(0xFF667eea),
                        checkmarkColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        side: BorderSide(
                          color: Colors.white.withOpacity(0.3),
                          width: 1,
                        ),
                        surfaceTintColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        visualDensity: VisualDensity.compact,
                        showCheckmark: false,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // View Switcher
              Theme(
                data: Theme.of(context).copyWith(
                  tabBarTheme: const TabBarTheme(
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white70,
                  ),
                ),
                child: ExploreViewSwitcher(tabController: widget.tabController),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
