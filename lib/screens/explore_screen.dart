import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:intl/intl.dart';
import '../pages/create_meet/meet_templates_page.dart';
import '../screens/map_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  
  // Filter options
  String _selectedType = 'All';
  double _maxDistance = 5.0; // in miles
  DateTime? _selectedDate;
  
  // List of meet types
  final List<String> _meetTypes = ['All', 'Coffee', 'Study', 'Meal', 'Activity', 'Other'];
  
  // Whether to show filter panel
  bool _showFilterPanel = false;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
    final authProvider = Provider.of<AuthProvider>(context);
    final userId = authProvider.user?.uid ?? 'demo-user-1';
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
          if (meet.creatorId == userId) return false;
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
        .where((meet) {
          if (meet.distance != null) {
            return meet.distance! <= _maxDistance;
          }
          return true;
        })
        .toList();
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore'),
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
                    fillColor: Colors.grey[800],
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
                                  backgroundColor: Colors.grey[800],
                                  checkmarkColor: isSelected
                                      ? (type == 'All' ? Colors.blue : typeColor)
                                      : null,
                                  selectedColor: type == 'All'
                                      ? Colors.blue.withOpacity(0.2)
                                      : typeColor.withOpacity(0.2),
                                  labelStyle: TextStyle(
                                    color: isSelected
                                        ? (type == 'All' ? Colors.blue : typeColor)
                                        : Colors.white,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Distance and date filters
                        Row(
                          children: [
                            // Distance filter
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Text(
                                        'Distance',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${_maxDistance.toStringAsFixed(1)} miles',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[400],
                                        ),
                                      ),
                                    ],
                                  ),
                                  Slider(
                                    value: _maxDistance,
                                    min: 1,
                                    max: 20,
                                    divisions: 19,
                                    label: '${_maxDistance.toStringAsFixed(1)} miles',
                                    onChanged: (value) {
                                      setState(() {
                                        _maxDistance = value;
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                            
                            const SizedBox(width: 16),
                            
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
                                        color: Colors.grey[800],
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
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () {
          // Show meet details in a dialog or page (no MeetDetailScreen)
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(meet.title),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Type: ${meet.type}'),
                  Text('Location: ${meet.location}'),
                  Text('Time: ${meet.getFormattedDate()}'),
                  Text('Participants: ${meet.participantCount}/${meet.maxParticipants}'),
                  Text('Description: ${meet.description}'),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with type icon
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: typeColor.withOpacity(0.2),
              ),
              child: Row(
                children: [
                  Icon(typeIcon, color: typeColor),
                  const SizedBox(width: 8),
                  Text(
                    meet.type,
                    style: TextStyle(
                      color: typeColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  // Date label (replace meet.date)
                  Text(
                    meet.time.isBefore(DateTime.now().add(const Duration(days: 1)))
                        ? 'Today'
                        : DateFormat('MMM d').format(meet.time),
                    style: TextStyle(
                      color: Colors.grey[400],
                    ),
                  ),
                ],
              ),
            ),
            
            // Meet info
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title and participant count
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          meet.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[800],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${meet.participantCount}/${meet.maxParticipants}',
                          style: TextStyle(
                            fontSize: 12,
                            color: meet.participantCount >= meet.maxParticipants
                                ? Colors.red
                                : Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // Location
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          meet.location,
                          style: TextStyle(
                            color: Colors.grey[400],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 4),
                  
                  // Time (replace getFormattedTime)
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        meet.getFormattedDate(),
                        style: TextStyle(
                          color: Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Description
                  Text(
                    meet.description,
                    style: const TextStyle(
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Join button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isParticipant || meet.participantCount >= meet.maxParticipants
                          ? null
                          : () {
                              _joinMeet(meet, userId);
                            },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: typeColor,
                        disabledBackgroundColor: Colors.grey[800],
                      ),
                      child: Text(
                        isParticipant
                            ? 'Already Joined'
                            : meet.participantCount >= meet.maxParticipants
                                ? 'Full'
                                : 'Join Meet',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  void _joinMeet(Meet meet, String userId) {
    // In a real app, this would be an API call
    // For demo purposes, we'll update it locally
    setState(() {
      final meetProvider = Provider.of<MeetProvider>(context, listen: false);
      meetProvider.joinMeet(meet.id, userId);
    });
    
    // Show confirmation
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('You joined "${meet.title}"'),
        backgroundColor: Colors.green,
        action: SnackBarAction(
          label: 'VIEW',
          onPressed: () {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(meet.title),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Type: ${meet.type}'),
                    Text('Location: ${meet.location}'),
                    Text('Time: ${meet.getFormattedDate()}'),
                    Text('Participants: ${meet.participantCount}/${meet.maxParticipants}'),
                    Text('Description: ${meet.description}'),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
          },
          textColor: Colors.white,
        ),
      ),
    );
  }
}