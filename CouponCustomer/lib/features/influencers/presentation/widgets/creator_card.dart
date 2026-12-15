import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import 'creator_avatar.dart';

class CreatorCard extends StatelessWidget {
  const CreatorCard({super.key, required this.creator, this.onTap});

  final Map<String, dynamic> creator;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final city = (creator['city']?['name'] as String?)?.trim() ?? '';
    final category = (creator['niche']?['name'] as String?)?.trim() ?? '';
    final bio = (creator['bio'] as String?)?.trim() ?? '';
    final followers = creator['totalFollowers'] as num? ?? 0;

    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.18)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CreatorAvatar(
                photoUrl: creator['profilePhotoUrl'] as String?,
                size: 100,
                iconSize: 36,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(creator['displayName'] as String? ?? '',
                        style: AppTextStyles.heading2),
                    const SizedBox(height: 8),
                    _metric(Icons.people_outline,
                        '${NumberFormat.compact().format(followers)} followers'),
                    if (city.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      _metric(Icons.location_on_outlined, city),
                    ],
                    if (bio.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        bio,
                        maxLines: onTap == null ? null : 3,
                        overflow: onTap == null ? null : TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(height: 1.4),
                      ),
                    ],
                    if (category.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          category,
                          style: AppTextStyles.label
                              .copyWith(color: AppColors.primary),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metric(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: AppTextStyles.bodySmall)),
      ],
    );
  }
}
