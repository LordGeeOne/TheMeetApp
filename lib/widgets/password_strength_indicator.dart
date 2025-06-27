import 'package:flutter/material.dart';
import 'package:the_meet_app/utils/password_validator.dart';

class PasswordStrengthIndicator extends StatelessWidget {
  final String password;

  const PasswordStrengthIndicator({
    super.key,
    required this.password,
  });

  @override
  Widget build(BuildContext context) {
    final validation = PasswordValidator.validate(password);
    final theme = Theme.of(context);

    if (password.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            validation.strengthText,
            style: theme.textTheme.bodySmall?.copyWith(
              color: validation.strengthColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 8),
          Row(
            children: List.generate(3, (index) {
              final activePills = (validation.strengthScore * 3).round();
              final isActive = index < activePills;
              
              // Determine color for active pills based on strength level
              Color activeColor;
              if (activePills == 1) {
                activeColor = Colors.red;
              } else if (activePills == 2) {
                activeColor = Colors.orange;
              } else {
                activeColor = Colors.green;
              }
              
              return Container(
                margin: const EdgeInsets.only(left: 4),
                width: 20,
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: isActive 
                      ? activeColor
                      : theme.colorScheme.surfaceContainerHighest,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
