// lib/core/widgets/app_header.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/providers/user_role_provider.dart';
import '../../features/profile/presentation/providers/profile_provider.dart';

class AppHeader extends ConsumerWidget implements PreferredSizeWidget {
  const AppHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final creatorAsync = ref.watch(isCreatorProvider);

    if (creatorAsync.isLoading) {
      return _buildHeader(
        context,
        title: 'Coupon360',
        subtitle: '',
        icon: Icons.store,
        profileRoute: null,
      );
    }

    if (creatorAsync.valueOrNull == true) {
      // Creators have no seller profile, so skip the /sellers/me call.
      return _buildHeader(
        context,
        title: 'Creator Portal',
        subtitle: 'Coupon360',
        icon: Icons.campaign_outlined,
        profileRoute: '/creator-profile',
      );
    }

    final profileState = ref.watch(profileNotifierProvider);
    final businessName =
        profileState.valueOrNull?.businessName ?? 'Coupon360 Seller';
    final cityName = profileState.valueOrNull?.cityName ?? '';

    return _buildHeader(
      context,
      title: businessName,
      subtitle: cityName,
      icon: Icons.store,
      profileRoute: '/profile',
    );
  }

  Widget _buildHeader(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required String? profileRoute,
  }) {
    return SafeArea(
      bottom: false,
      child: Container(
        color: Colors.transparent, // Background will be from Scaffold
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xxxl,
          vertical: AppSpacing.md,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Location Hub Chip
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: AppColors.primary, size: 18),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.bodySM.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      if (subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          style: AppTextStyles.labelSM.copyWith(
                            color: AppColors.textSecondary.withValues(alpha: 0.6),
                            letterSpacing: 0.5,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Profile Avatar — route depends on the account role
            if (profileRoute != null)
              GestureDetector(
                onTap: () => context.push(profileRoute),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(80);
}
