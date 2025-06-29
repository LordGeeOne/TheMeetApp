import 'package:flutter/material.dart';
import 'messages_view_switcher.dart';

class MessagesArtCard extends StatefulWidget {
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
  final Function(double)? onCollapse; // Callback for collapse state (0.0 = expanded, 1.0 = collapsed)
  final AnimationController? externalCollapseController; // External animation controller
  final int unreadCount; // Count of unread messages
  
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
    this.onCollapse,
    this.externalCollapseController,
    required this.unreadCount,
  });

  @override
  State<MessagesArtCard> createState() => _MessagesArtCardState();
}

class _MessagesArtCardState extends State<MessagesArtCard> with TickerProviderStateMixin {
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
    return widget.selectedFilter == 'All' ? 'Filters' : widget.selectedFilter;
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
                hintText: 'Search messages...',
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
              // Message filters
              ...widget.messageFilters.map((filter) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _buildFilterChip(
                  label: filter,
                  isSelected: widget.selectedFilter == filter,
                  onTap: () => widget.onFilterSelected(filter),
                ),
              )),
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
    // Match exact spacing from explore card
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
          child: MessagesViewSwitcher(tabController: widget.tabController),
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
          colors: [Color(0xFF667eea), Color(0xFF764ba2)], // Match explore card gradient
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
            20 * (1 - _collapseValue * 0.8), // Match explore card padding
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
