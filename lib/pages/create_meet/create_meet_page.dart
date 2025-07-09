import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/pages/create_meet/forms/create_meet_form.dart';
import 'package:the_meet_app/pages/create_meet/forms/safewalk_form.dart';
import 'package:the_meet_app/providers/theme_provider.dart';

// Style guide constants
const Color primaryBlue = Color(0xFF667eea);
const Color purpleAccent = Color(0xFF764ba2);
const LinearGradient primaryGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
);

const TextStyle headerMedium = TextStyle(
  fontSize: 22,
  fontWeight: FontWeight.w600,
  color: Colors.black87,
  height: 1.3,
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

class CreateMeetPage extends StatefulWidget {
  final String meetType;

  const CreateMeetPage({super.key, required this.meetType});

  @override
  State<CreateMeetPage> createState() => _CreateMeetPageState();
}

class _CreateMeetPageState extends State<CreateMeetPage> {
  String _selectedSubtype = '';
  final TextEditingController _customSubtypeController = TextEditingController();
  bool _isCustomSubtype = false;

  // Map of subtypes for each main meet type
  final Map<String, List<String>> _subtypes = {
    'Academic': [
      'Study Group',
      'Research Discussion',
      'Tutoring Session',
      'Project Collaboration',
      'Book Club',
      'Academic Networking',
      'Other',
    ],
    'Social': [
      'Coffee Chat',
      'New Friend Meetup',
      'Game Night',
      'Networking',
      'Language Exchange',
      'Other',
    ],
    'Food': [
      'Meal Sharing',
      'Coffee/Drinks',
      'Restaurant Exploration',
      'Potluck',
      'Food Tasting',
      'Other',
    ],
    'Wellness': [
      'Group Workout',
      'Hiking/Walking',
      'Sports Activity',
      'Meditation Session',
      'Yoga/Pilates',
      'Other',
    ],
    'SafeWalk': [
      'Evening Walk',
      'Late Night Return',
      'Campus Escort',
      'Group Walk',
      'Other',
    ],
    'Event': [
      'Concert/Performance',
      'Sporting Event',
      'Campus Event',
      'Party/Celebration',
      'Cultural Event',
      'Workshop/Seminar',
      'Other',
    ],
    'Custom': [
      'Arts & Crafts',
      'Music & Jamming',
      'Tech Meetup',
      'Volunteer Work',
      'Board Games',
      'Reading/Book Club',
      'Outdoor Adventure',
      'Custom (Specify)',
    ],
  };

  @override
  void initState() {
    super.initState();
    // Initialize with first subtype as default
    if (_subtypes.containsKey(widget.meetType) && _subtypes[widget.meetType]!.isNotEmpty) {
      _selectedSubtype = _subtypes[widget.meetType]![0];
    }
  }

  @override
  void dispose() {
    _customSubtypeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // If it's a SafeWalk meet, skip the customization and go directly to the SafeWalk form
    if (widget.meetType == 'SafeWalk') {
      return const SafeWalkForm();
    }
    
    // For all other meet types, show the regular customization page
    final subtypeList = _subtypes[widget.meetType] ?? ['Other'];
    final Color typeColor = _getColorForMeetType(widget.meetType);
    final IconData typeIcon = _getIconForMeetType(widget.meetType);

    // Get theme provider for colors
    final themeProvider = Provider.of<ThemeProvider>(context);
    final customTheme = themeProvider.currentCustomTheme;
    final scaffoldBackground = customTheme?.colorCategories['Background Colors']?['Scaffold Background'] 
        ?? Colors.grey.shade50;
        
    // Create a custom gradient using the meet type color
    final meetTypeGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        typeColor,
        typeColor.withOpacity(0.7),
      ],
    );
    
    return Scaffold(
      backgroundColor: scaffoldBackground,
      body: Container(
        decoration: BoxDecoration(
          gradient: meetTypeGradient,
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
              bottom: 100,
              left: -40,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.05),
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
                            'Customize your Meet',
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
                        'Choose the specific type and add details to make your ${widget.meetType.toLowerCase()} meet perfect.',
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
              height: MediaQuery.of(context).size.height - 180,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Handle bar
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 24),
                        decoration: BoxDecoration(
                          color: customTheme?.colorCategories['UI Elements']?['Divider'] ?? Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    // Meet type header
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: typeColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: typeColor.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: typeColor.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(typeIcon, color: typeColor, size: 28),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.meetType,
                                  style: headerMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Customize your ${widget.meetType} meet',
                                  style: bodySecondary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Subtype selection section
                    const Text(
                      'What kind of meet is this?',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Subtype selection chips
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: subtypeList.map((subtype) {
                        final isSelected = _selectedSubtype == subtype;

                        return Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(25),
                            boxShadow: isSelected ? [
                              BoxShadow(
                                color: typeColor.withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ] : null,
                          ),
                          child: ChoiceChip(
                            label: Text(subtype),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                _selectedSubtype = selected ? subtype : '';
                                _isCustomSubtype = subtype == 'Other' && selected;
                                
                                // Clear custom subtype text when changing selection
                                if (selected && subtype != 'Custom (Specify)' && subtype != 'Other') {
                                  _customSubtypeController.clear();
                                }
                              });
                            },
                            backgroundColor: customTheme?.colorCategories['Background Colors']?['Input Background'] ?? Colors.grey.shade100,
                            selectedColor: typeColor.withOpacity(0.15),
                            side: BorderSide(
                              color: isSelected ? typeColor : customTheme?.colorCategories['UI Elements']?['Divider'] ?? Colors.grey.shade300,
                              width: isSelected ? 2 : 1,
                            ),
                            labelStyle: TextStyle(
                              color: isSelected ? typeColor : customTheme?.colorCategories['Text Colors']?['Text Secondary'] ?? Colors.grey.shade700,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    // Custom subtype input if "Other" is selected OR if it's a Custom meet and "Custom (Specify)" is selected
                    if (_isCustomSubtype || (widget.meetType == 'Custom' && _selectedSubtype == 'Custom (Specify)')) ...[
                      const SizedBox(height: 20),
                      Container(
                        decoration: BoxDecoration(
                          color: customTheme?.colorCategories['Form Colors']?['Input Background'] ?? Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: customTheme?.colorCategories['UI Elements']?['Divider'] ?? Colors.grey.shade200),
                        ),
                        child: TextField(
                          controller: _customSubtypeController,
                          decoration: InputDecoration(
                            labelText: widget.meetType == 'Custom' ? 'Name Your Custom Meet' : 'Specify Meet Type',
                            hintText: widget.meetType == 'Custom' ? 'E.g. Photography Meetup, Chess Club, Coding Club' : 'E.g. Chess Club, Coding Challenge, etc.',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: typeColor, width: 2),
                            ),
                            prefixIcon: Icon(typeIcon, color: typeColor),
                            filled: true,
                            fillColor: Colors.transparent,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          ),
                        ),
                      ),
                    ],
                    
                    const SizedBox(height: 40),
                    
                    // Continue button
                    Container(
                      width: double.infinity,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [typeColor, typeColor.withOpacity(0.8)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: typeColor.withOpacity(0.3),
                            blurRadius: 15,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: () {
                          // Get final meet type based on user selections and input
                          String finalMeetType;
                          
                          // Handle "Custom" meet type
                          if (widget.meetType == 'Custom') {
                            // If "Custom (Specify)" is selected, use the text input (or default if empty)
                            if (_selectedSubtype == 'Custom (Specify)') {
                              finalMeetType = _customSubtypeController.text.trim().isNotEmpty 
                                  ? _customSubtypeController.text.trim()
                                  : 'Custom Meet';
                            } else {
                              // Otherwise use the selected subtype
                              finalMeetType = _selectedSubtype;
                            }
                          } else {
                            // For other meet types, handle "Other" option with custom input
                            finalMeetType = _isCustomSubtype
                                ? _customSubtypeController.text.trim().isNotEmpty 
                                    ? _customSubtypeController.text.trim()
                                    : 'Other'
                                : _selectedSubtype;
                          }
                          
                          // Navigate to the form with the specific meet type
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => CreateMeetForm(meetType: finalMeetType),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Continue to Details',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Color _getColorForMeetType(String meetType) {
    // First try to get theme colors
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final customTheme = themeProvider.currentCustomTheme;
    final primaryColor = customTheme?.colorCategories['Primary Colors']?['Primary Color'];
    final accentColor = customTheme?.colorCategories['Primary Colors']?['Accent Color'];
    
    // Use theme colors for certain types, or fall back to defaults
    switch (meetType) {
      case 'Safety':
        return customTheme?.colorCategories['Status Colors']?['Error'] ?? Colors.red;
      case 'Academic':
        return Colors.blue;
      case 'Social':
        return primaryColor ?? Colors.purple;
      case 'Food':
        return Colors.orange;
      case 'Wellness':
        return Colors.green;
      case 'Event':
        return Colors.amber;
      case 'Custom':
        return accentColor ?? Colors.teal;
      case 'SafeWalk':
        return customTheme?.colorCategories['Status Colors']?['Error'] ?? Colors.redAccent;
      default:
        return Colors.blueGrey;
    }
  }
  
  IconData _getIconForMeetType(String meetType) {
    switch (meetType) {
      case 'Safety':
        return Icons.security;
      case 'Academic':
        return Icons.school;
      case 'Social':
        return Icons.people;
      case 'Food':
        return Icons.restaurant;
      case 'Wellness':
        return Icons.fitness_center;
      case 'Event':
        return Icons.event;
      case 'Custom':
        return Icons.add_circle_outline;
      case 'SafeWalk':
        return Icons.directions_walk;
      default:
        return Icons.group;
    }
  }
}