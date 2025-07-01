# TheMeetApp Style Guide

## Overview
This document defines the design system and style guidelines for TheMeetApp, ensuring consistency across all UI components and screens. The style system is based on modern, minimal design principles with a focus on usability and visual hierarchy.

## Table of Contents
1. [Color System](#color-system)
2. [Typography](#typography)
3. [Spacing & Layout](#spacing--layout)
4. [Components](#components)
5. [Animations](#animations)
6. [Gradients & Effects](#gradients--effects)
7. [Usage Guidelines](#usage-guidelines)

---

## Color System

### Primary Colors
```dart
// Brand Blue
const Color primaryBlue = Color(0xFF667eea);

// Purple Accent
const Color purpleAccent = Color(0xFF764ba2);

// Background gradient
const LinearGradient primaryGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
);
```

### Neutral Colors
```dart
// Text colors
const Color textPrimary = Colors.black87;
const Color textSecondary = Colors.grey.shade600;
const Color textMuted = Colors.grey.shade500;

// Border colors
const Color borderDefault = Colors.grey.shade200;
const Color borderFocused = Color(0xFF667eea);

// Background colors
const Color backgroundLight = Colors.grey.shade50;
const Color backgroundWhite = Colors.white;
```

### Semantic Colors
```dart
// Error colors
const Color errorBackground = Colors.red.shade50;
const Color errorBorder = Colors.red.shade200;
const Color errorText = Colors.red.shade700;

// Success colors (to be used for validation feedback)
const Color successGreen = Colors.green.shade600;
const Color successBackground = Colors.green.shade50;
```

### Alpha/Opacity Values
```dart
// Common opacity values for consistency
const double opacityLight = 0.05;
const double opacityMedium = 0.08;
const double opacityDark = 0.1;
const double shadowOpacity = 0.3;
```

---

## Typography

### Font Family
- **Primary**: Montserrat (Variable Font)
- **Fallback**: System default

### Text Styles

#### Headers
```dart
// Large header (Login/SignUp titles)
const TextStyle headerLarge = TextStyle(
  fontSize: 28,
  fontWeight: FontWeight.bold,
  color: Colors.black87,
  height: 1.2,
);

// Medium header (Section titles)
const TextStyle headerMedium = TextStyle(
  fontSize: 22,
  fontWeight: FontWeight.w600,
  color: Colors.black87,
  height: 1.3,
);
```

#### Body Text
```dart
// Primary body text
const TextStyle bodyPrimary = TextStyle(
  fontSize: 16,
  color: Colors.grey.shade600,
  height: 1.4,
);

// Secondary body text
const TextStyle bodySecondary = TextStyle(
  fontSize: 14,
  color: Colors.grey.shade500,
  height: 1.4,
);
```

#### Form Labels
```dart
// Input field labels
const TextStyle labelStyle = TextStyle(
  color: Colors.grey.shade500,
  fontSize: 14,
  fontWeight: FontWeight.w400,
);
```

#### Button Text
```dart
// Primary button text
const TextStyle buttonPrimary = TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.w600,
  color: Colors.white,
);

// Secondary button text
const TextStyle buttonSecondary = TextStyle(
  fontSize: 14,
  fontWeight: FontWeight.w500,
  color: Color(0xFF667eea),
);
```

#### Onboarding Text Styles
```dart
// Onboarding page title
const TextStyle onboardingTitle = TextStyle(
  fontSize: 28,
  fontWeight: FontWeight.bold,
  color: Colors.black87,
  height: 1.2,
  letterSpacing: -0.5, // Tighter letter spacing for modern look
);

// Onboarding page description
const TextStyle onboardingDescription = TextStyle(
  fontSize: 16,
  color: Colors.grey.shade600,
  height: 1.5, // Increased line height for better readability
  letterSpacing: 0.1, // Slight letter spacing for clarity
);

// App branding text
const TextStyle appBrandingText = TextStyle(
  color: Colors.white,
  fontSize: 28,
  fontWeight: FontWeight.bold,
  letterSpacing: -0.5,
);
```

---

## Spacing & Layout

### Spacing Scale
```dart
// Base spacing unit: 4dp
const double spaceXs = 4.0;   // Extra small
const double spaceSm = 8.0;   // Small
const double spaceMd = 12.0;  // Medium
const double spaceLg = 16.0;  // Large
const double spaceXl = 20.0;  // Extra large
const double space2xl = 24.0; // 2x Extra large
const double space3xl = 32.0; // 3x Extra large
const double space4xl = 40.0; // 4x Extra large
```

### Border Radius
```dart
// Standard border radius values
const double radiusSmall = 8.0;
const double radiusMedium = 12.0;
const double radiusLarge = 16.0;
const double radiusXLarge = 20.0;
```

### Container Dimensions
```dart
// Standard button height
const double buttonHeight = 52.0;

// Handle bar (bottom sheet indicator)
const double handleBarWidth = 40.0;
const double handleBarHeight = 4.0;

// Icon sizes
const double iconSmall = 16.0;
const double iconMedium = 20.0;
const double iconLarge = 24.0;
```

---

## Components

### Form Fields

#### Input Decoration
```dart
InputDecoration getStandardInputDecoration({
  required String labelText,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    labelText: labelText,
    labelStyle: const TextStyle(
      color: Colors.grey.shade500,
      fontSize: 14,
    ),
    contentPadding: const EdgeInsets.symmetric(
      vertical: 16, 
      horizontal: 16
    ),
    suffixIcon: suffixIcon,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.grey.shade200),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.grey.shade200),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF667eea), width: 2),
    ),
    filled: true,
    fillColor: Colors.grey.shade50,
  );
}
```

### Buttons

#### Primary Button
```dart
Widget buildPrimaryButton({
  required String text,
  required VoidCallback? onPressed,
  bool isLoading = false,
}) {
  return Container(
    width: double.infinity,
    height: 52,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0xFF667eea), Color(0xFF764ba2)],
      ),
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF667eea).withOpacity(0.3),
          blurRadius: 15,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.transparent,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: isLoading
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
          : Text(
              text,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
    ),
  );
}
```

#### Text Button
```dart
Widget buildTextButton({
  required String text,
  required VoidCallback onPressed,
}) {
  return TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 12),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Color(0xFF667eea),
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}
```

### Cards & Containers

#### Foreground Card
```dart
Container buildForegroundCard({required Widget child}) {
  return Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.1),
          blurRadius: 20,
          offset: const Offset(0, -5),
        ),
      ],
    ),
    child: child,
  );
}
```

#### Error Container
```dart
Widget buildErrorContainer({required String message}) {
  return Container(
    padding: const EdgeInsets.all(12),
    margin: const EdgeInsets.only(bottom: 16),
    decoration: BoxDecoration(
      color: Colors.red.shade50,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Colors.red.shade200),
    ),
    child: Text(
      message,
      style: TextStyle(color: Colors.red.shade700),
      textAlign: TextAlign.center,
    ),
  );
}
```

### Handle Bar
```dart
Widget buildHandleBar() {
  return Center(
    child: Container(
      width: 40,
      height: 4,
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}
```

---

## Animations

### Animation Duration
```dart
// Standard animation durations
const Duration animationFast = Duration(milliseconds: 200);
const Duration animationMedium = Duration(milliseconds: 300);
const Duration animationSlow = Duration(milliseconds: 500);
const Duration animationBackground = Duration(seconds: 8);
```

### Animated Background Dots
```dart
class AnimatedDotsPainter extends CustomPainter {
  final double animationValue;
  final List<Dot> dots;

  AnimatedDotsPainter(this.animationValue) : dots = _generateDots();

  static List<Dot> _generateDots() {
    final Random random = Random(42); // Fixed seed for consistency
    return List.generate(15, (index) {
      return Dot(
        x: random.nextDouble(),
        y: random.nextDouble(),
        radius: 2 + random.nextDouble() * 4, // 2-6 pixel radius
        speed: 0.3 + random.nextDouble() * 0.4, // 0.3-0.7 speed
        opacity: 0.3 + random.nextDouble() * 0.4, // 0.3-0.7 opacity
      );
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    
    for (final dot in dots) {
      final progress = (animationValue * dot.speed) % 1.0;
      final x = (dot.x * size.width + progress * size.width * 0.1) % size.width;
      final y = (dot.y * size.height + progress * size.height * 0.05) % size.height;
      
      // Clamp values to prevent assertion errors
      final clampedRadius = dot.radius.clamp(0.0, 10.0);
      final clampedOpacity = dot.opacity.clamp(0.0, 1.0);
      
      paint.color = Colors.white.withOpacity(clampedOpacity);
      canvas.drawCircle(
        Offset(x.clamp(0.0, size.width), y.clamp(0.0, size.height)),
        clampedRadius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class Dot {
  final double x, y, radius, speed, opacity;
  
  const Dot({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.opacity,
  });
}
```

---

## Gradients & Effects

### Primary Gradient
```dart
const LinearGradient primaryGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
);

const LinearGradient buttonGradient = LinearGradient(
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
);
```

### Shadow Effects
```dart
// Card shadow
List<BoxShadow> cardShadow = [
  BoxShadow(
    color: Colors.black.withOpacity(0.1),
    blurRadius: 20,
    offset: const Offset(0, -5),
  ),
];

// Button shadow
List<BoxShadow> buttonShadow = [
  BoxShadow(
    color: const Color(0xFF667eea).withOpacity(0.3),
    blurRadius: 15,
    offset: const Offset(0, 4),
  ),
];
```

### Decorative Elements
```dart
// Background decorative circles
Widget buildDecorativeCircle({
  required double size,
  required double opacity,
  required Alignment alignment,
}) {
  return Positioned.fill(
    child: Align(
      alignment: alignment,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(opacity),
        ),
      ),
    ),
  );
}
```

---

## Usage Guidelines

### Do's ✅
- Use consistent spacing from the spacing scale
- Apply the primary gradient for main interactive elements
- Use the defined color palette for consistency
- Implement smooth animations with standard durations
- Apply proper visual hierarchy with typography styles
- Use the standard border radius values
- Implement proper error states with semantic colors

### Don'ts ❌
- Don't create custom colors outside the defined palette
- Don't use arbitrary spacing values
- Don't mix different border radius values in the same component
- Don't use animations longer than 500ms for micro-interactions
- Don't override the standard component styles without good reason
- Don't ignore the visual hierarchy defined in typography

### Accessibility Considerations
- Ensure sufficient color contrast ratios (minimum 4.5:1 for normal text)
- Provide alternative text for interactive elements
- Use semantic colors for error states
- Maintain focus indicators on interactive elements
- Ensure touch targets are at least 48dp in size

### Responsive Design
- Use flexible layouts with proper constraints
- Apply consistent padding across different screen sizes
- Scale font sizes appropriately for different devices
- Ensure interactive elements remain accessible on small screens

---

## Implementation Notes

### File Structure
```
lib/
├── styles/
│   ├── app_colors.dart         # Color definitions
│   ├── app_text_styles.dart    # Typography styles
│   ├── app_dimensions.dart     # Spacing and sizing
│   └── app_decorations.dart    # Common decorations
├── widgets/
│   ├── common/
│   │   ├── primary_button.dart
│   │   ├── text_input_field.dart
│   │   └── error_container.dart
│   └── backgrounds/
│       └── animated_dots_background.dart
```

### Current Implementation
```
lib/screens/login_screens/
├── login_background.dart       # Animated background with dots
└── login_foreground.dart       # Form components and styling
```

### Future Enhancements
- Add dark mode support with corresponding color palette
- Implement theme switching functionality
- Add support for custom themes/branding
- Create reusable component library
- Add motion design system for complex animations

---

*Last updated: December 2024*
*Version: 1.0.0*

## Typography

### Font Weights and Sizes
```dart
// App title/branding
const TextStyle appTitle = TextStyle(
  color: Colors.white,
  fontSize: 28,
  fontWeight: FontWeight.bold,
  letterSpacing: -0.5,
);

// Button text
const TextStyle buttonText = TextStyle(
  color: Colors.white,
  fontSize: 14,
  fontWeight: FontWeight.w600,
);

// Form field labels and text
const TextStyle formFieldLabel = TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.w500,
  color: formFieldText,
);

// Primary action buttons
const TextStyle primaryButtonText = TextStyle(
  color: Colors.white,
  fontSize: 16,
  fontWeight: FontWeight.w600,
);
```

## Background Animations

### Animated Dots System
The animated background uses a custom painter with the following specifications:

```dart
// Dot properties
const double dotRadius = 3.0;
const double stepX = 30.0;
const double stepY = 30.0;

// Animation properties
const Duration animationDuration = Duration(seconds: 8);
const double waveAmplitude = 10.0;
const double radiusVariation = 0.8;
const double opacityVariation = 0.15;

// Opacity ranges
const double minOpacity = 0.05;
const double maxOpacity = 0.4;
const double baseOpacity = 0.2;

// Radius ranges
const double minRadius = 0.5;
const double maxRadius = 6.0;
```

### Geometric Overlay Elements
Background decorative elements follow these patterns:

```dart
// Large decorative circle (top-right)
Container(
  width: 200,
  height: 200,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    color: Colors.white.withOpacity(0.1),
  ),
)

// Medium decorative circle (top-left)
Container(
  width: 120,
  height: 120,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    color: Colors.white.withOpacity(0.05),
  ),
)

// Medium decorative circle (bottom-right)
Container(
  width: 150,
  height: 150,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    color: Colors.white.withOpacity(0.08),
  ),
)
```

### Positioning Guidelines
- Decorative elements should be partially off-screen (-30 to -50 pixels)
- Use staggered opacity values (0.05, 0.08, 0.1) for depth
- Vary sizes (120, 150, 200) for visual interest

## Form Components

### Input Field Styling
```dart
// Standard input decoration
InputDecoration(
  labelText: "Field Label",
  hintText: "Placeholder text",
  filled: true,
  fillColor: Color(0xFFF8F9FA),
  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: Color(0xFFE9ECEF)),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: Color(0xFFE9ECEF)),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: primaryBlue, width: 2),
  ),
)
```

### Button Styling
```dart
// Primary button style
ElevatedButton.styleFrom(
  backgroundColor: Colors.transparent,
  foregroundColor: Colors.white,
  shadowColor: Colors.transparent,
  padding: EdgeInsets.symmetric(vertical: 16),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  ),
).copyWith(
  backgroundColor: WidgetStateProperty.all(Colors.transparent),
)

// Button container with gradient
Container(
  decoration: BoxDecoration(
    gradient: primaryGradient,
    borderRadius: BorderRadius.circular(12),
  ),
  child: // Button content
)

// Secondary button (toggle)
TextButton.styleFrom(
  backgroundColor: Colors.white.withOpacity(0.15),
  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(20),
  ),
)
```

### Icon Guidelines
```dart
// Password visibility icons
const IconData visibilityOn = Icons.visibility_outlined;
const IconData visibilityOff = Icons.visibility_off_outlined;

// Icon color in forms
const Color formIconColor = Color(0xFF6C757D);
```

## Layout Patterns

### Container Specifications
```dart
// Foreground container
Container(
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.only(
      topLeft: Radius.circular(32),
      topRight: Radius.circular(32),
    ),
  ),
)

// Fade overlay
Container(
  height: 40,
  decoration: BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.transparent,
        Colors.white,
      ],
    ),
    borderRadius: BorderRadius.only(
      topLeft: Radius.circular(32),
      topRight: Radius.circular(32),
    ),
  ),
)
```

### Spacing Guidelines
```dart
// Standard spacing values
const double spacingXSmall = 8.0;
const double spacingSmall = 16.0;
const double spacingMedium = 24.0;
const double spacingLarge = 32.0;
const double spacingXLarge = 40.0;
const double spacingXXLarge = 60.0;

// Form field spacing
const double fieldSpacing = 20.0;

// Header spacing
const double headerTopSpacing = 60.0;
const double headerBottomSpacing = 40.0;
```

### Padding Standards
```dart
// Screen horizontal padding
const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: 24.0);

// Form container padding
const EdgeInsets formPadding = EdgeInsets.all(24.0);

// Input field content padding
const EdgeInsets fieldContentPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 16);

// Button padding
const EdgeInsets buttonPadding = EdgeInsets.symmetric(vertical: 16);
```

## Animation Guidelines

### Duration Standards
```dart
const Duration fastAnimation = Duration(milliseconds: 200);
const Duration normalAnimation = Duration(milliseconds: 300);
const Duration slowAnimation = Duration(milliseconds: 500);
const Duration backgroundAnimation = Duration(seconds: 8);
```

### Animation Curves
```dart
// Standard curve for UI transitions
const Curve standardCurve = Curves.easeInOut;

// Bounce curve for interactive elements
const Curve bounceCurve = Curves.elasticOut;

// Smooth curve for background animations
const Curve smoothCurve = Curves.linear;
```

### Wave Animation Formula
```dart
// For creating wave-based animations
final waveOffset = (animationValue * 2 * pi) + (normalizedDistance * pi);
final dx = x + sin((x / size.width * 2 * pi) + waveOffset) * waveAmplitude;
final dy = y + cos((y / size.height * 2 * pi) + waveOffset) * waveAmplitude;
```

## Usage Examples

### Creating a Consistent Background
```dart
class MyScreenBackground extends StatefulWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _AnimatedDotsPainter(animationValue),
      child: Container(
        decoration: const BoxDecoration(gradient: primaryGradient),
        child: Stack(
          children: [
            // Add geometric overlays using the positioning guidelines
            // Add your content here
          ],
        ),
      ),
    );
  }
}
```

### Creating Consistent Form Fields
```dart
TextFormField(
  decoration: InputDecoration(
    labelText: "Your Label",
    hintText: "Your hint",
    filled: true,
    fillColor: formFieldBackground,
    contentPadding: fieldContentPadding,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: formFieldBorder),
    ),
    // ... other border states
  ),
)
```

### Creating Consistent Buttons
```dart
Container(
  width: double.infinity,
  decoration: BoxDecoration(
    gradient: primaryGradient,
    borderRadius: BorderRadius.circular(12),
  ),
  child: ElevatedButton(
    onPressed: onPressed,
    style: ElevatedButton.styleFrom(
      backgroundColor: Colors.transparent,
      shadowColor: Colors.transparent,
      padding: buttonPadding,
    ),
    child: Text("Button Text", style: primaryButtonText),
  ),
)
```

## Onboarding Components

#### Icon Container
```dart
Container buildIconContainer({
  required IconData icon,
  required Color color,
}) {
  return Container(
    width: 120,
    height: 120,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          color.withOpacity(0.1),
          color.withOpacity(0.05),
        ],
      ),
      border: Border.all(
        color: color.withOpacity(0.2),
        width: 2,
      ),
    ),
    child: Icon(
      icon, 
      size: 56, 
      color: color,
    ),
  );
}
```

#### Enhanced Icon Container
```dart
Container buildEnhancedIconContainer({
  required IconData icon,
  required Color color,
}) {
  return AnimatedContainer(
    duration: const Duration(milliseconds: 500),
    width: 120,
    height: 120,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [
          color.withOpacity(0.15),
          color.withOpacity(0.05),
          Colors.transparent,
        ],
      ),
      border: Border.all(
        color: color.withOpacity(0.3),
        width: 2,
      ),
      boxShadow: [
        BoxShadow(
          color: color.withOpacity(0.2),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.1),
            Colors.white.withOpacity(0.05),
          ],
        ),
      ),
      child: Icon(
        icon, 
        size: 56, 
        color: color,
      ),
    ),
  );
}
```

#### Page Indicators
```dart
Widget buildPageIndicator({
  required int index,
  required int currentPage,
}) {
  return AnimatedContainer(
    duration: const Duration(milliseconds: 300),
    margin: const EdgeInsets.symmetric(horizontal: 4),
    height: 8,
    width: currentPage == index ? 24 : 8,
    decoration: BoxDecoration(
      color: currentPage == index 
          ? const Color(0xFF667eea) // Primary blue
          : Colors.grey.shade300, // Neutral
      borderRadius: BorderRadius.circular(4),
    ),
  );
}
```

#### Onboarding Layout
```dart
// Content spacing for onboarding pages
const EdgeInsets onboardingPagePadding = EdgeInsets.symmetric(
  horizontal: 24, 
  vertical: 32
);

// Icon to title spacing
const double iconTitleSpacing = 40.0;

// Title to description spacing  
const double titleDescriptionSpacing = 16.0;

// Bottom section spacing
const double bottomSectionSpacing = 32.0;
```

## Best Practices

1. **Consistency**: Always use the defined color constants and spacing values
2. **Accessibility**: Ensure sufficient contrast ratios for text readability
3. **Performance**: Limit complex animations and use `RepaintBoundary` when needed
4. **Responsive**: Test layouts on different screen sizes
5. **Maintenance**: Update this guide when introducing new design patterns

## File Structure

Create a `lib/theme/` directory with the following files:
- `colors.dart` - All color constants
- `text_styles.dart` - Typography definitions
- `dimensions.dart` - Spacing and sizing constants
- `decorations.dart` - Common decorations and borders
- `animations.dart` - Animation duration and curve constants

This ensures all styling is centralized and easily maintainable across the application.

---

## Background Patterns

#### Consistent Background Styling
All screens should use the same background pattern for consistency:

```dart
Widget buildStyledBackground({required Widget child}) {
  return Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF667eea), // Primary blue
          Color(0xFF764ba2), // Purple accent
        ],
      ),
    ),
    child: Stack(
      children: [
        // Decorative elements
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
        child,
      ],
    ),
  );
}
```

#### Header Component
```dart
Widget buildAppHeader({
  Widget? rightWidget,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          "TheMeetApp",
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        rightWidget ?? const SizedBox.shrink(),
      ],
    ),
  );
}
```

### Layout Stability Patterns

#### Preventing Layout Shifts
To prevent unwanted layout shifts when conditionally showing/hiding UI elements, always reserve space:

```dart
// ❌ Wrong - causes layout shifts
Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Text("Title"),
    if (condition) ActionButton(),
  ],
)

// ✅ Correct - maintains stable layout
Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Text("Title"),
    SizedBox(
      width: 80, // Fixed width to maintain layout
      child: condition 
          ? ActionButton()
          : const SizedBox.shrink(),
    ),
  ],
)
```

#### Conditional Button Visibility
```dart
Widget buildConditionalButton({
  required bool showButton,
  required VoidCallback onPressed,
  required String text,
  double width = 80,
}) {
  return SizedBox(
    width: width,
    child: showButton
        ? TextButton(
            onPressed: onPressed,
            style: TextButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.15),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          )
        : const SizedBox.shrink(),
  );
}
```
