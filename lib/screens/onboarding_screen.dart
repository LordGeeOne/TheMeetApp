import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/pages/login_signup/login_page.dart';
import 'dart:math';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback? onComplete;
  
  const OnboardingScreen({super.key, this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  AnimationController? _animationController;

  // Using consistent colors from the style guide
  final List<Map<String, dynamic>> _onboardingData = [
    {
      'title': 'Connect with Your Campus Community',
      'description': 'Break out of your bubble and discover amazing new people right around you. Join study groups, coffee meetups, and exciting activities with fellow students.',
      'color': const Color(0xFF667eea), // Primary blue from style guide
      'icon': Icons.groups,
    },
    {
      'title': 'Create Memorable Experiences',
      'description': 'Host study sessions, organize campus adventures, or start that club you\'ve always dreamed about. The power is in your hands. Turn your ideas into reality.',
      'color': const Color(0xFF764ba2), // Purple accent from style guide
      'icon': Icons.celebration,
    },
    {
      'title': 'SafeWalk Security System',
      'description': 'Never walk alone at night again. Our SafeWalk feature provides security-monitored walks with real-time tracking and emergency panic button for your safety.',
      'color': const Color(0xFF667eea), // Primary blue
      'icon': Icons.security,
    },
    {
      'title': 'Real-Time Communication',
      'description': 'Stay connected with instant messaging, coordinate plans, and build lasting friendships. Share moments and stay in touch with your new community.',
      'color': const Color(0xFF764ba2), // Purple accent
      'icon': Icons.forum,
    },
    {
      'title': 'Your Social Life Awaits',
      'description': 'Join thousands of students already making connections, creating memories, and building their campus community. Your next best friend is just one meet away.',
      'color': null, // Will be set dynamically from theme
      'icon': Icons.rocket_launch,
      'isLast': true,
    },
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController?.dispose();
    super.dispose();
  }

  void _goToAuthScreen() {
    // Mark onboarding as complete if callback is provided
    if (widget.onComplete != null) {
      widget.onComplete!();
    }
    
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  Widget buildDot({required int index}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300), // Using standard animation duration
      margin: const EdgeInsets.symmetric(horizontal: 4),
      height: 8,
      width: _currentPage == index ? 24 : 8,
      decoration: BoxDecoration(
        color: _currentPage == index 
            ? (_currentPage == _onboardingData.length - 1 
                ? (Provider.of<ThemeProvider>(context).currentCustomTheme?.colorCategories['Primary Colors']?['Primary Color'] ?? 
                   const Color(0xFF667eea))
                : const Color(0xFF667eea)) // Primary blue from style guide for other pages
            : Colors.grey.shade300, // Neutral color from style guide
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_animationController == null) {
      return Scaffold(
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            gradient: Provider.of<ThemeProvider>(context)
                    .currentCustomTheme
                    ?.getLinearGradient('Cards', 'Home Card') ??
                const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF667eea), // Primary blue
                    Color(0xFF764ba2), // Purple accent
                  ],
                ),
          ),
          child: const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 50,
                  height: 50,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 3,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  "Getting your community ready...",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    
    return Scaffold(
      body: AnimatedBuilder(
        animation: _animationController!,
        builder: (context, child) {        return CustomPaint(
          painter: _OnboardingDotsPainter(_animationController!.value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              gradient: _currentPage == _onboardingData.length - 1
                  ? (Provider.of<ThemeProvider>(context)
                          .currentCustomTheme
                          ?.getLinearGradient('Cards', 'Home Card') ??
                      const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF667eea), // Primary blue
                          Color(0xFF764ba2), // Purple accent
                        ],
                      ))
                  : const LinearGradient(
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
                  // Enhanced decorative background elements
                  Positioned(
                    top: -50,
                    right: -50,
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withOpacity(0.15),
                            Colors.white.withOpacity(0.05),
                          ],
                        ),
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
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withOpacity(0.1),
                            Colors.white.withOpacity(0.02),
                          ],
                        ),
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
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withOpacity(0.12),
                            Colors.white.withOpacity(0.03),
                          ],
                        ),
                      ),
                    ),
                  ),
                  
                  // Main content
                  SafeArea(
                    child: Column(
                      children: [
                        // Header with app branding
                        Padding(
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
                              // Always reserve space for the skip button to prevent layout shifts
                              SizedBox(
                                width: 80, // Fixed width to maintain layout
                                child: _currentPage != _onboardingData.length - 1
                                    ? TextButton(
                                        onPressed: _goToAuthScreen,
                                        style: TextButton.styleFrom(
                                          backgroundColor: Colors.white.withOpacity(0.15),
                                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                        ),
                                        child: const Text(
                                          "Skip",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      )
                                    : const SizedBox.shrink(), // Invisible but maintains space
                              ),
                            ],
                          ),
                        ),
                        
                        // Content area
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.only(top: 20),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
                                
                                // Page view content
                                Expanded(
                                  child: PageView.builder(
                                    controller: _pageController,
                                    onPageChanged: (index) {
                                      setState(() {
                                        _currentPage = index;
                                      });
                                    },
                                    itemCount: _onboardingData.length,
                                    itemBuilder: (context, index) {
                                      final data = _onboardingData[index];
                                      // Use theme colors for the last page
                                      Color pageColor;
                                      if (data['isLast'] == true) {
                                        final themeProvider = Provider.of<ThemeProvider>(context);
                                        pageColor = themeProvider.currentCustomTheme?.colorCategories['Primary Colors']?['Primary Color'] ?? 
                                                   const Color(0xFF667eea);
                                      } else {
                                        pageColor = data['color'] ?? const Color(0xFF667eea);
                                      }
                                      
                                      return OnboardingPage(
                                        title: data['title'],
                                        description: data['description'],
                                        color: pageColor,
                                        icon: data['icon'],
                                        isLast: data['isLast'] ?? false,
                                        onGetStarted: _goToAuthScreen,
                                      );
                                    },
                                  ),
                                ),
                                
                                // Bottom section with dots and navigation
                                Padding(
                                  padding: const EdgeInsets.all(24.0),
                                  child: Column(
                                    children: [
                                      // Page indicators
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: List.generate(
                                          _onboardingData.length,
                                          (index) => buildDot(index: index),
                                        ),
                                      ),
                                      
                                      const SizedBox(height: 32),
                                      
                                      // Navigation button
                                      AnimatedContainer(
                                        duration: const Duration(milliseconds: 800),
                                        curve: Curves.easeInOut,
                                        width: double.infinity,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          gradient: _currentPage == _onboardingData.length - 1
                                              ? (Provider.of<ThemeProvider>(context)
                                                      .currentCustomTheme
                                                      ?.getLinearGradient('Cards', 'Home Card') ??
                                                  const LinearGradient(
                                                    begin: Alignment.centerLeft,
                                                    end: Alignment.centerRight,
                                                    colors: [
                                                      Color(0xFF667eea), // Primary blue
                                                      Color(0xFF764ba2), // Purple accent
                                                    ],
                                                  ))
                                              : const LinearGradient(
                                                  begin: Alignment.centerLeft,
                                                  end: Alignment.centerRight,
                                                  colors: [
                                                    Color(0xFF667eea), // Primary blue
                                                    Color(0xFF764ba2), // Purple accent
                                                  ],
                                                ),
                                          borderRadius: BorderRadius.circular(12),
                                          boxShadow: [
                                            BoxShadow(
                                              color: (_currentPage == _onboardingData.length - 1
                                                  ? (Provider.of<ThemeProvider>(context).currentCustomTheme?.colorCategories['Primary Colors']?['Primary Color'] ?? 
                                                     const Color(0xFF667eea))
                                                  : const Color(0xFF667eea)).withOpacity(0.3),
                                              blurRadius: 15,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: ElevatedButton(
                                          onPressed: () {
                                            if (_currentPage == _onboardingData.length - 1) {
                                              _goToAuthScreen();
                                            } else {
                                              _pageController.nextPage(
                                                duration: const Duration(milliseconds: 300),
                                                curve: Curves.easeInOut,
                                              );
                                            }
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.transparent,
                                            shadowColor: Colors.transparent,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                          ),
                                          child: Text(
                                            _currentPage == _onboardingData.length - 1 ? 'Join Your Community' : 'Next',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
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
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class OnboardingPage extends StatelessWidget {
  final String title;
  final String description;
  final Color color;
  final IconData icon;
  final bool isLast;
  final VoidCallback onGetStarted;

  const OnboardingPage({
    super.key,
    required this.title,
    required this.description,
    required this.color,
    required this.icon,
    this.isLast = false,
    required this.onGetStarted,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Enhanced icon with modern styling and subtle animation
          AnimatedContainer(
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
          ),
          
          const SizedBox(height: 40),
          
          // Title with enhanced typography
          Text(
            title,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              height: 1.2,
              letterSpacing: -0.5,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 16),
          
          // Description with improved readability
          Text(
            description,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
              height: 1.5,
              letterSpacing: 0.1,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// Custom painter for animated onboarding background
class _OnboardingDotsPainter extends CustomPainter {
  final double animationValue;

  _OnboardingDotsPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    const dotRadius = 2.5;
    const stepX = 35.0;
    const stepY = 35.0;

    // Create subtle animated dots for onboarding
    for (double x = 0; x < size.width; x += stepX) {
      for (double y = 0; y < size.height; y += stepY) {
        // Calculate distance from center for radius variation
        final centerX = size.width / 2;
        final centerY = size.height / 2;
        final distanceToCenter = sqrt(pow(x - centerX, 2) + pow(y - centerY, 2));
        final maxDistance = sqrt(pow(centerX, 2) + pow(centerY, 2));
        final normalizedDistance = distanceToCenter / maxDistance;
        
        // Create gentle wave animation with distance-based offset
        final waveOffset = (animationValue * 1.5 * pi) + (normalizedDistance * pi * 0.8);
        final dx = x + sin((x / size.width * 1.5 * pi) + waveOffset) * 8;
        final dy = y + cos((y / size.height * 1.5 * pi) + waveOffset) * 8;
        
        // Ensure radius is always positive and subtle
        final radiusVariation = sin(waveOffset) * 0.6;
        final animatedRadius = (dotRadius + radiusVariation).clamp(0.5, 4.0);
        
        // Ensure opacity is always valid and more subtle for onboarding
        final opacityVariation = sin(waveOffset + pi/3) * 0.1;
        final animatedOpacity = (0.15 + opacityVariation).clamp(0.05, 0.25);
        
        final animatedPaint = Paint()
          ..color = Colors.white.withOpacity(animatedOpacity);
        
        // Only draw if coordinates are valid
        if (dx.isFinite && dy.isFinite && animatedRadius > 0) {
          canvas.drawCircle(Offset(dx, dy), animatedRadius, animatedPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _OnboardingDotsPainter oldDelegate) {
    return animationValue != oldDelegate.animationValue;
  }
}
