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
  String _selectedType = 'All';
  DateTime? _selectedDate;
  final List<String> _meetTypes = ['All', 'Coffee', 'Study', 'Meal', 'Activity', 'Other'];

  @override
  void initState() {
    super.initState();
    _setupControllers();
    _loadInitialData();
  }

  void _setupControllers() {
    _tabController = TabController(length: 2, vsync: this);
    _artCardCollapseController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _artCardCollapseController.addListener(() {
      if (_artCardCollapseController.value > 0.5 && isSearchVisible) {
        setState(() => isSearchVisible = false);
      }
      widget.onCollapseStateChanged?.call();
    });
  }

  void _loadInitialData() {
    final meetProvider = Provider.of<MeetProvider>(context, listen: false);
    meetProvider.fetchAllMeetsFromDatabase();
    meetProvider.refreshMeets();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _artCardCollapseController.dispose();
    searchController.dispose();
    super.dispose();
  }

  void _handleSearch(String value) {
    setState(() => searchQuery = value);
  }
  
  void _clearSearch() {
    setState(() {
      searchController.clear();
      searchQuery = '';
    });
  }

  void toggleSearchVisibility() {
    setState(() {
      isSearchVisible = !isSearchVisible;
      if (isSearchVisible) {
        _artCardCollapseController.reverse();
      }
    });
  }

  void _handleScroll(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification) {
      // Handle drag scrolling
      if (notification.dragDetails != null) {
        if (notification.dragDetails!.delta.dy < -2) {
          // Scrolling up - collapse
          _artCardCollapseController.animateTo(1.0, 
            duration: const Duration(milliseconds: 200), 
            curve: Curves.easeOut);
        } else if (notification.dragDetails!.delta.dy > 2 && notification.metrics.pixels <= 0) {
          // Scrolling down at top - expand
          _artCardCollapseController.animateTo(0.0, 
            duration: const Duration(milliseconds: 200), 
            curve: Curves.easeOut);
        }
      } else {
        // Handle momentum scrolling
        if (notification.metrics.pixels <= 0 && notification.metrics.outOfRange) {
          // Over-scroll at top - expand
          _artCardCollapseController.animateTo(0.0, 
            duration: const Duration(milliseconds: 200), 
            curve: Curves.easeOut);
        }
      }
    }
  }

  // Public getters for external access
  double get artCardCollapseValue => _artCardCollapseController.value;
  AnimationController get artCardCollapseController => _artCardCollapseController;

  @override
  Widget build(BuildContext context) {
    final meetProvider = Provider.of<MeetProvider>(context);
    final meets = meetProvider.allMeetsFromDatabase;
    final isLoadingAllMeets = meetProvider.isLoadingAllMeets;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            // Main content
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _artCardCollapseController,
                builder: (context, child) => Transform.translate(
                  offset: Offset(0, 80 * (1.0 - _artCardCollapseController.value)),
                  child: Container(
                    color: Colors.white,
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        if (isLoadingAllMeets)
                          const Center(child: CircularProgressIndicator())
                        else
                          NotificationListener<ScrollNotification>(
                            onNotification: (notification) {
                              _handleScroll(notification);
                              return false;
                            },
                            child: ListViewScreen(
                              meets: meets,
                              searchQuery: searchQuery,
                              selectedType: _selectedType,
                              selectedDate: _selectedDate,
                            ),
                          ),
                        MapScreen(
                          meets: meets,
                          searchQuery: searchQuery,
                          selectedType: _selectedType,
                          selectedDate: _selectedDate,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Art card on top
            Positioned(
              top: -120 * _artCardCollapseController.value,
              left: 0,
              right: 0,
              child: ExploreArtCard(
                isSearchVisible: isSearchVisible,
                searchController: searchController,
                searchQuery: searchQuery,
                onSearch: _handleSearch,
                onClearSearch: _clearSearch,
                selectedType: _selectedType,
                selectedDate: _selectedDate,
                onTypeSelected: (selected, type) => setState(() => _selectedType = type),
                onDateSelected: (selected) => setState(() => _selectedDate = selected ? DateTime.now() : null),
                tabController: _tabController,
                meetTypes: _meetTypes,
                onToggleSearch: toggleSearchVisibility,
                externalCollapseController: _artCardCollapseController,
              ),
            ),
          ],
        ),
      ),
    );
  }
}