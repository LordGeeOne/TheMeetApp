import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as flutter_provider;
import 'package:the_meet_app/providers/auth_provider.dart'
    as app_auth_provider; // Added prefix
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/models/user_model.dart';
import 'package:the_meet_app/pages/meet_details/meet_details_page.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:intl/intl.dart'; // Added import for DateFormat
import 'package:the_meet_app/widgets/animated_background.dart'; // Import AnimatedBackground
import 'package:the_meet_app/widgets/modern_profile_header.dart'; // Import ModernProfileHeader

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => ProfilePageState();
}

// Changed to public (removed underscore) so MainNavigationBar can access it via GlobalKey
class ProfilePageState extends State<ProfilePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isEditing = false;
  bool get isEditing => _isEditing; // Public getter for _isEditing
  bool _isUploadingProfileImage = false;

  final ImagePicker _picker = ImagePicker();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  List<String> _interests = [];
  // Added for more diverse common interests
  final List<String> _commonInterests = [
    'Sports',
    'Music',
    'Arts',
    'Technology',
    'Science',
    'Reading',
    'Travel',
    'Cooking',
    'Gaming',
    'Photography',
    'Fitness',
    'Movies',
    'Nature',
    'Fashion',
    'History',
    'Dancing',
    'Writing',
    'Volunteering',
    'Yoga',
    'Hiking'
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // Initialize with cached data immediately
    final authProvider =
        flutter_provider.Provider.of<app_auth_provider.AuthProvider>(context,
            listen: false);
    final user = authProvider.user;
    if (user != null) {
      _initializeControllers(user);
    }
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
    if (!mounted) return;

    _nameController.text = user.displayName;
    _bioController.text = user.bio;
    _interests = List.from(user.interests);
  }

  // Public methods to be called from MainNavigationBar
  void toggleEditMode({VoidCallback? onToggled}) async {
    // Made async
    final authProvider =
        flutter_provider.Provider.of<app_auth_provider.AuthProvider>(context,
            listen: false);
    final user = authProvider.user;

    if (user == null) return;

    setState(() {
      if (_isEditing) {
        // If we're currently editing and about to close edit mode, validate and save
        if (_nameController.text.trim().isNotEmpty) {
          // Don't toggle off editing mode yet, let _saveProfileChanges handle it
          _saveProfileThenToggle(authProvider, onToggled);
          return;
        }
      } else {
        // Initialize controllers when entering edit mode
        _initializeControllers(user);
      }

      _isEditing = !_isEditing;
    });

    onToggled?.call();
  }

  Future<void> _saveProfileThenToggle(
      app_auth_provider.AuthProvider authProvider,
      VoidCallback? onToggled) async {
    await _saveProfileChanges(authProvider);

    if (mounted) {
      setState(() {
        _isEditing = false;
      });
      onToggled?.call();
    }
  }

  // Public method to refresh profile data
  Future<void> refreshProfile() async {
    final authProvider =
        flutter_provider.Provider.of<app_auth_provider.AuthProvider>(context,
            listen: false);
    await authProvider.refreshUserData();

    if (mounted) {
      final user = authProvider.user;
      if (user != null && !_isEditing) {
        _initializeControllers(user);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider =
        flutter_provider.Provider.of<app_auth_provider.AuthProvider>(context);
    final themeProvider = flutter_provider.Provider.of<ThemeProvider>(context);
    final theme = Theme.of(context);

    final user = authProvider.user;

    // Show loading while user data is being fetched
    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading profile...'),
            ],
          ),
        ),
      );
    }

    // Initialize controllers with current data if needed and not in editing mode
    if (_nameController.text.isEmpty &&
        _bioController.text.isEmpty &&
        _interests.isEmpty &&
        !_isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _initializeControllers(user);
      });
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: AnimatedBackground(
        isDark: false,
        child: SafeArea(
          child: SizedBox(
            width: double.infinity,
            height: double.infinity,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  ModernProfileHeader(
                    user: user,
                    isEditing: _isEditing,
                    isUploadingImage: _isUploadingProfileImage,
                    themeProvider: themeProvider,
                    // onEditTapped removed - using the edit button in the app bar instead
                    onImageTapped: _showChangeProfileImageDialog,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: _isEditing
                        ? _buildEditableProfileFields(
                            user, themeProvider, theme)
                        : _buildReadOnlyProfileInfo(user, themeProvider, theme),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEditableProfileFields(
      UserModel user, ThemeProvider themeProvider, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor.withOpacity(0.95),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Display Name',
              hintText: 'How you appear to others',
              prefixIcon: Icon(Icons.person_outline,
                  color: theme.colorScheme.primary.withOpacity(0.7)),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: theme.colorScheme.surface.withOpacity(0.5),
            ),
            style: theme.textTheme.bodyLarge,
            validator: (value) =>
                value!.isEmpty ? 'Name cannot be empty' : null,
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _bioController,
            decoration: InputDecoration(
              labelText: 'Bio',
              hintText: 'Tell us about yourself (max 150 characters)',
              prefixIcon: Icon(Icons.edit_note_outlined,
                  color: theme.colorScheme.primary.withOpacity(0.7)),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: theme.colorScheme.surface.withOpacity(0.5),
              alignLabelWithHint: true,
            ),
            style: theme.textTheme.bodyLarge,
            maxLines: 3,
            maxLength: 150,
          ),
          const SizedBox(height: 12),
          Text(
            user.email,
            style: theme.textTheme.titleMedium?.copyWith(
                color: theme.textTheme.bodySmall?.color?.withOpacity(0.7)),
          ),
          const SizedBox(height: 20),
          _buildStatsRow(user, themeProvider, theme, isEditing: true),
        ],
      ),
    );
  }

  Widget _buildReadOnlyProfileInfo(
      UserModel user, ThemeProvider themeProvider, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor.withOpacity(0.95),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            user.email,
            style: theme.textTheme.titleMedium?.copyWith(
                color: theme.textTheme.bodySmall?.color?.withOpacity(0.7)),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              user.bio.isNotEmpty ? user.bio : 'No bio yet.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                  height: 1.5,
                  color: theme.textTheme.bodyMedium?.color?.withOpacity(0.9)),
            ),
          ),
          const SizedBox(height: 24),
          _buildStatsRow(user, themeProvider, theme),
        ],
      ),
    );
  }

  Widget _buildStatsRow(
      UserModel user, ThemeProvider themeProvider, ThemeData theme,
      {bool isEditing = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: isEditing
            ? Colors.transparent
            : theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatColumn(
              'Created', user.meetsCreated.toString(), themeProvider, theme),
          _buildStatColumn(
              'Joined', user.meetsJoined.toString(), themeProvider, theme),
          _buildStatColumn(
              'Member Since', _formatDate(user.joinDate), themeProvider, theme),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value,
      ThemeProvider themeProvider, ThemeData theme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.textTheme.bodySmall?.color?.withOpacity(0.8),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildInterestsSection(ThemeProvider themeProvider, ThemeData theme) {
    if (_isEditing) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _commonInterests.map((interest) {
              final isSelected = _interests.contains(interest);
              return FilterChip(
                label: Text(interest),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      if (_interests.length < 7) {
                        _interests.add(interest);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('You can select up to 7 interests.'),
                              backgroundColor: Colors.orangeAccent),
                        );
                      }
                    } else {
                      _interests.remove(interest);
                    }
                  });
                },
                backgroundColor:
                    theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
                selectedColor: theme.colorScheme.primaryContainer,
                checkmarkColor: theme.colorScheme.onPrimaryContainer,
                labelStyle: TextStyle(
                    color: isSelected
                        ? theme.colorScheme.onPrimaryContainer
                        : theme.textTheme.bodyLarge?.color,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.dividerColor,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          TextFormField(
            decoration: InputDecoration(
              hintText: 'Add another interest...',
              suffixIcon: IconButton(
                icon: Icon(Icons.add_circle_outline,
                    color: theme.colorScheme.primary),
                onPressed: () {
                  // This requires a TextEditingController for the custom interest field
                  // For now, let's assume _showAddInterestDialog handles it or we create one.
                  _showAddInterestDialog(context);
                },
              ),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: theme.colorScheme.surface.withOpacity(0.5),
            ),
            onFieldSubmitted: (value) {
              final trimmedValue = value.trim();
              if (trimmedValue.isNotEmpty &&
                  !_interests.contains(trimmedValue)) {
                if (_interests.length < 7) {
                  setState(() {
                    _interests.add(trimmedValue);
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('You can select up to 7 interests.'),
                        backgroundColor: Colors.orangeAccent),
                  );
                }
              }
            },
          ),
          const SizedBox(height: 12),
          if (_interests.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _interests
                  .map((interest) => Chip(
                        label: Text(interest),
                        onDeleted: () {
                          setState(() {
                            _interests.remove(interest);
                          });
                        },
                        backgroundColor:
                            theme.colorScheme.primary.withOpacity(0.1),
                        labelStyle: TextStyle(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w500),
                        deleteIconColor:
                            theme.colorScheme.primary.withOpacity(0.7),
                      ))
                  .toList(),
            ),
        ],
      );
    } else {
      // Read-only view of interests
      if (_interests.isEmpty) {
        return Text('No interests added yet.',
            style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.textTheme.bodySmall?.color?.withOpacity(0.7)));
      }
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: _interests
            .map<Widget>((interest) => Chip(
                  label: Text(interest),
                  backgroundColor:
                      theme.colorScheme.secondaryContainer.withOpacity(0.7),
                  labelStyle: TextStyle(
                    color: theme.colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.w500,
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ))
            .toList(),
      );
    }
  }

  Widget _buildYourMeetsTab(MeetProvider meetProvider, String userId,
      ThemeProvider themeProvider, ThemeData theme) {
    final createdMeets = meetProvider.upcomingMeets
        .where((meet) => meet.creatorId == userId)
        .toList();

    if (createdMeets.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_outline,
                size: 64,
                color: theme.textTheme.bodySmall?.color?.withOpacity(0.5)),
            const SizedBox(height: 16),
            Text(
              'No meets created yet',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Time to host your own! Tap below to get started.',
              style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.textTheme.bodySmall?.color?.withOpacity(0.7)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, '/create_meet');
              },
              icon: const Icon(Icons.add),
              label: const Text('Create a New Meet'),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                textStyle: theme.textTheme.labelLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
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
        return _buildMeetListItem(meet, true, themeProvider, theme);
      },
    );
  }

  Widget _buildJoinedMeetsTab(MeetProvider meetProvider, String userId,
      ThemeProvider themeProvider, ThemeData theme) {
    final joinedMeets = meetProvider.upcomingMeets
        .where((meet) => meet.isParticipant(userId) && meet.creatorId != userId)
        .toList();

    if (joinedMeets.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.explore_outlined,
                size: 64,
                color: theme.textTheme.bodySmall?.color?.withOpacity(0.5)),
            const SizedBox(height: 16),
            Text(
              'No meets joined yet',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Discover and join meets to connect with others.',
              style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.textTheme.bodySmall?.color?.withOpacity(0.7)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, '/explore');
              },
              icon: const Icon(Icons.search),
              label: const Text('Explore Meets Now'),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.secondary,
                foregroundColor: theme.colorScheme.onSecondary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                textStyle: theme.textTheme.labelLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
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
        return _buildMeetListItem(meet, false, themeProvider, theme);
      },
    );
  }

  Widget _buildMeetListItem(
      Meet meet, bool isCreator, ThemeProvider themeProvider, ThemeData theme) {
    IconData typeIcon = Icons.group;
    Color typeColor = theme.colorScheme.secondary;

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
        elevation: 2,
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(
            color: theme.dividerColor.withOpacity(0.5),
            width: 1,
          ),
        ),
        color: theme.cardColor,
        child: InkWell(
          onTap: () {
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
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: typeColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(typeIcon, color: typeColor, size: 28),
                ),
                const SizedBox(width: 16),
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
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isCreator)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.tertiaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Created',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onTertiaryContainer,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        meet.location,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.textTheme.bodySmall?.color
                              ?.withOpacity(0.7),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat("MMM d, yyyy 'at' h:mm a",
                                Localizations.localeOf(context).toString())
                            .format(meet.time),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color
                              ?.withOpacity(0.7),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.people_outline,
                                  size: 16,
                                  color: theme.textTheme.bodySmall?.color
                                      ?.withOpacity(0.7)),
                              const SizedBox(width: 4),
                              Text(
                                '${meet.participantIds.length}/${meet.maxParticipants}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.textTheme.bodySmall?.color
                                        ?.withOpacity(0.7)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ));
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

  Future<void> _saveProfileChanges(
      app_auth_provider.AuthProvider authProvider) async {
    if (!mounted) return;

    try {
      // Validate inputs
      final name = _nameController.text.trim();
      final bio = _bioController.text.trim();

      if (name.isEmpty) {
        throw Exception('Display name cannot be empty');
      }

      if (bio.length > 150) {
        throw Exception('Bio must be 150 characters or less');
      }

      if (_interests.length > 7) {
        throw Exception('You can select up to 7 interests only');
      }

      // Update the user profile in Supabase
      print('ProfilePage - Saving profile changes:');
      print('  Display name: "$name"');
      print('  Bio: "$bio"');
      print('  Interests: $_interests');

      final success = await authProvider.updateProfile(
        displayName: name,
        bio: bio,
        interests: _interests,
      );

      if (!mounted) return;

      if (success) {
        // Refresh user data to ensure UI shows updated data
        await authProvider.refreshUserData();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update profile. Please try again.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _showAddInterestDialog(BuildContext context) {
    final TextEditingController interestController = TextEditingController();
    final theme = Theme.of(context); // Get theme for dialog styling

    showDialog(
      context: context,
      barrierDismissible: true, // Allow dismissing by tapping outside
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: Text('Add a New Interest', style: theme.textTheme.titleLarge),
          content: TextField(
            controller: interestController,
            decoration: InputDecoration(
              labelText: 'Interest Name',
              hintText: 'e.g., Hiking, Coding, Painting',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: theme.colorScheme.surface.withOpacity(0.5),
            ),
            autofocus: true,
            onSubmitted: (value) {
              if (value.trim().isNotEmpty &&
                  !_interests.contains(value.trim())) {
                if (_interests.length < 7) {
                  setState(() {
                    _interests.add(value.trim());
                  });
                  Navigator.of(dialogContext).pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('You can select up to 7 interests.'),
                        backgroundColor: Colors.orangeAccent),
                  );
                }
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text('Cancel',
                  style: TextStyle(
                      color:
                          theme.textTheme.bodySmall?.color?.withOpacity(0.7))),
            ),
            ElevatedButton(
              onPressed: () {
                final interest = interestController.text.trim();
                if (interest.isNotEmpty && !_interests.contains(interest)) {
                  if (_interests.length < 7) {
                    setState(() {
                      _interests.add(interest);
                    });
                    Navigator.of(dialogContext).pop();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('You can select up to 7 interests.'),
                          backgroundColor: Colors.orangeAccent),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary),
              child: Text('Add Interest',
                  style: TextStyle(color: theme.colorScheme.onPrimary)),
            ),
          ],
        );
      },
    ).then((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        interestController.dispose();
      });
    });
  }

  void _showChangeProfileImageDialog() {
    final authProvider =
        flutter_provider.Provider.of<app_auth_provider.AuthProvider>(context,
            listen: false); // Use prefixed AuthProvider
    final user = authProvider.user!;
    final theme = Theme.of(context); // Get theme for dialog styling

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Text('Update Profile Picture',
            style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.photo_library_outlined,
                  color: theme.colorScheme.primary),
              title:
                  Text('Choose from Gallery', style: theme.textTheme.bodyLarge),
              onTap: () {
                Navigator.pop(context);
                _pickImageFromGallery();
              },
            ),
            ListTile(
              leading: Icon(Icons.camera_alt_outlined,
                  color: theme.colorScheme.primary),
              title: Text('Take a Photo', style: theme.textTheme.bodyLarge),
              onTap: () {
                Navigator.pop(context);
                _takePhoto();
              },
            ),
            if (user.photoURL.isNotEmpty)
              ListTile(
                leading:
                    Icon(Icons.delete_outline, color: theme.colorScheme.error),
                title: Text('Remove Photo',
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(color: theme.colorScheme.error)),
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
            child: Text('Cancel',
                style: TextStyle(
                    color: theme.textTheme.bodySmall?.color?.withOpacity(0.7))),
          ),
        ],
      ),
    );
  }

  void _pickImageFromGallery() async {
    final pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (pickedFile != null) {
      if (!mounted) return;
      setState(() {
        _isUploadingProfileImage = true;
      });
      await _processAndUploadImage(File(pickedFile.path));
      // _isUploadingProfileImage will be set to false in _processAndUploadImage's finally block
    }
  }

  void _takePhoto() async {
    final pickedFile = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );

    if (pickedFile != null) {
      if (!mounted) return;
      setState(() {
        _isUploadingProfileImage = true;
      });
      await _processAndUploadImage(File(pickedFile.path));
      // _isUploadingProfileImage will be set to false in _processAndUploadImage's finally block
    }
  }

  Future<void> _processAndUploadImage(File imageFile) async {
    if (!mounted) return;

    if (mounted) {
      setState(() {
        _isUploadingProfileImage = true;
      });
    }

    try {
      final authProvider =
          flutter_provider.Provider.of<app_auth_provider.AuthProvider>(context,
              listen: false);
      final currentUser = Supabase.instance.client.auth.currentUser;

      if (currentUser == null) {
        throw Exception('You must be logged in to upload a profile image');
      }

      final String userId = currentUser.id;
      print('Uploading profile image for user: $userId');

      // Compress the image
      const int targetSizeBytes = 100 * 1024; // 100KB target

      var compressedBytes = await FlutterImageCompress.compressWithFile(
        imageFile.path,
        minWidth: 500,
        minHeight: 500,
        quality: 80,
        format: CompressFormat.jpeg,
        keepExif: false,
      );

      // Further compress if needed
      List<int>? bytesToUpload = compressedBytes;
      if (bytesToUpload != null && bytesToUpload.length > targetSizeBytes) {
        int quality = 70;
        while (quality >= 20 &&
            bytesToUpload != null &&
            bytesToUpload.length > targetSizeBytes) {
          bytesToUpload = await FlutterImageCompress.compressWithFile(
            imageFile.path,
            minWidth: 400,
            minHeight: 400,
            quality: quality,
            format: CompressFormat.jpeg,
            keepExif: false,
          );
          quality -= 10;
        }

        // Final compression attempt
        if (bytesToUpload != null && bytesToUpload.length > targetSizeBytes) {
          bytesToUpload = await FlutterImageCompress.compressWithFile(
            imageFile.path,
            minWidth: 300,
            minHeight: 300,
            quality: 50,
            format: CompressFormat.jpeg,
            keepExif: false,
          );
        }
      }

      if (bytesToUpload == null) {
        throw Exception('Failed to compress image');
      }

      print('Original size: ${imageFile.lengthSync()} bytes');
      print('Compressed size: ${bytesToUpload.length} bytes');

      // Upload to Supabase Storage
      final fileName = '$userId/profile.jpg';

      try {
        // Remove old image if it exists
        await Supabase.instance.client.storage
            .from('profile-avatars')
            .remove([fileName]);
      } catch (e) {
        // It's OK if removal fails (image might not exist)
        print('Note: Could not remove old image (might not exist): $e');
      }

      // Upload new image
      await Supabase.instance.client.storage
          .from('profile-avatars')
          .uploadBinary(fileName, Uint8List.fromList(bytesToUpload),
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: true, // Allow overwrite
              ));

      // Get public URL
      final String downloadUrl = Supabase.instance.client.storage
          .from('profile-avatars')
          .getPublicUrl(fileName);

      print('Profile image uploaded successfully. URL: $downloadUrl');

      // Update user profile with new image URL
      final success = await authProvider.updateProfile(photoURL: downloadUrl);

      if (!success) {
        throw Exception('Failed to update profile with new image URL');
      }

      // Refresh user data to ensure UI updates
      await authProvider.refreshUserData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile picture updated successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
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
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingProfileImage = false;
        });
      }
    }
  }

  Future<void> _removeProfilePicture() async {
    if (!mounted) return;

    setState(() {
      _isUploadingProfileImage = true;
    });

    try {
      final authProvider =
          flutter_provider.Provider.of<app_auth_provider.AuthProvider>(context,
              listen: false);
      final currentUser = Supabase.instance.client.auth.currentUser;

      if (currentUser == null) {
        throw Exception('You must be logged in to remove your profile picture');
      }

      // Remove image from Supabase Storage
      final fileName = '${currentUser.id}/profile.jpg';
      try {
        await Supabase.instance.client.storage
            .from('profile-avatars')
            .remove([fileName]);
      } catch (e) {
        // It's OK if removal fails (image might not exist)
        print('Note: Could not remove image from storage: $e');
      }

      // Update user profile to remove photo URL
      final success = await authProvider.updateProfile(photoURL: '');

      if (!success) {
        throw Exception('Failed to update profile');
      }

      // Refresh user data to ensure UI updates
      await authProvider.refreshUserData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile picture removed'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove profile picture: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingProfileImage = false;
        });
      }
    }
  }
}
