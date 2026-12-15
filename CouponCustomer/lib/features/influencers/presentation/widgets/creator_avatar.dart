import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class CreatorAvatar extends StatelessWidget {
  const CreatorAvatar({
    super.key,
    required this.photoUrl,
    required this.size,
    required this.iconSize,
  });

  final String? photoUrl;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl;
    final placeholder = Icon(
      Icons.person,
      color: AppColors.primary,
      size: iconSize,
    );

    return Container(
      width: size,
      height: size * 1.25,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: url == null || url.isEmpty
          ? placeholder
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => placeholder,
            ),
    );
  }
}
