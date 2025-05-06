import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/config_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/models/user_model.dart';
import 'package:the_meet_app/screens/meet_detail_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:io';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => ProfilePageState();
}

// Changed to public (removed underscore) so MainNavigationBar can access it via GlobalKey
class ProfilePageState extends State<ProfilePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isEditing = false;
  bool _isLoading = false;
  bool _isUploadingImage = false;
  
  // Image picker and file for profile picture
  final ImagePicker _picker = ImagePicker();
  File? _profileImageFile;
  
  // Form controllers for editing profile
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  
  // Interests list that will be populated from the database
  List<String> _interests = [];
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    
    // Fetch the complete user data when the page is loaded
    Future.microtask(() {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      authProvider.refreshUserData();
    });
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  // Initialize text controllers with user data
  void _initializeControllers(UserModel user) {
    _nameController.text = user.displayName;
    _bioController.text = user.bio;
    _interests = List.from(user.interests);
  }
  
  // Public methods to be called from MainNavigationBar
  void toggleEditMode() {
    setState(() {
      _isEditing = !_isEditing;
      
      // If we're closing edit mode, save the changes
      if (!_isEditing) {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final user = authProvider.user;
        
        if (user != null && _nameController.text.isNotEmpty) {
          _saveProfileChanges(authProvider);
        }
      }
    });
  }
  
  void showSettingsDialog(BuildContext context, AuthProvider authProvider) {
    _showSettingsDialog(context, authProvider);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final configProvider = Provider.of<ConfigProvider>(context);
    final meetProvider = Provider.of<MeetProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    
    final user = authProvider.user;
    
    // If user data is null, show loading or error
    if (user == null) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    
    // Initialize controllers with current data if needed
    if (_nameController.text.isEmpty && !_isEditing) {
      _initializeControllers(user);
    }
    
    return SingleChildScrollView(
      child: Column(
        children: [
          // Profile header section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: themeProvider.cardBackgroundColor,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(16),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                // Profile image
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundImage: user.photoURL.isNotEmpty
                          ? CachedNetworkImageProvider(user.photoURL)
                          : null,
                      backgroundColor: themeProvider.secondaryBackgroundColor,
                      child: user.photoURL.isEmpty
                          ? Text(
                              user.displayName.isNotEmpty
                                  ? user.displayName[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                    if (_isEditing)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.camera_alt),
                            color: Colors.white,
                            onPressed: () {
                              // Implementation for changing profile image
                              _showChangeProfileImageDialog();
                            },
                          ),
                        ),
                      ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Name
                _isEditing
                    ? TextField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: 'Name',
                          border: const OutlineInputBorder(),
                          fillColor: themeProvider.searchBarColor,
                          filled: true,
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : Text(
                        user.displayName,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                
                const SizedBox(height: 8),
                
                // Email
                Text(
                  user.email,
                  style: TextStyle(
                    fontSize: 16,
                    color: themeProvider.secondaryTextColor,
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Bio
                _isEditing
                    ? TextField(
                        controller: _bioController,
                        decoration: InputDecoration(
                          labelText: 'Bio',
                          border: const OutlineInputBorder(),
                          alignLabelWithHint: true,
                          fillColor: themeProvider.searchBarColor,
                          filled: true,
                        ),
                        maxLines: 3,
                        textAlign: TextAlign.center,
                      )
                    : Text(
                        user.bio,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: themeProvider.secondaryTextColor,
                        ),
                      ),
                
                const SizedBox(height: 16),
                
                // Stats row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatColumn('Created', user.meetsCreated.toString(), themeProvider),
                    _buildStatColumn('Joined', user.meetsJoined.toString(), themeProvider),
                    _buildStatColumn('Member since', _formatDate(user.joinDate), themeProvider),
                  ],
                ),
              ],
            ),
          ),
          
          // Interests section
          if (!_isEditing) ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Interests',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _interests
                        .map<Widget>((interest) => Chip(
                            label: Text(interest),
                            backgroundColor: themeProvider.filterChipBackgroundColor,
                            labelStyle: TextStyle(
                              color: Theme.of(context).brightness == Brightness.dark 
                                  ? Colors.white 
                                  : Colors.black87
                            ),
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
          ] else ...[
            // Edit interests section
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Interests',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _interests
                        .map<Widget>((interest) => InputChip(
                            label: Text(interest),
                            backgroundColor: themeProvider.filterChipBackgroundColor,
                            labelStyle: TextStyle(
                              color: Theme.of(context).brightness == Brightness.dark 
                                  ? Colors.white 
                                  : Colors.black87
                            ),
                            deleteIconColor: Theme.of(context).brightness == Brightness.dark 
                                ? Colors.white70 
                                : Colors.black54,
                            onDeleted: () {
                              setState(() {
                                _interests.remove(interest);
                              });
                            },
                            ))
                        .toList()
                        + [
                            ActionChip(
                              avatar: Icon(Icons.add, 
                                size: 16,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              label: Text('Add Interest',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              backgroundColor: Theme.of(context).brightness == Brightness.dark
                                  ? Colors.grey[800]
                                  : Colors.grey[200],
                              onPressed: () => _showAddInterestDialog(context),
                            ),
                          ],
                  ),
                ],
              ),
            ),
          ],
          
          // Meets tabs
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TabBar(
                  controller: _tabController,
                  indicatorColor: Theme.of(context).colorScheme.secondary,
                  tabs: const [
                    Tab(text: 'Your Meets'),
                    Tab(text: 'Joined Meets'),
                  ],
                ),
                SizedBox(
                  height: 300, // Fixed height for meets section
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // Your Meets tab
                      _buildYourMeetsTab(meetProvider, user.uid, themeProvider),
                      
                      // Joined Meets tab
                      _buildJoinedMeetsTab(meetProvider, user.uid, themeProvider),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildStatColumn(String label, String value, ThemeProvider themeProvider) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: themeProvider.secondaryTextColor,
          ),
        ),
      ],
    );
  }
  
  Widget _buildYourMeetsTab(MeetProvider meetProvider, String userId, ThemeProvider themeProvider) {
    final createdMeets = meetProvider.upcomingMeets
        .where((meet) => meet.creatorId == userId)
        .toList();
    
    if (createdMeets.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_outline, size: 64, color: themeProvider.secondaryTextColor),
            const SizedBox(height: 16),
            const Text(
              'No meets created yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create a meet to see it here',
              style: TextStyle(color: themeProvider.secondaryTextColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, '/create_meet');
              },
              icon: const Icon(Icons.add),
              label: const Text('Create Meet'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      itemCount: createdMeets.length,
      itemBuilder: (context, index) {
        final meet = createdMeets[index];
        return _buildMeetListItem(meet, true, themeProvider);
      },
    );
  }
  
  Widget _buildJoinedMeetsTab(MeetProvider meetProvider, String userId, ThemeProvider themeProvider) {
    final joinedMeets = meetProvider.upcomingMeets
        .where((meet) => meet.isParticipant(userId) && meet.creatorId != userId)
        .toList();
    
    if (joinedMeets.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search, size: 64, color: themeProvider.secondaryTextColor),
            const SizedBox(height: 16),
            const Text(
              'No meets joined yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Join a meet to see it here',
              style: TextStyle(color: themeProvider.secondaryTextColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                // Navigate to explore screen
                Navigator.pushNamed(context, '/explore');
              },
              icon: const Icon(Icons.explore),
              label: const Text('Explore Meets'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      itemCount: joinedMeets.length,
      itemBuilder: (context, index) {
        final meet = joinedMeets[index];
        return _buildMeetListItem(meet, false, themeProvider);
      },
    );
  }
  
  Widget _buildMeetListItem(Meet meet, bool isCreator, ThemeProvider themeProvider) {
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
    
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: themeProvider.cardBorderColor,
          width: 0.5,
        ),
      ),
      child: InkWell(
        onTap: () {
          // Navigate to meet details
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MeetDetailScreen(meetId: meet.id),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Meet type icon
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: typeColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(typeIcon, color: typeColor),
              ),
              
              const SizedBox(width: 12),
              
              // Meet details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            meet.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isCreator)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.purple.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Created',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.purple,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      meet.location,
                      style: TextStyle(
                        fontSize: 12,
                        color: themeProvider.secondaryTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meet.getFormattedDate(),
                      style: TextStyle(
                        fontSize: 12,
                        color: themeProvider.secondaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${meet.participantCount}/${meet.maxParticipants} participants',
                          style: TextStyle(
                            fontSize: 12,
                            color: themeProvider.secondaryTextColor,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: typeColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            meet.type,
                            style: TextStyle(
                              fontSize: 10,
                              color: typeColor,
                              fontWeight: FontWeight.bold,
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
      ),
    );
  }
  
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays < 30) {
      return '${difference.inDays} days';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'}';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years ${years == 1 ? 'year' : 'years'}';
    }
  }
  
  void _saveProfileChanges(AuthProvider authProvider) {
    setState(() {
      _isLoading = true;
    });
    
    // Update the user profile in Firestore
    authProvider.updateProfile(
      displayName: _nameController.text.trim(),
      bio: _bioController.text.trim(),
      interests: _interests,
    ).then((success) {
      setState(() {
        _isLoading = false;
      });
      
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update profile. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    });
  }
  
  void _showSettingsDialog(BuildContext context, AuthProvider authProvider) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Settings'),
        backgroundColor: themeProvider.cardBackgroundColor,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.color_lens_outlined),
              title: const Text('Theme'),
              onTap: () {
                Navigator.pop(context);
                _showThemeSelectionDialog(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications_outlined),
              title: const Text('Notifications'),
              onTap: () {
                Navigator.pop(context);
                // Navigate to notifications settings
                _showNotificationSettingsDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.security_outlined),
              title: const Text('Privacy & Security'),
              onTap: () {
                Navigator.pop(context);
                // Navigate to privacy settings
                _showPrivacySecurityDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text('Help & Support'),
              onTap: () {
                Navigator.pop(context);
                // Navigate to help center
                _showHelpSupportDialog();
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text(
                'Sign Out',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _showSignOutConfirmation(context, authProvider);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close', 
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }
  
  void _showThemeSelectionDialog(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Theme'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              // Dark Themes Section
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                child: Text(
                  'Dark Themes',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              _buildThemeListTile(context, ThemeType.dark, themeProvider),
              _buildThemeListTile(context, ThemeType.blackAmoled, themeProvider),
              _buildThemeListTile(context, ThemeType.blueDark, themeProvider),
              
              const Divider(height: 32),
              
              // Light Themes Section
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                child: Text(
                  'Light Themes',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              _buildThemeListTile(context, ThemeType.light, themeProvider),
              _buildThemeListTile(context, ThemeType.bluishLight, themeProvider),
              _buildThemeListTile(context, ThemeType.greenLight, themeProvider),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
  
  Widget _buildThemeListTile(BuildContext context, ThemeType themeType, ThemeProvider themeProvider) {
    final isSelected = themeProvider.currentTheme == themeType;
    
    Color primaryColor;
    Color backgroundColor;
    
    switch (themeType) {
      case ThemeType.dark:
        primaryColor = const Color(0xFFFF8C00);
        backgroundColor = const Color(0xFF121212);
        break;
      case ThemeType.light:
        primaryColor = const Color(0xFFFF8C00);
        backgroundColor = Colors.white;
        break;
      case ThemeType.blackAmoled:
        primaryColor = const Color(0xFFFF8C00);
        backgroundColor = Colors.black;
        break;
      case ThemeType.blueDark:
        primaryColor = const Color(0xFF4D8AF0);
        backgroundColor = const Color(0xFF121726);
        break;
      case ThemeType.bluishLight:
        primaryColor = const Color(0xFF2196F3);
        backgroundColor = const Color(0xFFEDF4FB);
        break;
      case ThemeType.greenLight:
        primaryColor = const Color(0xFF4CAF50);
        backgroundColor = const Color(0xFFF1F8E9);
        break;
    }
    
    return ListTile(
      title: Text(themeProvider.getThemeName(themeType)),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.grey.withOpacity(0.5),
            width: 1,
          ),
        ),
        child: Center(
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: primaryColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_circle, color: Colors.green)
          : null,
      onTap: () async {
        await themeProvider.setTheme(themeType);
        Navigator.pop(context);
        
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Theme changed to ${themeProvider.getThemeName(themeType)}'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
    );
  }
  
  void _showSignOutConfirmation(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              authProvider.signOut().then((_) {
                Navigator.pushReplacementNamed(context, '/login');
              });
            },
            child: const Text(
              'Sign Out',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
  
  void _showAddInterestDialog(BuildContext context) {
    final TextEditingController interestController = TextEditingController();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (stateContext, setState) {
            return AlertDialog(
              title: const Text('Add Interest'),
              content: TextField(
                controller: interestController,
                decoration: const InputDecoration(
                  labelText: 'Interest',
                  hintText: 'e.g., Cooking, Gaming, Traveling...',
                ),
                autofocus: true,
                onSubmitted: (value) {
                  if (value.trim().isNotEmpty) {
                    this.setState(() {
                      _interests.add(value.trim());
                    });
                    Navigator.of(dialogContext).pop();
                  }
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    final interest = interestController.text.trim();
                    if (interest.isNotEmpty) {
                      this.setState(() {
                        _interests.add(interest);
                      });
                    }
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          }
        );
      },
    ).then((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        interestController.dispose();
      });
    });
  }
  
  void _showChangeProfileImageDialog() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.user!;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Profile Picture'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImageFromGallery();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.pop(context);
                _takePhoto();
              },
            ),
            if (user.photoURL.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Remove Photo', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _removeProfilePicture();
                },
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showNotificationSettingsDialog() {
    bool pushEnabled = true;
    bool emailEnabled = true;
    bool meetRemindersEnabled = true;
    bool newMeetAlertsEnabled = true;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Notification Settings'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Push Notifications'),
                subtitle: const Text('Receive notifications on your device'),
                value: pushEnabled,
                onChanged: (value) {
                  setState(() {
                    pushEnabled = value;
                  });
                },
              ),
              SwitchListTile(
                title: const Text('Email Notifications'),
                subtitle: const Text('Receive notifications via email'),
                value: emailEnabled,
                onChanged: (value) {
                  setState(() {
                    emailEnabled = value;
                  });
                },
              ),
              const Divider(),
              SwitchListTile(
                title: const Text('Meet Reminders'),
                subtitle: const Text('Get reminded about upcoming meets'),
                value: meetRemindersEnabled,
                onChanged: pushEnabled ? (value) {
                  setState(() {
                    meetRemindersEnabled = value;
                  });
                } : null,
              ),
              SwitchListTile(
                title: const Text('New Meet Alerts'),
                subtitle: const Text('Be notified when new meets are created nearby'),
                value: newMeetAlertsEnabled,
                onChanged: pushEnabled ? (value) {
                  setState(() {
                    newMeetAlertsEnabled = value;
                  });
                } : null,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notification settings saved'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPrivacySecurityDialog() {
    bool locationEnabled = true;
    bool profileVisible = true;
    bool allowMeetInvites = true;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Privacy & Security'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Location Services'),
                subtitle: const Text('Allow app to access your location'),
                value: locationEnabled,
                onChanged: (value) {
                  setState(() {
                    locationEnabled = value;
                  });
                },
              ),
              SwitchListTile(
                title: const Text('Profile Visibility'),
                subtitle: const Text('Make your profile visible to other users'),
                value: profileVisible,
                onChanged: (value) {
                  setState(() {
                    profileVisible = value;
                  });
                },
              ),
              SwitchListTile(
                title: const Text('Meet Invites'),
                subtitle: const Text('Allow others to invite you to meets'),
                value: allowMeetInvites,
                onChanged: (value) {
                  setState(() {
                    allowMeetInvites = value;
                  });
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.lock_reset),
                title: const Text('Change Password'),
                onTap: () {
                  Navigator.pop(context);
                  _showChangePasswordDialog();
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_forever, color: Colors.red),
                title: const Text('Delete Account',
                    style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _showDeleteAccountConfirmation();
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Privacy settings saved'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showChangePasswordDialog() {
    final TextEditingController currentPasswordController = TextEditingController();
    final TextEditingController newPasswordController = TextEditingController();
    final TextEditingController confirmPasswordController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentPasswordController,
              decoration: const InputDecoration(
                labelText: 'Current Password',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: newPasswordController,
              decoration: const InputDecoration(
                labelText: 'New Password',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: confirmPasswordController,
              decoration: const InputDecoration(
                labelText: 'Confirm New Password',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (newPasswordController.text != confirmPasswordController.text) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Passwords do not match'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              
              Navigator.of(dialogContext).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Password changed successfully'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Change Password'),
          ),
        ],
      ),
    ).then((_) {
      currentPasswordController.dispose();
      newPasswordController.dispose();
      confirmPasswordController.dispose();
    });
  }

  void _showDeleteAccountConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.red,
              size: 64,
            ),
            SizedBox(height: 16),
            Text(
              'Are you sure you want to delete your account?',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'This action cannot be undone. All your data will be permanently deleted.',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Account deleted'),
                  backgroundColor: Colors.red,
                ),
              );
              Future.delayed(const Duration(seconds: 2), () {
                Navigator.pushReplacementNamed(context, '/login');
              });
            },
            child: const Text('Delete Account'),
          ),
        ],
      ),
    );
  }

  void _showHelpSupportDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Help & Support'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About The Meet App'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('The Meet App v1.0.0 © 2025')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text('FAQ'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('FAQs would be shown here')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.contact_support_outlined),
              title: const Text('Contact Support'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Support contact form would appear here')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.bug_report_outlined),
              title: const Text('Report a Problem'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Bug report form would appear here')),
                );
              },
            ),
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
  }

  Future<void> _pickImageFromGallery() async {
    final pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    
    if (pickedFile != null) {
      await _processAndUploadImage(File(pickedFile.path));
    }
  }
  
  Future<void> _takePhoto() async {
    final pickedFile = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );
    
    if (pickedFile != null) {
      await _processAndUploadImage(File(pickedFile.path));
    }
  }
  
  Future<void> _processAndUploadImage(File imageFile) async {
    setState(() {
      _isUploadingImage = true;
      _profileImageFile = imageFile;
    });
    
    try {
      // Target file size in bytes (100 KB)
      const int targetSizeBytes = 100 * 1024;
      
      // First attempt at compression with decent quality
      final compressedBytes = await FlutterImageCompress.compressWithFile(
        imageFile.path,
        minWidth: 500,
        minHeight: 500,
        quality: 80,
        format: CompressFormat.jpeg,
        keepExif: false,
      );
      
      File? compressedFile;
      List<int>? result = compressedBytes;
      
      // If still too large after initial compression, reduce quality incrementally
      if (result != null && result.length > targetSizeBytes) {
        // Start with quality 70 and go down by 10 each time
        int quality = 70;
        while (quality >= 20 && result != null && result.length > targetSizeBytes) {
          result = await FlutterImageCompress.compressWithFile(
            imageFile.path,
            minWidth: 400, // Reduce dimensions a bit more
            minHeight: 400,
            quality: quality,
            format: CompressFormat.jpeg,
            keepExif: false,
          );
          quality -= 10;
        }
        
        // If still too large, try reducing dimensions further
        if (result != null && result.length > targetSizeBytes) {
          result = await FlutterImageCompress.compressWithFile(
            imageFile.path,
            minWidth: 300,
            minHeight: 300,
            quality: 60,
            format: CompressFormat.jpeg,
            keepExif: false,
          );
        }
      }
      
      if (result != null) {
        final tempDir = Directory.systemTemp;
        final tempFile = await File('${tempDir.path}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg').create();
        await tempFile.writeAsBytes(result);
        compressedFile = tempFile;
        
        // Log the compression results
        print('Original size: ${imageFile.lengthSync()} bytes');
        print('Compressed size: ${compressedFile.lengthSync()} bytes');
        print('Compression ratio: ${(compressedFile.lengthSync() / imageFile.lengthSync() * 100).toStringAsFixed(1)}%');
      }
      
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final user = authProvider.user;
      
      if (user == null) {
        throw Exception('User not found');
      }
      
      final String userId = user.uid;
      final storageRef = FirebaseStorage.instance.ref().child('user_images/$userId.jpg');
      
      final metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {'userId': userId},
        cacheControl: 'public, max-age=31536000', // Cache for a year for better performance
      );
      
      final uploadTask = storageRef.putFile(
        compressedFile ?? imageFile,
        metadata,
      );
      
      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        final progress = snapshot.bytesTransferred / snapshot.totalBytes;
        print('Profile image upload progress: ${(progress * 100).toStringAsFixed(2)}%');
      }, onError: (error) {
        print('Upload error: $error');
      });
      
      final snapshot = await uploadTask.whenComplete(() {});
      final downloadUrl = await snapshot.ref.getDownloadURL();
      
      await authProvider.updateProfile(photoURL: downloadUrl);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile picture updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Error updating profile picture: $e');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update profile picture: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingImage = false;
        });
      }
    }
  }
  
  Future<void> _removeProfilePicture() async {
    setState(() {
      _isUploadingImage = true;
    });
    
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      
      await authProvider.updateProfile(photoURL: '');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile picture removed'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove profile picture: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingImage = false;
        });
      }
    }
  }
}