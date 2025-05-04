import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/providers/user_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart'; // Add theme provider import
import 'package:intl/intl.dart';
import '../screens/map_screen.dart';
import '../screens/meet_detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  
  // Helper function for time remaining calculation
  String _getTimeRemaining(DateTime meetTime) {
    final now = DateTime.now();
    final difference = meetTime.difference(now);
    
    // If the meet has already started
    if (difference.isNegative) {
      return 'Started';
    }
    
    // If more than a day remains
    if (difference.inDays > 0) {
      return '${difference.inDays}d';
    }
    
    // If more than an hour remains
    if (difference.inHours > 0) {
      if (difference.inHours == 1) {
        // About an hour remaining
        return 'about 1h';
      }
      return '${difference.inHours}h';
    }
    
    // If more than a minute remains
    if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    }
    
    // Less than a minute remains
    return 'Now';
  }
  
  // Filter options
  String _selectedType = 'All';
  DateTime? _selectedDate;
  
  // List of meet types
  final List<String> _meetTypes = ['All', 'Coffee', 'Study', 'Meal', 'Activity', 'Other'];
  
  // Whether to show filter panel
  bool _showFilterPanel = false;
  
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
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final meetProvider = Provider.of<MeetProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context); // Add theme provider
    final userId = authProvider.user?.uid ?? '';
    
    // Show loading indicator if data is still loading
    if (meetProvider.isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    // Combine upcoming and nearby meets, remove duplicates, and filter
    final allMeets = [
      ...meetProvider.upcomingMeets,
      ...meetProvider.nearbyMeets
    ];
    final uniqueMeets = {
      for (var m in allMeets) m.id: m
    }.values.toList();
    // Filter meets based on search query and filters
    final List<Meet> filteredMeets = uniqueMeets
        .where((meet) {
          if (_searchQuery.isNotEmpty) {
            return meet.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                meet.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                meet.location.toLowerCase().contains(_searchQuery.toLowerCase());
          }
          return true;
        })
        .where((meet) {
          if (_selectedType != 'All') {
            return meet.type == _selectedType;
          }
          return true;
        })
        .where((meet) {
          if (_selectedDate != null) {
            return meet.time.year == _selectedDate!.year &&
                meet.time.month == _selectedDate!.month &&
                meet.time.day == _selectedDate!.day;
          }
          return true;
        })
        .toList();
    
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'The MeetApp',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: false,
        toolbarHeight: 48, // Smaller height for the header
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).colorScheme.surface,
                Theme.of(context).colorScheme.surface.withOpacity(0.85),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Theme.of(context).colorScheme.secondary,
          tabs: const [
            Tab(text: 'List View'),
            Tab(text: 'Map View'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search and filter bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                // Search bar
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search for meets...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_searchQuery.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                                _searchQuery = '';
                              });
                            },
                          ),
                        IconButton(
                          icon: Icon(
                            Icons.filter_list,
                            color: _showFilterPanel
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                          onPressed: () {
                            setState(() {
                              _showFilterPanel = !_showFilterPanel;
                            });
                          },
                        ),
                      ],
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    filled: true,
                    fillColor: themeProvider.searchBarColor, // Use theme-specific color
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
                
                // Filter options
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: _showFilterPanel ? 140 : 0,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        
                        // Types filter
                        const Text(
                          'Meet Type',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 40,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: _meetTypes.length,
                            itemBuilder: (context, index) {
                              final type = _meetTypes[index];
                              final isSelected = type == _selectedType;
                              
                              // Color based on type
                              Color typeColor = Colors.blueGrey;
                              if (type == 'Coffee') typeColor = Colors.brown;
                              if (type == 'Study') typeColor = Colors.indigo;
                              if (type == 'Meal') typeColor = Colors.orange;
                              if (type == 'Activity') typeColor = Colors.green;
                              
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: FilterChip(
                                  label: Text(type),
                                  selected: isSelected,
                                  onSelected: (selected) {
                                    setState(() {
                                      _selectedType = selected ? type : 'All';
                                    });
                                  },
                                  backgroundColor: themeProvider.filterChipBackgroundColor, // Use theme-specific color
                                  checkmarkColor: isSelected
                                      ? (type == 'All' ? Colors.blue : typeColor)
                                      : null,
                                  selectedColor: type == 'All'
                                      ? Colors.blue.withOpacity(0.2)
                                      : typeColor.withOpacity(0.2),
                                  labelStyle: TextStyle(
                                    color: isSelected
                                        ? (type == 'All' ? Colors.blue : typeColor)
                                        : Theme.of(context).brightness == Brightness.light ? Colors.black87 : Colors.white, // Adjust text color based on theme brightness
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Date filter
                        Row(
                          children: [
                            // Date filter
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Date',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  InkWell(
                                    onTap: () async {
                                      final DateTime? picked = await showDatePicker(
                                        context: context,
                                        initialDate: _selectedDate ?? DateTime.now(),
                                        firstDate: DateTime.now(),
                                        lastDate: DateTime.now().add(const Duration(days: 90)),
                                      );
                                      if (picked != null && picked != _selectedDate) {
                                        setState(() {
                                          _selectedDate = picked;
                                        });
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: themeProvider.filterChipBackgroundColor, // Use theme-specific color
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              _selectedDate == null
                                                  ? 'Any Date'
                                                  : DateFormat('MMM d, yyyy').format(_selectedDate!),
                                              style: TextStyle(
                                                color: _selectedDate == null
                                                    ? Colors.grey[400]
                                                    : Colors.white,
                                              ),
                                            ),
                                          ),
                                          Icon(
                                            Icons.calendar_today,
                                            color: _selectedDate == null
                                                ? Colors.grey[400]
                                                : Theme.of(context).colorScheme.primary,
                                            size: 16,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Results
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await meetProvider.refreshMeets();
              },
              child: TabBarView(
                controller: _tabController,
                children: [
                  // List view
                  _buildListView(filteredMeets, userId),
                  
                  // Map view
                  filteredMeets.isNotEmpty
                    ? MapScreen(meet: filteredMeets.first)
                    : const Center(child: Text('No meets to show on map')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildListView(List<Meet> filteredMeets, String userId) {
    if (filteredMeets.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey[600]),
            const SizedBox(height: 16),
            const Text(
              'No meets found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your search or filters',
              style: TextStyle(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredMeets.length,
      itemBuilder: (context, index) {
        final meet = filteredMeets[index];
        return _buildMeetCard(meet, userId);
      },
    );
  }
  
  Widget _buildMeetCard(Meet meet, String userId) {
    // Determine icon and color based on meet type
    IconData typeIcon = Icons.group;
    Color typeColor = Colors.blueGrey;
    
    switch (meet.type.toLowerCase()) {
      case 'coffee':
        typeIcon = Icons.coffee;
        typeColor = Colors.brown;
        break;
      case 'study':
        typeIcon = Icons.school;
        typeColor = Colors.indigo;
        break;
      case 'meal':
        typeIcon = Icons.restaurant;
        typeColor = Colors.orange;
        break;
      case 'activity':
        typeIcon = Icons.sports_basketball;
        typeColor = Colors.green;
        break;
    }
    
    // Check if the user is already a participant
    final bool isParticipant = meet.isParticipant(userId);
    
    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MeetDetailScreen(meetId: meet.id),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover Image with Gradient Overlay and Type Badge
            Stack(
              children: [
                // Cover Image
                SizedBox(
                  height: 160,
                  width: double.infinity,
                  child: meet.isDefaultImage
                    ? Image.asset(
                        meet.displayImageUrl,
                        fit: BoxFit.cover,
                      )
                    : Image.network(
                        meet.displayImageUrl,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            color: typeColor.withOpacity(0.2),
                            child: Center(
                              child: CircularProgressIndicator(
                                value: loadingProgress.expectedTotalBytes != null
                                    ? loadingProgress.cumulativeBytesLoaded / 
                                      loadingProgress.expectedTotalBytes!
                                    : null,
                                color: typeColor,
                              ),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: typeColor.withOpacity(0.2),
                            child: Center(
                              child: Icon(
                                Icons.broken_image,
                                size: 48,
                                color: typeColor,
                              ),
                            ),
                          );
                        },
                      ),
                ),
                
                // Gradient overlay for better text readability
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.7),
                        ],
                        stops: const [0.6, 1.0],
                      ),
                    ),
                  ),
                ),
                
                // Type badge
                Positioned(
                  top: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: typeColor.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          typeIcon,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          meet.type,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                // Time remaining badge
                Positioned(
                  bottom: 48,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.access_time,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _getTimeRemaining(meet.time),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                // Title and host info on the image
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meet.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Hosted by ${meet.creatorName}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Capacity indicator
                Positioned(
                  top: 16,
                  left: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.people,
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${meet.participantIds.length}/${meet.maxParticipants}',
                          style: TextStyle(
                            fontSize: 12,
                            color: meet.participantIds.length >= meet.maxParticipants
                                ? Colors.red
                                : Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            
            // Content area
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Location and time info
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Icon(Icons.location_on, size: 16, color: Colors.grey[400]),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                meet.location,
                                style: TextStyle(color: Colors.grey[400], fontSize: 14),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.access_time, size: 16, color: Colors.grey[400]),
                      const SizedBox(width: 4),
                      Text(
                        DateFormat('E, MMM d · h:mm a').format(meet.time),
                        style: TextStyle(color: Colors.grey[400], fontSize: 14),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Description
                  Text(
                    meet.description,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.3,
                      color: Colors.grey[300],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Action buttons
                  Row(
                    children: [
                      // View Details button
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MeetDetailScreen(meetId: meet.id),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: Colors.grey[800],
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'View Details',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Join button
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isParticipant || meet.participantIds.length >= meet.maxParticipants
                              ? null // Disable if user is already a participant or meet is full
                              : () {
                                  // Here you would implement the join functionality
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => MeetDetailScreen(meetId: meet.id),
                                    ),
                                  );
                                },
                          style: ElevatedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: typeColor,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            disabledForegroundColor: Colors.white.withOpacity(0.6),
                            disabledBackgroundColor: Colors.grey.withOpacity(0.3),
                          ),
                          child: Text(
                            isParticipant
                                ? 'Joined'
                                : meet.participantIds.length >= meet.maxParticipants
                                    ? 'Full'
                                    : 'Join',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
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