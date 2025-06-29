import 'package:flutter/material.dart';

class MessagesViewSwitcher extends StatelessWidget {
  final TabController tabController;

  const MessagesViewSwitcher({
    super.key,
    required this.tabController,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36, // Match explore view switcher height
      child: Stack(
        children: [
          // Tab buttons
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => tabController.animateTo(0),
                  child: Container(
                    height: 36, // Match explore view switcher height
                    alignment: Alignment.center,
                    child: AnimatedBuilder(
                      animation: tabController,
                      builder: (context, child) {
                        final isSelected = tabController.index == 0;
                        return Text(
                          'Meet Chats',
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.white70,
                            fontSize: 13, // Match explore view switcher
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            letterSpacing: 0.3, // Match explore view switcher
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => tabController.animateTo(1),
                  child: Container(
                    height: 36, // Match explore view switcher height
                    alignment: Alignment.center,
                    child: AnimatedBuilder(
                      animation: tabController,
                      builder: (context, child) {
                        final isSelected = tabController.index == 1;
                        return Text(
                          'Direct Messages',
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.white70,
                            fontSize: 13, // Match explore view switcher
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            letterSpacing: 0.3, // Match explore view switcher
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          // Animated indicator
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 2,
            child: AnimatedBuilder(
              animation: tabController,
              builder: (context, child) {
                return CustomPaint(
                  painter: StretchingIndicatorPainter(
                    tabController: tabController,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class StretchingIndicatorPainter extends CustomPainter {
  final TabController tabController;

  StretchingIndicatorPainter({required this.tabController});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    // Get current animation value (0.0 to 1.0)
    final animationValue = tabController.animation?.value ?? tabController.index.toDouble();
    
    // Calculate tab width
    final tabWidth = size.width / 2;
    
    // Calculate stretch based on distance from discrete positions
    final distanceFromCenter = (animationValue - animationValue.round()).abs();
    final stretchFactor = 1.0 + (distanceFromCenter * 0.5);
    
    // Base indicator width
    final baseWidth = tabWidth * 0.3;
    final indicatorWidth = baseWidth * stretchFactor;
    
    // Calculate center positions for each tab
    final tab0Center = tabWidth * 0.5;  // Center of first tab
    final tab1Center = tabWidth * 1.5;  // Center of second tab
    
    // Interpolate between the two centers
    final centerX = tab0Center + (animationValue * (tab1Center - tab0Center));
    
    // Draw the line
    final startX = centerX - (indicatorWidth / 2);
    final endX = centerX + (indicatorWidth / 2);
    
    canvas.drawLine(
      Offset(startX, size.height - 1),
      Offset(endX, size.height - 1),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
