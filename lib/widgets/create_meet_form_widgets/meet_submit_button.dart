import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';

class MeetSubmitButton extends StatelessWidget {
  final bool isSubmitting;
  final bool isUploadingImage;
  final VoidCallback onSubmit;
  final String meetType;

  const MeetSubmitButton({
    super.key,
    required this.isSubmitting,
    required this.isUploadingImage,
    required this.onSubmit,
    required this.meetType,
  });

  // Get color based on meet type - exactly matching the approach in CreateMeetPage
  Color _getMeetTypeColor(BuildContext context) {
    // First try to get theme colors
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final customTheme = themeProvider.currentCustomTheme;
    final primaryColor = customTheme?.colorCategories['Primary Colors']?['Primary Color'];
    final accentColor = customTheme?.colorCategories['Primary Colors']?['Accent Color'];
    
    // Extract the main meet type from any subtype (normalizing the input)
    String mainType = meetType;
    if (meetType.contains('/')) {
      mainType = meetType.split('/')[0].trim();
    }
    
    // Use theme colors for certain types, or fall back to defaults
    switch (mainType.toLowerCase()) {
      case 'safety':
        return customTheme?.colorCategories['Status Colors']?['Error'] ?? Colors.red;
      case 'academic':
      case 'study':
        return Colors.blue;
      case 'social':
        return primaryColor ?? Colors.purple;
      case 'food':
      case 'meal':
        return Colors.orange;
      case 'wellness':
        return Colors.green;
      case 'event':
        return Colors.amber;
      case 'custom':
        return accentColor ?? Colors.teal;
      case 'safewalk':
        return customTheme?.colorCategories['Status Colors']?['Error'] ?? Colors.redAccent;
      default:
        // Check if it's a subtype by parsing the string further
        if (meetType.toLowerCase().contains('study') ||
            meetType.toLowerCase().contains('academic') ||
            meetType.toLowerCase().contains('research') ||
            meetType.toLowerCase().contains('tutoring') ||
            meetType.toLowerCase().contains('book club')) {
          return Colors.blue;
        } else if (meetType.toLowerCase().contains('social') ||
                  meetType.toLowerCase().contains('coffee chat') ||
                  meetType.toLowerCase().contains('friend') ||
                  meetType.toLowerCase().contains('game') ||
                  meetType.toLowerCase().contains('networking')) {
          return primaryColor ?? Colors.purple;
        } else if (meetType.toLowerCase().contains('food') ||
                  meetType.toLowerCase().contains('meal') ||
                  meetType.toLowerCase().contains('restaurant') ||
                  meetType.toLowerCase().contains('potluck')) {
          return Colors.orange;
        } else if (meetType.toLowerCase().contains('wellness') ||
                  meetType.toLowerCase().contains('workout') ||
                  meetType.toLowerCase().contains('hiking') ||
                  meetType.toLowerCase().contains('sports') ||
                  meetType.toLowerCase().contains('meditation') ||
                  meetType.toLowerCase().contains('yoga')) {
          return Colors.green;
        } else if (meetType.toLowerCase().contains('event') ||
                  meetType.toLowerCase().contains('concert') ||
                  meetType.toLowerCase().contains('campus event') ||
                  meetType.toLowerCase().contains('party') ||
                  meetType.toLowerCase().contains('cultural')) {
          return Colors.amber;
        } else if (meetType.toLowerCase().contains('safewalk') ||
                  meetType.toLowerCase().contains('walk') ||
                  meetType.toLowerCase().contains('escort')) {
          return customTheme?.colorCategories['Status Colors']?['Error'] ?? Colors.redAccent;
        }
        // Final fallback
        return primaryColor ?? Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get the meet type color
    final Color mainColor = _getMeetTypeColor(context);
    
    // Create a slightly darker version for gradient effect
    final Color secondaryColor = HSLColor.fromColor(mainColor)
      .withLightness((HSLColor.fromColor(mainColor).lightness - 0.1).clamp(0.0, 1.0))
      .toColor();
    
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [mainColor, secondaryColor],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: mainColor.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: (isSubmitting || isUploadingImage) ? null : onSubmit,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: isSubmitting || isUploadingImage
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isUploadingImage ? 'Uploading Image...' : 'Creating Meet...',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              )
            : Text(
                'Create $meetType Meet',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }
}
