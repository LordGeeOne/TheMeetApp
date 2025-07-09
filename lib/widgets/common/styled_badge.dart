import 'package:flutter/material.dart';

class StyledBadge extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String text;
  final bool useMinSize;

  const StyledBadge({
    super.key,
    required this.color,
    required this.icon,
    required this.text,
    this.useMinSize = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: useMinSize
          ? const BoxConstraints(minWidth: 100)
          : const BoxConstraints(),
      padding: EdgeInsets.symmetric(
        horizontal: useMinSize ? 12 : 8,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: color,
            size: 16,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
