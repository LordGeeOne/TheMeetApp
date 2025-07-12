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

  // Public getters for external access
  double get artCardCollapseValue => _artCardCollapseController.value;
  AnimationController get artCardCollapseController => _artCardCollapseController;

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
    Future.microtask(() async {
      final meetProvider = Provider.of<MeetProvider>(context, listen: false);
      // Fetch all meets from database for explore page
      await meetProvider.fetchAllMeetsFromDatabase();
      // Also refresh regular meets for other parts of the app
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

  void toggleSearchVisibility() {
    setState(() {
      isSearchVisible = !isSearchVisible;
      if (isSearchVisible) {
        _artCardCollapseController.reverse();
      }
    });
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

  void _handleScroll(DragUpdateDetails details) {
    if (details.delta.dy < -5 && _artCardCollapseController.value < 1.0) {
      _artCardCollapseController.forward();
    } else if (details.delta.dy > 5 && _artCardCollapseController.value > 0.0) {
      _artCardCollapseController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final meetProvider = Provider.of<MeetProvider>(context);
    // Use all meets from database for explore page
    final meets = meetProvider.allMeetsFromDatabase;
    final isLoadingAllMeets = meetProvider.isLoadingAllMeets;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      onPanUpdate: _handleScroll,
      child: Scaffold(
        body: Stack(
          children: [
            // Show loading indicator while fetching all meets
            if (isLoadingAllMeets)
              const Center(
                child: CircularProgressIndicator(),
              )
            else
              Positioned.fill(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    ListViewScreen(
                      meets: meets,
                      searchQuery: searchQuery,
                      selectedType: _selectedType,
                      selectedDate: _selectedDate,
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
            // Show art card only when not loading
            if (!isLoadingAllMeets)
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