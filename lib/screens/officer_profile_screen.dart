import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

class OfficerProfileScreen extends StatefulWidget {
  const OfficerProfileScreen({super.key});

  @override
  State<OfficerProfileScreen> createState() => OfficerProfileScreenState();
}

class OfficerProfileScreenState extends State<OfficerProfileScreen> {
  bool _isEditing = false;

  // Expose isEditing for the navigation bar
  bool get isEditing => _isEditing;

  @override
  void initState() {
    super.initState();
    // Officer profile now uses AuthProvider to get user data
  }

  void toggleEditMode({VoidCallback? onToggled}) {
    setState(() {
      _isEditing = !_isEditing;
    });
    onToggled?.call();
  }

  // Patrol officer static data (mixed with dynamic user data)
  final Map<String, String> _staticOfficerData = {
    'badgeNumber': 'P001',
    'rank': 'Senior Officer',
    'department': 'Security',
    'phone': '(555) 123-4567',
    'shift': 'Day Shift',
    'sector': 'Main Campus',
    'yearsOfService': '5',
  };

  // Get dynamic officer data from AuthProvider
  Map<String, String> _getOfficerData(AuthProvider authProvider) {
    final user = authProvider.user;
    // Only show officer data if the user is the authorized patrol officer
    if (user?.email == 'wackskuby1t@gmail.com') {
      return {
        ..._staticOfficerData,
        'fullName': user?.displayName.isNotEmpty == true
            ? user!.displayName
            : 'Officer Johnson',
        'email': user!.email,
      };
    } else {
      // Fallback for other users or when user is not loaded
      return {
        ..._staticOfficerData,
        'fullName': user?.displayName ?? 'Officer Johnson',
        'email': user?.email ?? 'wackskuby1t@gmail.com',
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final customTheme = themeProvider.currentCustomTheme;
    final officerData = _getOfficerData(authProvider);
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
              Text('Loading officer profile...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: customTheme?.colorCategories['Background Colors']
              ?['Scaffold Background'] ??
          const Color(0xFFF8F9FA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Profile Header Card
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.blueGrey[800]!, Colors.blueGrey[600]!],
                    ),
                  ),
                  child: Column(
                    children: [
                      // Profile Picture
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 46,
                          backgroundColor: Colors.white,
                          child: user.photoURL.isNotEmpty
                              ? ClipOval(
                                  child: CachedNetworkImage(
                                    imageUrl: user.photoURL,
                                    width: 92,
                                    height: 92,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => Container(
                                      color: Colors.grey[200],
                                      child: Icon(
                                        Icons.person,
                                        size: 50,
                                        color: Colors.blueGrey[800],
                                      ),
                                    ),
                                    errorWidget: (context, url, error) => Icon(
                                      Icons.person,
                                      size: 50,
                                      color: Colors.blueGrey[800],
                                    ),
                                  ),
                                )
                              : Icon(
                                  Icons.person,
                                  size: 50,
                                  color: Colors.blueGrey[800],
                                ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Badge Number
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          officerData['badgeNumber']!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Officer Name
                      Text(
                        officerData['fullName']!,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 8),

                      // Rank
                      Text(
                        officerData['rank']!,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.white70,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Professional Information
              _buildInfoSection('Professional Information', Icons.work, [
                _buildInfoRow(
                  'Department',
                  officerData['department']!,
                  Icons.business,
                ),
                _buildInfoRow(
                  'Rank',
                  officerData['rank']!,
                  Icons.military_tech,
                ),
                _buildInfoRow(
                  'Years of Service',
                  officerData['yearsOfService']!,
                  Icons.timeline,
                ),
                _buildInfoRow(
                  'Current Shift',
                  officerData['shift']!,
                  Icons.schedule,
                ),
                _buildInfoRow(
                  'Assigned Sector',
                  officerData['sector']!,
                  Icons.map,
                ),
              ]),

              const SizedBox(height: 16),

              // Contact Information
              _buildInfoSection('Contact Information', Icons.contact_phone, [
                _buildInfoRow('Email', officerData['email']!, Icons.email),
                _buildInfoRow('Phone', officerData['phone']!, Icons.phone),
              ]),

              const SizedBox(height: 24),

              // Logout Button
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ElevatedButton.icon(
                  onPressed: () {
                    _showLogoutDialog();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 2,
                  ),
                  icon: const Icon(Icons.logout, size: 20),
                  label: const Text(
                    'Logout from Portal',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoSection(String title, IconData icon, List<Widget> children) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Colors.blueGrey[700]),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: _isEditing
                ? TextField(
                    decoration: InputDecoration(
                      hintText: value,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  )
                : Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        title: const Row(
          children: [
            Icon(Icons.logout, color: Color(0xFFDC2626), size: 24),
            SizedBox(width: 12),
            Text(
              'Logout Confirmation',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        content: const Text(
          'Are you sure you want to logout from the Patrol Officer Portal? You will need to sign in again to access your dashboard.',
          style: TextStyle(
            fontSize: 15,
            height: 1.4,
          ),
        ),
        actionsPadding: const EdgeInsets.all(16),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF6B7280),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              // Navigate back to login screen
              Navigator.pushReplacementNamed(context, '/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
              elevation: 0,
            ),
            icon: const Icon(Icons.logout, size: 18),
            label: const Text(
              'Logout',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
