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
  final VoidCallback onToggleSearch;
  final Function(double)? onCollapse; // Callback for collapse state (0.0 = expanded, 1.0 = collapsed)
  final AnimationController? externalCollapseController; // External animation controller
  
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

  @override
  State<ExploreArtCard> createState() => _ExploreArtCardState();
}

class _ExploreArtCardState extends State<ExploreArtCard> with TickerProviderStateMixin {
  bool _isFiltersExpanded = false;
  late AnimationController _collapseController;
  late Animation<double> _collapseAnimation;
  double _collapseValue = 0.0; // 0.0 = expanded, 1.0 = collapsed

  @override
  void initState() {
    super.initState();
    
    // Use external controller if provided, otherwise create our own
    _collapseController = widget.externalCollapseController ?? AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _collapseAnimation = CurvedAnimation(
      parent: _collapseController,
      curve: Curves.easeInOut,
    );
    
    _collapseAnimation.addListener(() {
      setState(() {
        _collapseValue = _collapseAnimation.value;
      });
      widget.onCollapse?.call(_collapseValue);
    });
  }

  @override
  void dispose() {
    // Only dispose if we created the controller ourselves
    if (widget.externalCollapseController == null) {
      _collapseController.dispose();
    }
    super.dispose();
  }

  String _getFilterText() {
    final activeFilters = <String>[];
    
    if (widget.selectedType != 'All') {
      activeFilters.add(widget.selectedType);
    }
    
    if (widget.selectedDate != null) {
      activeFilters.add('${widget.selectedDate!.day}/${widget.selectedDate!.month}');
    }
    
    return switch (activeFilters.length) {
      0 => 'Filters',
      1 => activeFilters.first,
      _ => '${activeFilters.length} filters',
    };
  }

  // Helper method to build the search bar
  Widget _buildSearchBar() {
    return Container(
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
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                filled: false, // Ensure no background fill
                fillColor: Colors.transparent, // Make background transparent
              ),
            ),
          ),
          
          // Clear button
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
            onTap: () => setState(() => _isFiltersExpanded = !_isFiltersExpanded),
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
    );
  }

  // Helper method to build expanded filters
  Widget _buildExpandedFilters() {
    return Column(
      children: [
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(left: 4),
          child: Row(
            children: [
              // Meet Type Filters
              ...widget.meetTypes.map((type) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _buildFilterChip(
                  label: type,
                  isSelected: widget.selectedType == type,
                  onTap: () => widget.onTypeSelected(widget.selectedType != type, type),
                ),
              )),

              // Date Filter
              _buildFilterChip(
                label: widget.selectedDate == null 
                    ? 'Date' 
                    : '${widget.selectedDate!.day}/${widget.selectedDate!.month}',
                isSelected: widget.selectedDate != null,
                onTap: () => widget.onDateSelected(widget.selectedDate == null),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Helper method to build individual filter chips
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

  // Helper method to build view switcher
  Widget _buildViewSwitcher() {
    // Reduce spacing more when search is not visible
    double topSpacing = widget.isSearchVisible 
        ? 16 * (1 - _collapseValue * 0.5)  // Normal spacing when search is visible
        : 2 * (1 - _collapseValue * 0.7);  // Much less spacing when search is collapsed
    
    return Column(
      children: [
        SizedBox(height: topSpacing),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF667eea), Color(0xFF764ba2)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32 * (1 - _collapseValue)),
          bottomRight: Radius.circular(32 * (1 - _collapseValue)),
        ),
      ),
      child: AnimatedOpacity(
        opacity: 1.0 - (_collapseValue * 0.95),
        duration: const Duration(milliseconds: 300),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            12, 
            20 * (1 - _collapseValue * 0.8),
            12, 
            8 * (1 - _collapseValue * 0.9)
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.isSearchVisible && _collapseValue < 0.8) 
                _buildSearchBar(),
              
              if (_isFiltersExpanded && _collapseValue < 0.6) 
                _buildExpandedFilters(),
              
              if (_collapseValue < 0.5) 
                _buildViewSwitcher(),
            ],
          ),
        ),
      ),
    );
  }
}
