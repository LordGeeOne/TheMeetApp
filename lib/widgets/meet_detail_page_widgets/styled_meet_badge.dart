import 'package:flutter/material.dart';
import 'dart:ui';

class StyledMeetBadge extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool useMinSize;

  const StyledMeetBadge({
    super.key,
    required this.icon,
    required this.text,
    this.useMinSize = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.15),
        borderRadius: BorderRadius.circular(useMinSize ? 16 : 20),
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: useMinSize ? 0.5 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(useMinSize ? 16 : 20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: useMinSize ? 14 : 18),
              const SizedBox(width: 4),
              Text(
                text,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: useMinSize ? 12 : 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
