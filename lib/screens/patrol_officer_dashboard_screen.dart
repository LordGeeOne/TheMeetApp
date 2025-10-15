import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:the_meet_app/providers/patrol_officer_provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

class PatrolOfficerDashboardScreen extends StatefulWidget {
  const PatrolOfficerDashboardScreen({super.key});

  @override
  State<PatrolOfficerDashboardScreen> createState() =>
      PatrolOfficerDashboardScreenState();
}

class PatrolOfficerDashboardScreenState
    extends State<PatrolOfficerDashboardScreen> with TickerProviderStateMixin {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Animation controllers for red flash
  late AnimationController _flashController;
  late Animation<Color?> _flashAnimation;

  // Track previous alert count to detect new alerts
  int _previousAlertCount = 0;

  // Track officer duty status
  bool _isOnDuty = true;

  @override
  void initState() {
    super.initState();

    // Initialize flash animation controller - longer duration for better visibility
    _flashController = AnimationController(
      duration: const Duration(
          milliseconds: 2000), // Increased from 800ms to 2 seconds
      vsync: this,
    );

    // Create red flash animation - more visible opacity
    _flashAnimation = ColorTween(
      begin: Colors.transparent,
      end: const Color(0xFFDC2626)
          .withOpacity(0.4), // Increased from 0.15 to 0.4 for better visibility
    ).animate(CurvedAnimation(
      parent: _flashController,
      curve: Curves.easeInOut,
    ));

    _loadDashboardData();

    // Set up periodic checking for new alerts every 10 seconds
    _startAlertMonitoring();
  }

  void _startAlertMonitoring() {
    // Check for new alerts periodically
    Stream.periodic(const Duration(seconds: 10)).listen((_) {
      if (mounted) {
        _loadDashboardData();
      }
    });
  }

  @override
  void dispose() {
    _flashController.dispose();
    super.dispose();
  }

  void _showCreateTestAlertDialog() {
    showDialog(
      context: context,
      useRootNavigator: false,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.bug_report, color: Colors.orange, size: 24),
            SizedBox(width: 8),
            Text('Create Test Emergency Alert'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This will create a test emergency alert in the database.',
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 12),
            Text(
              'Test Alert Schema:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            SizedBox(height: 8),
            Text('• Random alert type (panic, medical, security, fire, other)'),
            Text('• Links to existing meet and user (if available)'),
            Text('• Active status'),
            Text('• Current timestamp'),
            Text('• Campus location data (GPS coordinates + description)'),
            SizedBox(height: 12),
            Text(
              'This alert will appear in the emergency alerts screen and on the patrol map with proper location markers.',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              // Add small delay to prevent navigation conflicts
              Future.delayed(const Duration(milliseconds: 100), () {
                _createTestEmergencyAlert();
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Create Test Alert'),
          ),
        ],
      ),
    );
  }

  Future<void> _createTestEmergencyAlert() async {
    if (!mounted) return;

    bool isLoadingDialogOpen = false;

    try {
      // Show loading indicator
      isLoadingDialogOpen = true;
      showDialog(
        context: context,
        barrierDismissible: false,
        useRootNavigator: false,
        builder: (BuildContext dialogContext) => PopScope(
          canPop: false, // Prevent back button dismiss
          child: const AlertDialog(
            content: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 16),
                Text('Creating test emergency alert...'),
              ],
            ),
          ),
        ),
      );

      // Get the current authenticated user ID
      final currentUser = _supabase.auth.currentUser;
      if (currentUser == null) {
        throw Exception('No authenticated user found');
      }
      final userId = currentUser.id;

      // Get a random meet ID for testing
      final meetsData =
          await _supabase.from('meets').select('id, title').limit(5);

      String? meetId;
      if (meetsData.isNotEmpty) {
        // Get a random meet from the available meets
        final randomIndex =
            DateTime.now().millisecondsSinceEpoch % meetsData.length;
        meetId = meetsData[randomIndex]['id'];
      } else {
        // If no meets exist, create a placeholder meet_id or use null
        meetId =
            null; // This will depend on your schema - if meet_id is required, you might need to create a default meet
      }

      // Different types of test emergencies
      final alertTypes = ['panic', 'medical', 'security', 'fire', 'other'];

      // Test locations using the jsonb location_data field
      final testLocations = [
        {
          'name': 'SPU Library',
          'latitude': -26.2045,
          'longitude': 28.0470,
          'description': 'Main Library Building'
        },
        {
          'name': 'Engineering Building',
          'latitude': -26.2038,
          'longitude': 28.0475,
          'description': 'Engineering Complex'
        },
        {
          'name': 'Student Center',
          'latitude': -26.2042,
          'longitude': 28.0472,
          'description': 'Student Activity Center'
        },
        {
          'name': 'Sports Complex',
          'latitude': -26.2048,
          'longitude': 28.0468,
          'description': 'Athletic Facilities'
        },
        {
          'name': 'Residence Hall A',
          'latitude': -26.2040,
          'longitude': 28.0465,
          'description': 'Student Housing Block A'
        },
      ];

      final randomIndex =
          DateTime.now().millisecondsSinceEpoch % alertTypes.length;
      final locationIndex =
          DateTime.now().millisecondsSinceEpoch % testLocations.length;

      // Create test emergency alert matching the actual table schema
      final testAlert = {
        'alert_type': alertTypes[randomIndex],
        'meet_id': meetId,
        'user_id': userId, // Use the authenticated user's ID
        'status': 'active',
        'timestamp': DateTime.now().toIso8601String(),
        'location_data': testLocations[
            locationIndex], // Use the jsonb field for location data
      };

      final result =
          await _supabase.from('emergency_alerts').insert(testAlert).select();

      // Close loading dialog
      if (mounted && isLoadingDialogOpen) {
        Navigator.of(context, rootNavigator: false).pop();
        isLoadingDialogOpen = false;
      }

      if (result.isNotEmpty) {
        final createdAlert = result.first;

        // Show success message with details
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '✅ Test Emergency Alert Created!',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text('Type: ${alertTypes[randomIndex].toUpperCase()}'),
                  Text('Location: ${testLocations[locationIndex]['name']}'),
                  Text('ID: ${createdAlert['id']}'),
                ],
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 4),
              behavior: SnackBarBehavior.floating,
            ),
          );

          // Refresh dashboard data to show new alert
          await _loadDashboardData();
        }
      }
    } catch (e) {
      // Close loading dialog if still open
      if (mounted && isLoadingDialogOpen) {
        Navigator.of(context, rootNavigator: false).pop();
        isLoadingDialogOpen = false;
      }

      // Show detailed error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '❌ Failed to create test alert',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text('Error: ${e.toString()}'),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _loadDashboardData() async {
    if (!mounted) return;
    final provider = Provider.of<PatrolOfficerProvider>(context, listen: false);

    // Store current alert count before loading new data
    final currentAlertCount = provider.emergencyAlerts.length;

    await provider.loadDashboardData();
    await provider.loadIncidentReports();

    // Check for new emergency alerts and trigger flash animation
    _checkForNewAlerts(currentAlertCount, provider.emergencyAlerts.length);
  }

  void _checkForNewAlerts(int previousCount, int currentCount) {
    // If we have more alerts than before and it's not the initial load
    if (currentCount > previousCount && _previousAlertCount > 0) {
      _triggerEmergencyFlash();
    }
    _previousAlertCount = currentCount;
  }

  // Method to update officer duty status from navigation bar
  void updateOfficerDutyStatus(bool isOnDuty) {
    setState(() {
      _isOnDuty = isOnDuty;
    });
  }

  void _triggerEmergencyVibration() {
    try {
      // Create emergency vibration pattern: long-short-long-short-long
      // This creates a distinctive pattern that's different from normal notifications
      HapticFeedback.heavyImpact(); // First strong vibration

      Future.delayed(const Duration(milliseconds: 200), () {
        HapticFeedback.mediumImpact(); // Quick pulse
      });

      Future.delayed(const Duration(milliseconds: 400), () {
        HapticFeedback.heavyImpact(); // Second strong vibration
      });

      Future.delayed(const Duration(milliseconds: 600), () {
        HapticFeedback.mediumImpact(); // Quick pulse
      });

      Future.delayed(const Duration(milliseconds: 800), () {
        HapticFeedback.heavyImpact(); // Final strong vibration
      });

      // Add a second wave of vibrations for maximum attention
      Future.delayed(const Duration(milliseconds: 1500), () {
        HapticFeedback.heavyImpact();
      });

      Future.delayed(const Duration(milliseconds: 1700), () {
        HapticFeedback.heavyImpact();
      });

      Future.delayed(const Duration(milliseconds: 1900), () {
        HapticFeedback.heavyImpact();
      });
    } catch (e) {
      // Vibration might not be supported on all devices, fail silently
      debugPrint('Vibration not supported: $e');
    }
  }

  void _triggerEmergencyFlash() {
    if (mounted) {
      // Trigger strong vibration pattern for emergency alerts
      _triggerEmergencyVibration();

      // Reset and start the flash animation with multiple pulses for maximum visibility
      _flashController.reset();
      _flashController.forward().then((_) {
        if (mounted) {
          // Hold the flash for 1 second, then reverse
          Future.delayed(const Duration(milliseconds: 1000), () {
            if (mounted) {
              _flashController.reverse().then((_) {
                // Create a second pulse for extra attention
                if (mounted) {
                  Future.delayed(const Duration(milliseconds: 200), () {
                    if (mounted) {
                      _flashController.forward().then((_) {
                        if (mounted) {
                          Future.delayed(const Duration(milliseconds: 800), () {
                            if (mounted) {
                              _flashController.reverse();
                            }
                          });
                        }
                      });
                    }
                  });
                }
              });
            }
          });
        }
      });

      // Show emergency alert popup with details
      _showEmergencyAlertPopup();
    }
  }

  void _showEmergencyAlertPopup() async {
    if (!mounted) return;

    // Get the most recent emergency alert
    final provider = Provider.of<PatrolOfficerProvider>(context, listen: false);
    if (provider.emergencyAlerts.isEmpty) return;

    final latestAlert = provider.emergencyAlerts.first;
    final locationData = latestAlert['location_data'] as Map<String, dynamic>?;
    final locationName = locationData?['name'] ?? 'Unknown Location';
    final locationDescription =
        locationData?['description'] ?? 'No description available';
    final timestamp =
        DateTime.tryParse(latestAlert['timestamp'] ?? '') ?? DateTime.now();
    final userId = latestAlert['user_id']?.toString();

    // Fetch user information
    Map<String, dynamic>? userInfo;
    if (userId != null) {
      try {
        final userData = await _supabase
            .from('user_details')
            .select('display_name, avatar_url, email')
            .eq('id', userId)
            .maybeSingle();
        userInfo = userData;
        debugPrint('Fetched user data for emergency alert: $userInfo');
      } catch (e) {
        debugPrint('Error fetching user data for emergency alert: $e');
        // Create a fallback user info object
        userInfo = {
          'display_name': 'Unknown User',
          'avatar_url': null,
          'email': null,
        };
      }
    } else {
      debugPrint('No user ID provided for emergency alert');
      userInfo = {
        'display_name': 'Unknown User',
        'avatar_url': null,
        'email': null,
      };
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        child: Container(
          width: MediaQuery.of(context).size.width * 0.9,
          constraints: const BoxConstraints(maxWidth: 400),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                decoration: const BoxDecoration(
                  color: Color(0xFFDC2626),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(8),
                    topRight: Radius.circular(8),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.emergency, color: Colors.white, size: 24),
                    SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        'EMERGENCY ALERT',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Content
              Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // User Profile Section (if available)
                    if (userInfo != null) ...[
                      Column(
                        children: [
                          // Full-width square profile picture
                          Container(
                            width: double.infinity,
                            height:
                                200, // Square-ish aspect ratio for the modal width
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: const Color(0xFFE5E7EB), width: 1),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(7),
                              child: userInfo['avatar_url'] != null &&
                                      userInfo['avatar_url']
                                          .toString()
                                          .isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: userInfo['avatar_url'],
                                      width: double.infinity,
                                      height: 200,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) => Container(
                                        color: const Color(0xFFF3F4F6),
                                        child: const Icon(
                                          Icons.person,
                                          size: 80,
                                          color: Color(0xFF9CA3AF),
                                        ),
                                      ),
                                      errorWidget: (context, url, error) =>
                                          Container(
                                        color: const Color(0xFFF3F4F6),
                                        child: const Icon(
                                          Icons.person,
                                          size: 80,
                                          color: Color(0xFF9CA3AF),
                                        ),
                                      ),
                                    )
                                  : Container(
                                      width: double.infinity,
                                      height: 200,
                                      color: const Color(0xFFF3F4F6),
                                      child: const Icon(
                                        Icons.person,
                                        size: 80,
                                        color: Color(0xFF9CA3AF),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // User Name centered under the image
                          Column(
                            children: [
                              const Text(
                                'REPORTED BY',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF9CA3AF),
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                userInfo['display_name'] ?? 'Unknown User',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1A1A1A),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Information Grid
                    Row(
                      children: [
                        // Location Column
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'LOCATION',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF9CA3AF),
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                locationName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1A1A1A),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                locationDescription,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        // Time Column
                        Expanded(
                          flex: 1,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'REPORTED',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF9CA3AF),
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _getTimeAgo(timestamp),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1A1A1A),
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

              // Actions
              Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: Color(0xFFE5E7EB), width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF6B7280),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        child: const Text(
                          'DISMISS',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                          // Navigate to map page (index 2 in navigation)
                          if (mounted) {
                            Navigator.pushReplacementNamed(
                              context,
                              '/patrol-officer-home',
                              arguments: 2, // Navigate to map tab
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: const Text(
                          'TRACK ON MAP',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadDashboardData,
          color: const Color(0xFF1565C0),
          child: Consumer<PatrolOfficerProvider>(
            builder: (context, patrolProvider, child) {
              return AnimatedBuilder(
                animation: _flashAnimation,
                builder: (context, child) {
                  return Container(
                    decoration: BoxDecoration(
                      color: _flashAnimation.value ?? Colors.transparent,
                    ),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20.0, vertical: 16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Minimal Header
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1565C0),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.security,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Patrol Officer',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF1A1A1A),
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            const SizedBox(height: 32),

                            // Stats Grid - Minimal Design
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Overview',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1A1A1A),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildMinimalStatCard(
                                          'Active Alerts',
                                          '${patrolProvider.dashboardStats['active_emergencies'] ?? 0}',
                                          const Color(0xFFDC2626),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildMinimalStatCard(
                                          'Active Officers',
                                          _isOnDuty
                                              ? '1'
                                              : '0', // Show 1 when on duty, 0 when off duty
                                          _isOnDuty
                                              ? const Color(0xFF16A34A)
                                              : const Color(0xFF9CA3AF),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildMinimalStatCard(
                                          'Active Safewalks',
                                          '${patrolProvider.dashboardStats['active_safewalks'] ?? 0}',
                                          const Color(0xFF7C3AED),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildMinimalStatCard(
                                          'Total Alerts',
                                          '${patrolProvider.dashboardStats['total_emergencies'] ?? 0}',
                                          const Color(0xFF1565C0),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Recent Activity - Clean Design
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Recent Activity',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1A1A1A),
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  // Show recent emergency alerts and reports
                                  ...patrolProvider.emergencyAlerts.take(3).map(
                                        (emergency) => _buildCleanActivityItem(
                                          'Emergency: ${emergency['alert_type']?.toString().toUpperCase() ?? 'ALERT'}',
                                          '${emergency['meets']?['title'] ?? 'Unknown Location'}',
                                          _getTimeAgo(DateTime.tryParse(
                                                  emergency['timestamp'] ??
                                                      '') ??
                                              DateTime.now()),
                                          const Color(0xFFDC2626),
                                        ),
                                      ),

                                  ...patrolProvider.incidentReports.take(2).map(
                                        (report) => _buildCleanActivityItem(
                                          'Report: ${report.title}',
                                          '${report.type} • ${report.location}',
                                          _getTimeAgo(report.time),
                                          report.status == 'emergency'
                                              ? const Color(0xFFDC2626)
                                              : const Color(0xFF1565C0),
                                        ),
                                      ),

                                  // If no real data, show placeholder
                                  if (patrolProvider.emergencyAlerts.isEmpty &&
                                      patrolProvider.incidentReports.isEmpty)
                                    _buildCleanActivityItem(
                                      'All Clear',
                                      'No recent activity to report',
                                      'Now',
                                      const Color(0xFF16A34A),
                                    ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Test Action Button - Professional Design
                            Container(
                              width: double.infinity,
                              height: 56,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: const Color(0xFFDC2626), width: 1.5),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: _showCreateTestAlertDialog,
                                  borderRadius: BorderRadius.circular(12),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.science_outlined,
                                        color: Color(0xFFDC2626),
                                        size: 22,
                                      ),
                                      SizedBox(width: 12),
                                      Text(
                                        'Create Test Alert',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFFDC2626),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 32),
                          ],
                        ), // Column
                      ), // Padding
                    ), // SingleChildScrollView
                  ); // Container
                }, // AnimatedBuilder builder function
              ); // AnimatedBuilder
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMinimalStatCard(String title, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Color(0xFF6B7280),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: color,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildCleanActivityItem(
    String title,
    String subtitle,
    String time,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          Text(
            time,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF9CA3AF),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String _getTimeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
    } else {
      return 'Just now';
    }
  }
}
