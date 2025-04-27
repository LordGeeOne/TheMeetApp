import 'package:flutter/material.dart';

class MeetTemplatesPage extends StatelessWidget {
  const MeetTemplatesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create a Meet'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose a Meet Type',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Select a template to get started quickly, or create a custom meet.',
                style: TextStyle(
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 24),
              
              // SPU Safe Walk template
              _buildTemplateCard(
                context,
                title: 'SPU Safe Walk',
                description: 'Request a safety escort for walking to your destination',
                icon: Icons.security,
                color: Colors.red,
                onTap: () => _navigateToCreateMeet(context, 'SafeWalk'),
                isPriority: true,
              ),
              
              // Study meet template
              _buildTemplateCard(
                context,
                title: 'Study Group',
                description: 'Meet others to study together, share knowledge, or work on projects',
                icon: Icons.school,
                color: Colors.blue,
                onTap: () => _navigateToCreateMeet(context, 'Study'),
              ),
              
              // Coffee meet template
              _buildTemplateCard(
                context,
                title: 'Coffee Chat',
                description: 'Casual meetup for coffee, conversation, or networking',
                icon: Icons.coffee,
                color: Colors.brown,
                onTap: () => _navigateToCreateMeet(context, 'Coffee'),
              ),
              
              // Meal meet template
              _buildTemplateCard(
                context,
                title: 'Meal Meetup',
                description: 'Get together for breakfast, lunch, or dinner',
                icon: Icons.restaurant,
                color: Colors.orange,
                onTap: () => _navigateToCreateMeet(context, 'Meal'),
              ),
              
              // Activity meet template
              _buildTemplateCard(
                context,
                title: 'Activity/Sports',
                description: 'Join or organize sports games, hikes, or other activities',
                icon: Icons.sports_basketball,
                color: Colors.green,
                onTap: () => _navigateToCreateMeet(context, 'Activity'),
              ),
              
              // Custom meet template
              _buildTemplateCard(
                context,
                title: 'Custom Meet',
                description: 'Create a completely custom meet for any purpose',
                icon: Icons.add_circle_outline,
                color: Colors.purple,
                onTap: () => _navigateToCreateMeet(context, 'Custom'),
              ),
              
              const SizedBox(height: 24),
              const Text(
                'Tips for a Successful Meet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              _buildTipItem(
                icon: Icons.description,
                text: 'Provide a clear description of your meet\'s purpose',
              ),
              _buildTipItem(
                icon: Icons.schedule,
                text: 'Set a specific date, time and duration',
              ),
              _buildTipItem(
                icon: Icons.location_on,
                text: 'Choose a convenient and safe location',
              ),
              _buildTipItem(
                icon: Icons.people,
                text: 'Specify any requirements or what to bring',
              ),
              _buildTipItem(
                icon: Icons.security,
                text: 'For safety concerns, consider using the SPU Safe Walk option',
              ),
              
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTemplateCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool isPriority = false,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: isPriority ? 4 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isPriority ? BorderSide(color: color, width: 2) : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: color.withOpacity(0.2),
                child: Icon(
                  icon,
                  color: color,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (isPriority) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: color),
                            ),
                            child: const Text(
                              'SAFETY',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: Colors.grey[400],
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTipItem({
    required IconData icon,
    required String text,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: Colors.grey[600],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToCreateMeet(BuildContext context, String meetType) {
    // Special case for SPU Safe Walk
    if (meetType == 'SafeWalk') {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('SPU Safe Walk Request'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('In the real app, this would connect you to:'),
              SizedBox(height: 8),
              Text('• Campus Safety Officers for escort'),
              Text('• Real-time tracking during your walk'),
              Text('• Emergency contact notifications'),
              SizedBox(height: 16),
              Text('SPU Safe Walk is available 24/7 on campus', 
                style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Safe Walk request would be submitted in the real app'),
                    duration: Duration(seconds: 3),
                    backgroundColor: Colors.red,
                  ),
                );
                Navigator.pop(context); // Go back to home after "creating" in demo mode
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Request Safe Walk'),
            ),
          ],
        ),
      );
      return;
    }
    
    // Handle other meet types
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Create $meetType Meet'),
        content: const Text('This would open the meet creation form in the final app. Demo mode only.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context); // Go back to home after "creating" in demo mode
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
