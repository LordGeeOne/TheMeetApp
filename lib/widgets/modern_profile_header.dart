import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/models/user_model.dart';

class ModernProfileHeader extends StatelessWidget {
  final UserModel user;
  final ThemeProvider themeProvider;
  final VoidCallback onEditTapped;
  final VoidCallback onImageTapped;
  final bool isEditing;
  final bool isUploadingImage;

  const ModernProfileHeader({
    super.key,
    required this.user,
    required this.themeProvider,
    required this.onEditTapped,
    required this.onImageTapped,
    required this.isEditing,
    required this.isUploadingImage,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: themeProvider.cardBackgroundColor,
                ),
                child: ClipOval(
                  child: user.photoURL.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: user.photoURL,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(color: themeProvider.cardBackgroundColor),
                          errorWidget: (context, url, error) => Icon(Icons.person, size: 40, color: theme.dividerColor),
                        )
                      : Icon(Icons.person, size: 40, color: theme.dividerColor),
                ),
              ),
              if (isEditing)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: InkWell(
                    onTap: onImageTapped,
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: themeProvider.borderColor,
                      child: Icon(Icons.camera_alt, size: 16, color: themeProvider.iconColor),
                    ),
                  ),
                ),
              if (isUploadingImage)
                Positioned.fill(
                  child: Container(
                    color: Colors.black45,
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName,
                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  style: theme.textTheme.bodySmall?.copyWith(color: themeProvider.secondaryTextColor),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(isEditing ? Icons.check : Icons.edit, color: themeProvider.iconColor),
            onPressed: onEditTapped,
          ),
        ],
      ),
    );
  }
}
