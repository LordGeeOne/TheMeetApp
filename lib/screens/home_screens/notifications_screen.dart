import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/pages/meet_details/meet_details_page.dart';
import '../../widgets/navigation/consistent_app_bar.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  // Mock notifications data - in a real app, this would come from a database
  final List<NotificationItem> _notifications = [
    // Welcome notifications - always shown to make it look active
    NotificationItem(
      id: '0',
      title: 'Welcome to TheMeetApp!',
      message: 'We\'re excited to have you join our community. Start exploring meets around you!',
      timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
      type: NotificationType.newMeet,
      relatedId: '',
      isRead: false,
    ),
    NotificationItem(
      id: '00',
      title: 'Getting Started Guide',
      message: 'Tap to see how to create your first meet and connect with others in your area.',
      timestamp: DateTime.now().subtract(const Duration(minutes: 6)),
      type: NotificationType.updated,
      relatedId: '',
      isRead: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where((notif) => !notif.isRead).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: ConsistentAppBar(
        title: 'Notifications',
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: unreadCount > 0
            ? [
                TextButton.icon(
                  icon: const Icon(Icons.done_all, size: 18, color: Colors.white),
                  label: const Text(
                    'Mark all read',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Montserrat',
                    ),
                  ),
                  onPressed: _markAllAsRead,
                ),
              ]
            : null,
      ),
      body: _notifications.isEmpty
          ? _buildEmptyState()
          : Column(
              children: [
                if (unreadCount > 0) _buildUnreadBanner(unreadCount),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(24.0),
                    itemCount: _notifications.length,
                    itemBuilder: (context, index) {
                      final notification = _notifications[index];
                      return _buildEnhancedNotificationCard(notification);
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildUnreadBanner(int unreadCount) {
    // Get theme colors
    final themeProvider = Provider.of<ThemeProvider>(context);
    final primaryColor = themeProvider.currentCustomTheme?.colorCategories['Primary Colors']?['Primary Color'] ?? const Color(0xFF667eea);
    final accentColor = themeProvider.currentCustomTheme?.colorCategories['Primary Colors']?['Accent Color'] ?? const Color(0xFF764ba2);
    
    return Container(
      margin: const EdgeInsets.all(24.0),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            primaryColor.withOpacity(0.1),
            accentColor.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: primaryColor.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: primaryColor,
              shape: BoxShape.circle,
            ),
            child: Text(
              unreadCount.toString(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                fontFamily: 'Montserrat',
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'You have $unreadCount unread notification${unreadCount == 1 ? '' : 's'}',
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.w600,
                fontFamily: 'Montserrat',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Icon(
                Icons.notifications_off_rounded,
                size: 40,
                color: Colors.grey[400],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No notifications yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
                fontFamily: 'Montserrat',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'You\'ll be notified about meet updates,\ninvitations, and other activities',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
                height: 1.4,
                fontFamily: 'Montserrat',
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnhancedNotificationCard(NotificationItem notification) {
    // Get icon and color based on notification type
    IconData icon;
    Color color;
    switch (notification.type) {
      case NotificationType.newMeet:
        icon = Icons.add_circle_rounded;
        color = Colors.green;
        break;
      case NotificationType.joinedMeet:
        icon = Icons.person_add_rounded;
        color = Colors.blue;
        break;
      case NotificationType.reminder:
        icon = Icons.access_time_rounded;
        color = Colors.orange;
        break;
      case NotificationType.cancelled:
        icon = Icons.cancel_rounded;
        color = Colors.red;
        break;
      case NotificationType.updated:
        icon = Icons.update_rounded;
        color = Colors.purple;
        break;
    }

    // Format the timestamp
    final now = DateTime.now();
    final difference = now.difference(notification.timestamp);
    String timeAgo;
    
    if (difference.inDays > 0) {
      timeAgo = '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      timeAgo = '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      timeAgo = '${difference.inMinutes}m ago';
    } else {
      timeAgo = 'Just now';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Dismissible(
        key: Key(notification.id),
        background: Container(
          decoration: BoxDecoration(
            color: Colors.red,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 16),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.delete_rounded, color: Colors.white, size: 20),
              SizedBox(height: 2),
              Text(
                'Delete',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        direction: DismissDirection.endToStart,
        onDismissed: (direction) {
          setState(() {
            _notifications.removeWhere((n) => n.id == notification.id);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Notification removed'),
              duration: const Duration(seconds: 2),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          );
        },
        child: Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Container(
            decoration: BoxDecoration(
              color: notification.isRead ? Colors.white : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: notification.isRead 
                    ? Colors.grey.shade100 
                    : Provider.of<ThemeProvider>(context).currentCustomTheme?.colorCategories['Primary Colors']?['Primary Color']?.withOpacity(0.3) ?? 
                      const Color(0xFF667eea).withOpacity(0.3),
                width: notification.isRead ? 1 : 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(notification.isRead ? 0.04 : 0.08),
                  blurRadius: notification.isRead ? 10 : 15,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: InkWell(
              onTap: () => _handleNotificationTap(notification),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icon container
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            color.withOpacity(0.1),
                            color.withOpacity(0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: color.withOpacity(0.2)),
                      ),
                      child: Icon(icon, color: color, size: 20),
                    ),
                    const SizedBox(width: 12),
                    // Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  notification.title,
                                  style: TextStyle(
                                    fontFamily: 'Montserrat',
                                    fontWeight: notification.isRead 
                                        ? FontWeight.w500 
                                        : FontWeight.w600,
                                    fontSize: 15,
                                    color: Colors.black87,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                              if (!notification.isRead)
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: Provider.of<ThemeProvider>(context).currentCustomTheme?.colorCategories['Primary Colors']?['Primary Color'] ?? 
                                      const Color(0xFF667eea),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            notification.message,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                              height: 1.3,
                              fontFamily: 'Montserrat',
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            timeAgo,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[500],
                              fontWeight: FontWeight.w500,
                              fontFamily: 'Montserrat',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _handleNotificationTap(NotificationItem notification) {
    // Mark as read
    setState(() {
      final index = _notifications.indexWhere((n) => n.id == notification.id);
      if (index >= 0) {
        _notifications[index] = _notifications[index].copyWith(isRead: true);
      }
    });

    // Special handling for welcome notifications
    if (notification.id == '0') {
      _showWelcomeDialog();
      return;
    } else if (notification.id == '00') {
      _showGettingStartedDialog();
      return;
    }

    // Navigate to related content if applicable
    if (notification.relatedId.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MeetDetailScreen(meetId: notification.relatedId),
        ),
      );
    }
  }
  
  void _showWelcomeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Welcome to TheMeetApp!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.groups_rounded, 
                size: 48,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Thanks for joining our community! TheMeetApp helps you connect with people around you through various activities.',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            const Text(
              'Start by exploring meets in your area or create your own!',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }
  
  void _showGettingStartedDialog() {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final primaryColor = themeProvider.currentCustomTheme?.colorCategories['Primary Colors']?['Primary Color'] ?? const Color(0xFF667eea);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Getting Started'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            _buildTipItem(
              icon: Icons.map_outlined,
              color: Colors.green,
              title: 'Explore',
              description: 'Browse meets in your area on the Explore tab',
            ),
            const SizedBox(height: 16),
            _buildTipItem(
              icon: Icons.add_circle_outline,
              color: primaryColor,
              title: 'Create',
              description: 'Tap the + button to create your own meet',
            ),
            const SizedBox(height: 16),
            _buildTipItem(
              icon: Icons.chat_bubble_outline,
              color: Colors.orange,
              title: 'Connect',
              description: 'Chat with participants before and during meets',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
  
  Widget _buildTipItem({
    required IconData icon,
    required Color color,
    required String title,
    required String description,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _markAllAsRead() {
    setState(() {
      for (int i = 0; i < _notifications.length; i++) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'All notifications marked as read',
          style: TextStyle(fontFamily: 'Montserrat'),
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: Provider.of<ThemeProvider>(context).currentCustomTheme?.colorCategories['Primary Colors']?['Primary Color'] ?? const Color(0xFF667eea),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

enum NotificationType {
  newMeet,
  joinedMeet,
  reminder,
  cancelled,
  updated,
}

class NotificationItem {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;
  final NotificationType type;
  final String relatedId;
  final bool isRead;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.type,
    required this.relatedId,
    required this.isRead,
  });

  NotificationItem copyWith({
    String? id,
    String? title,
    String? message,
    DateTime? timestamp,
    NotificationType? type,
    String? relatedId,
    bool? isRead,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      relatedId: relatedId ?? this.relatedId,
      isRead: isRead ?? this.isRead,
    );
  }
}