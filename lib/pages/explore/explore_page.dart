import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import '../../screens/explore_screens/list_view_screen.dart';
import '../../screens/explore_screens/map_view_screen.dart';
import '../../widgets/explore_screen_widgets/explore_art_card.dart';

class ExploreScreen extends StatefulWidget {
  final VoidCallback? onCollapseStateChanged;
  
  const ExploreScreen({super.key, this.onCollapseStateChanged});

  @override
  State<ExploreScreen> createState() => ExploreScreenState();
}

class ExploreScreenState extends State<ExploreScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _artCardCollapseController;
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  bool isSearchVisible = false;
  double _artCardCollapseValue = 0.0; // 0.0 = expanded, 1.0 = collapsed

  // Filter options
  String _selectedType = 'All';
  DateTime? _selectedDate;
  
  // List of meet types
  final List<String> _meetTypes = ['All', 'Coffee', 'Study', 'Meal', 'Activity', 'Other'];

  void toggleSearchVisibility() {
    setState(() {
      isSearchVisible = !isSearchVisible;
      if (isSearchVisible) {
        _artCardCollapseController.reverse(); // Expand the card
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _artCardCollapseController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _artCardCollapseController.addListener(() {
      setState(() {
        _artCardCollapseValue = _artCardCollapseController.value;
      });
      
      // If card is significantly collapsed, hide search
      if (_artCardCollapseValue > 0.5 && isSearchVisible) {
        isSearchVisible = false;
      }
      
      // Notify parent about collapse state change
      widget.onCollapseStateChanged?.call();
    });
    
    // Refresh meet data when the screen loads
    Future.microtask(() {
      final meetProvider = Provider.of<MeetProvider>(context, listen: false);
      meetProvider.refreshMeets();
    });
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    _artCardCollapseController.dispose();
    searchController.dispose();
    super.dispose();
  }

  void handleSearch(String value) {
    setState(() {
      searchQuery = value;
    });
  }
  
  void clearSearch() {
    setState(() {
      searchController.clear();
      searchQuery = '';
    });
  }

  // Public getters for external access
  double get artCardCollapseValue => _artCardCollapseValue;
  AnimationController get artCardCollapseController => _artCardCollapseController;

  @override
  Widget build(BuildContext context) {
    final meetProvider = Provider.of<MeetProvider>(context);
    
    // Combine upcoming and nearby meets, remove duplicates
    final allMeets = [
      ...meetProvider.upcomingMeets,
      ...meetProvider.nearbyMeets
    ];
    final uniqueMeets = {
      for (var m in allMeets) m.id: m
    }.values.toList();

    return GestureDetector(
      onTap: () {
        // Unfocus search field when tapping outside
        FocusScope.of(context).unfocus();
      },
      onPanUpdate: (details) {
        // Handle swipe gestures on the entire screen
        if (details.delta.dy < -5) { // Swiping up - collapse
          if (_artCardCollapseValue < 1.0) {
            _artCardCollapseController.forward();
          }
        } else if (details.delta.dy > 5) { // Swiping down - expand
          if (_artCardCollapseValue > 0.0) {
            _artCardCollapseController.reverse();
          }
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            // Tab views that can scroll under the art card
            Positioned.fill(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // List View
                  ListViewScreen(
                    meets: uniqueMeets,
                    searchQuery: searchQuery,
                    selectedType: _selectedType,
                    selectedDate: _selectedDate,
                  ),
                  // Map View
                  MapScreen(
                    meets: uniqueMeets,
                    searchQuery: searchQuery,
                    selectedType: _selectedType,
                    selectedDate: _selectedDate,
                  ),
                ],
              ),
            ),
            // Fixed art card at the top
            Positioned(
              top: -120 * _artCardCollapseValue, // Move up when collapsed
              left: 0,
              right: 0,
              child: ExploreArtCard(
                isSearchVisible: isSearchVisible,
                searchController: searchController,
                searchQuery: searchQuery,
                onSearch: handleSearch,
                onClearSearch: clearSearch,
                selectedType: _selectedType,
                selectedDate: _selectedDate,
                onTypeSelected: (selected, type) {
                  setState(() {
                    _selectedType = type;
                  });
                },
                onDateSelected: (selected) {
                  setState(() {
                    _selectedDate = selected ? DateTime.now() : null;
                  });
                },
                tabController: _tabController,
                meetTypes: _meetTypes,
                onToggleSearch: toggleSearchVisibility,
                externalCollapseController: _artCardCollapseController,
                onCollapse: (value) {
                  // Handle collapse callback if needed
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}