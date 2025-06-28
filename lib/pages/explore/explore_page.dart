import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import '../../screens/explore_screens/list_view_screen.dart';
import '../../screens/explore_screens/map_view_screen.dart';
import '../../widgets/explore_screen_widgets/explore_art_card.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => ExploreScreenState();
}

class ExploreScreenState extends State<ExploreScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  bool isSearchVisible = false; // Initially hidden

  // Filter options
  String _selectedType = 'All';
  DateTime? _selectedDate;
  
  // List of meet types
  final List<String> _meetTypes = ['All', 'Coffee', 'Study', 'Meal', 'Activity', 'Other'];

  void toggleSearchVisibility() {
    setState(() {
      isSearchVisible = !isSearchVisible;
    });
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    
    // Refresh meet data when the screen loads
    Future.microtask(() {
      final meetProvider = Provider.of<MeetProvider>(context, listen: false);
      meetProvider.refreshMeets();
    });
  }
  
  @override
  void dispose() {
    _tabController.dispose();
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
      child: Scaffold(
        body: Column(
          children: [
            ExploreArtCard(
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
            ),
            Expanded(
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
          ],
        ),
      ),
    );
  }
}