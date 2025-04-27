import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import '../pages/create_meet/meet_templates_page.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  
  // Mock data for meets display
  final List<Map<String, dynamic>> _upcomingMeets = [
    {
      'title': 'Coffee Chat at Student Union',
      'location': 'Student Union Building',
      'time': 'Today, 3:00 PM',
      'participants': 4,
      'maxParticipants': 8,
      'type': 'Coffee',
      'image': 'https://images.unsplash.com/photo-1517231925375-bf2cb42917a5',
    },
    {
      'title': 'Study Group for Finals',
      'location': 'Library, Room 204',
      'time': 'Tomorrow, 5:30 PM',
      'participants': 3,
      'maxParticipants': 5,
      'type': 'Study',
      'image': 'https://images.unsplash.com/photo-1543269865-cbf427effbad',
    },
    {
      'title': 'Campus Walk',
      'location': 'Main Quad',
      'time': 'Friday, 4:00 PM',
      'participants': 2,
      'maxParticipants': 6,
      'type': 'Activity',
      'image': 'https://images.unsplash.com/photo-1501196354995-cbb51c65aaea',
    },
  ];
  
  final List<Map<String, dynamic>> _nearbyMeets = [
    {
      'title': 'Lunch Meetup',
      'location': 'Student Center Dining',
      'time': 'Today, 12:30 PM',
      'participants': 3,
      'maxParticipants': 6,
      'type': 'Meal',
      'distance': '0.3 miles away',
      'image': 'https://images.unsplash.com/photo-1600565193348-f74bd3c7ccdf',
    },
    {
      'title': 'Game Night',
      'location': 'Recreation Center',
      'time': 'Tonight, 7:00 PM',
      'participants': 8,
      'maxParticipants': 12,
      'type': 'Activity',
      'distance': '0.5 miles away',
      'image': 'https://images.unsplash.com/photo-1511882150382-421056c89033',
    },
  ];

  void _onNavItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }
  
  void _navigateToCreateMeet() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MeetTemplatesPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    final accentColor = Theme.of(context).colorScheme.secondary;
    
    // Main home content
    Widget bodyContent = SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                if (user?.photoURL != null && user!.photoURL.isNotEmpty)
                  CircleAvatar(
                    radius: 24,
                    backgroundImage: NetworkImage(user.photoURL),
                  )
                else
                  const CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.deepPurple,
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, ${user?.displayName.split(' ')[0] ?? 'User'}!',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'What would you like to do today?',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Quick actions
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildQuickActionButton(
                  context,
                  Icons.add_location_alt_rounded,
                  'Create',
                  Colors.orangeAccent,
                  _navigateToCreateMeet,
                ),
                _buildQuickActionButton(
                  context,
                  Icons.explore,
                  'Discover',
                  Colors.blueAccent,
                  () {},
                ),
                _buildQuickActionButton(
                  context,
                  Icons.security,
                  'SafeWalk',
                  Colors.redAccent,
                  () {},
                ),
                _buildQuickActionButton(
                  context,
                  Icons.favorite,
                  'Saved',
                  Colors.pinkAccent,
                  () {},
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          
          // Upcoming meets section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Your Upcoming Meets',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {},
                  child: Text(
                    'See All',
                    style: TextStyle(color: accentColor),
                  ),
                ),
              ],
            ),
          ),
          
          SizedBox(
            height: 230,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              scrollDirection: Axis.horizontal,
              itemCount: _upcomingMeets.length,
              itemBuilder: (context, index) {
                final meet = _upcomingMeets[index];
                return _buildMeetCard(context, meet);
              },
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Nearby meets section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Meets Nearby',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {},
                  child: Text(
                    'See All',
                    style: TextStyle(color: accentColor),
                  ),
                ),
              ],
            ),
          ),
          
          ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _nearbyMeets.length,
            itemBuilder: (context, index) {
              final meet = _nearbyMeets[index];
              return _buildNearbyMeetItem(context, meet);
            },
          ),
          
          const SizedBox(height: 16),
        ],
      ),
    );
    
    // Body content based on selected tab
    Widget currentScreen;
    switch (_selectedIndex) {
      case 0:
        currentScreen = bodyContent;
        break;
      case 1:
        currentScreen = const Center(child: Text('Explore Screen - Coming Soon'));
        break;
      case 2:
        currentScreen = const Center(child: Text('Messages Screen - Coming Soon'));
        break;
      case 3:
        currentScreen = const Center(child: Text('Profile Screen - Coming Soon'));
        break;
      default:
        currentScreen = bodyContent;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('The Meet App'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () {},
          ),
        ],
      ),
      body: currentScreen,
      floatingActionButton: _selectedIndex == 0 ? FloatingActionButton(
        onPressed: _navigateToCreateMeet,
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: const Icon(Icons.add),
      ) : null,
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: _onNavItemTapped,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            activeIcon: Icon(Icons.chat_bubble),
            label: 'Messages',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
  
  Widget _buildQuickActionButton(
    BuildContext context, 
    IconData icon, 
    String label, 
    Color color, 
    VoidCallback onTap
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildMeetCard(BuildContext context, Map<String, dynamic> meet) {
    final IconData typeIcon = _getIconForMeetType(meet['type']);
    final Color typeColor = _getColorForMeetType(meet['type']);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      child: SizedBox(
        width: 180,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Meet image
            Stack(
              children: [
                SizedBox(
                  height: 100,
                  width: double.infinity,
                  child: Image.network(
                    meet['image'] ?? 'https://via.placeholder.com/180x100',
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, error, _) => Container(
                      color: Colors.grey[300],
                      child: const Icon(Icons.image_not_supported, size: 40),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: typeColor.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(typeIcon, color: Colors.white, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          meet['type'],
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            
            // Meet details
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meet['title'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          meet['location'],
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        meet['time'],
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.person, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        '${meet['participants']}/${meet['maxParticipants']} participants',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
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
  
  Widget _buildNearbyMeetItem(BuildContext context, Map<String, dynamic> meet) {
    final IconData typeIcon = _getIconForMeetType(meet['type']);
    final Color typeColor = _getColorForMeetType(meet['type']);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      child: InkWell(
        onTap: () {},
        child: Row(
          children: [
            // Meet image
            SizedBox(
              width: 100,
              height: 100,
              child: Image.network(
                meet['image'] ?? 'https://via.placeholder.com/100x100',
                fit: BoxFit.cover,
                errorBuilder: (ctx, error, _) => Container(
                  color: Colors.grey[300],
                  child: const Icon(Icons.image_not_supported, size: 40),
                ),
              ),
            ),
            
            // Meet details
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            meet['title'],
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: typeColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(typeIcon, color: typeColor, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                meet['type'],
                                style: TextStyle(
                                  color: typeColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            meet['location'],
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.access_time, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          meet['time'],
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                        const Spacer(),
                        Text(
                          meet['distance'],
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.person, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          '${meet['participants']}/${meet['maxParticipants']} participants',
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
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
    );
  }
  
  IconData _getIconForMeetType(String meetType) {
    switch (meetType.toLowerCase()) {
      case 'study':
        return Icons.school;
      case 'coffee':
        return Icons.coffee;
      case 'meal':
        return Icons.restaurant;
      case 'activity':
        return Icons.sports_basketball;
      case 'custom':
        return Icons.add_circle_outline;
      default:
        return Icons.group;
    }
  }
  
  Color _getColorForMeetType(String meetType) {
    switch (meetType.toLowerCase()) {
      case 'study':
        return Colors.blue;
      case 'coffee':
        return Colors.brown;
      case 'meal':
        return Colors.orange;
      case 'activity':
        return Colors.green;
      case 'custom':
        return Colors.purple;
      default:
        return Colors.blueGrey;
    }
  }
}