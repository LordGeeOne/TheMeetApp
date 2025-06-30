import 'package:flutter/material.dart';
import 'create_meet_page.dart';

// Style guide constants
const Color primaryBlue = Color(0xFF667eea);
const Color purpleAccent = Color(0xFF764ba2);
const LinearGradient primaryGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
);

const TextStyle headerLarge = TextStyle(
  fontSize: 28,
  fontWeight: FontWeight.bold,
  color: Colors.white,
  height: 1.2,
);

const TextStyle bodyPrimary = TextStyle(
  fontSize: 16,
  color: Colors.black87,
  height: 1.4,
);

const TextStyle bodySecondary = TextStyle(
  fontSize: 14,
  color: Colors.grey,
  height: 1.4,
);

class MeetTemplatesPage extends StatelessWidget {
  const MeetTemplatesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Container(
        decoration: const BoxDecoration(
          gradient: primaryGradient,
        ),
        child: Stack(
          children: [
            // Decorative background elements
            Positioned(
              top: -50,
              right: -50,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.1),
                ),
              ),
            ),
            Positioned(
              top: 100,
              left: -30,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.05),
                ),
              ),
            ),
            Positioned(
              bottom: 100,
              right: -40,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.08),
                ),
              ),
            ),
            // Header section
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Back button and title row
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.arrow_back_ios,
                              color: Colors.white,
                              size: 18,
                            ),
                            padding: EdgeInsets.zero,
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Expanded(
                          child: Text(
                            'Choose a Meet Type',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(left: 56), // Align with title text
                      child: Text(
                        'Select a template as a starting point, then customize it to your needs.',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white.withOpacity(0.9),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Content container
            Container(
              margin: const EdgeInsets.only(top: 180),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              child: Column(
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(top: 12, bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  // Scrollable content
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24.0, 0, 24.0, 24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // SafeWalk template (previously Safety Meet)
                          _buildTemplateCard(
                            context,
                            title: 'SafeWalk',
                            description: 'SPU Students Only: Campus security escorted walks with emergency features',
                            icon: Icons.security,
                            color: Colors.red,
                            onTap: () => _navigateToCreateMeet(context, 'SafeWalk'),
                            isPriority: true,
                          ),
                          
                          // Academic Meet template
                          _buildTemplateCard(
                            context,
                            title: 'Academic Meet',
                            description: 'For study groups, research discussions, tutoring sessions, or academic networking',
                            icon: Icons.school,
                            color: Colors.blue,
                            onTap: () => _navigateToCreateMeet(context, 'Academic'),
                          ),
                          
                          // Social Meet template
                          _buildTemplateCard(
                            context,
                            title: 'Social Meet',
                            description: 'For coffee chats, casual hangouts, networking, or making new friends',
                            icon: Icons.people,
                            color: Colors.purple,
                            onTap: () => _navigateToCreateMeet(context, 'Social'),
                          ),
                          
                          // Food & Drinks template
                          _buildTemplateCard(
                            context,
                            title: 'Food & Drinks',
                            description: 'For dining out, potlucks, exploring restaurants, or any food-centered gathering',
                            icon: Icons.restaurant,
                            color: Colors.orange,
                            onTap: () => _navigateToCreateMeet(context, 'Food'),
                          ),
                          
                          // Wellness & Activity template
                          _buildTemplateCard(
                            context,
                            title: 'Wellness & Activity',
                            description: 'For sports, hiking, fitness, meditation, or any physical or wellness activity',
                            icon: Icons.fitness_center,
                            color: Colors.green,
                            onTap: () => _navigateToCreateMeet(context, 'Wellness'),
                          ),
                          
                          // Event template
                          _buildTemplateCard(
                            context,
                            title: 'Event',
                            description: 'For concerts, games, performances, parties, or any special occasion',
                            icon: Icons.event,
                            color: Colors.amber,
                            onTap: () => _navigateToCreateMeet(context, 'Event'),
                          ),
                          
                          // Custom meet template
                          _buildTemplateCard(
                            context,
                            title: 'Custom Meet',
                            description: 'Start from scratch and create a completely custom meet for any purpose',
                            icon: Icons.add_circle_outline,
                            color: Colors.teal,
                            onTap: () => _navigateToCreateMeet(context, 'Custom'),
                          ),
                          
                          const SizedBox(height: 32),
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: primaryBlue.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: primaryBlue.withOpacity(0.1),
                                width: 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.lightbulb_outline,
                                      color: primaryBlue,
                                      size: 24,
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Tips for a Successful Meet',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                _buildTipItem(
                                  icon: Icons.description_outlined,
                                  text: 'Provide a clear description of your meet\'s purpose',
                                ),
                                _buildTipItem(
                                  icon: Icons.schedule_outlined,
                                  text: 'Set a specific date, time and duration',
                                ),
                                _buildTipItem(
                                  icon: Icons.location_on_outlined,
                                  text: 'Choose a convenient and safe location',
                                ),
                                _buildTipItem(
                                  icon: Icons.people_outline,
                                  text: 'Specify any requirements or what to bring',
                                ),
                                _buildTipItem(
                                  icon: Icons.security_outlined,
                                  text: 'For campus safety, use the SafeWalk option (SPU Students only)',
                                ),
                              ],
                            ),
                          ),
                          
                          const SizedBox(height: 40),
                        ],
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

  Widget _buildTemplateCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool isPriority = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isPriority 
            ? Border.all(color: color.withOpacity(0.3), width: 2)
            : Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: isPriority 
                ? color.withOpacity(0.1)
                : Colors.black.withOpacity(0.05),
            blurRadius: isPriority ? 12 : 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: color.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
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
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          if (isPriority) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: color.withOpacity(0.3)),
                              ),
                              child: Text(
                                'SAFETY',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: color,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.grey.shade600,
                    size: 16,
                  ),
                ),
              ],
            ),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: primaryBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 18,
              color: primaryBlue,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToCreateMeet(BuildContext context, String meetType) {
    // Special case for SafeWalk
    if (meetType == 'SafeWalk') {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('SPU SafeWalk Service'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SPU STUDENTS ONLY',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 12),
              const Text('SafeWalk service includes:'),
              const SizedBox(height: 8),
              const Text('• Campus security notification of your route'),
              const Text('• Emergency alert by pressing power button 5 times'),
              const Text('• Real-time location monitoring by security'),
              const Text('• Priority response to any incidents'),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.info_outline, size: 16, color: Colors.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Student ID verification required',
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                ],
              ),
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
                // Navigate to create form for further customization
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CreateMeetPage(meetType: meetType),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Continue to SafeWalk'),
            ),
          ],
        ),
      );
      return;
    }
    // For all other meet types, navigate to CreateMeetPage
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateMeetPage(meetType: meetType),
      ),
    );
  }
}
