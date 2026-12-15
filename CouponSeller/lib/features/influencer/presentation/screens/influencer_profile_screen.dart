import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/data/datasources/profile_remote_datasource.dart';
import '../providers/influencer_profile_provider.dart';

/// Creator-facing profile screen (details + logout).
class InfluencerProfileScreen extends ConsumerWidget {
  const InfluencerProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(influencerProfileProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.onSurface,
            size: 20,
          ),
          onPressed: () => context.pop(),
        ),
        title: Text('Creator Profile', style: AppTextStyles.headlineSM),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppColors.onSurface,
              size: 22,
            ),
            onPressed: () => ref.invalidate(influencerProfileProvider),
          ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, _) => _ProfileError(
          message: err.toString(),
          onRetry: () => ref.invalidate(influencerProfileProvider),
        ),
        data: (profile) => _ProfileContent(profile: profile),
      ),
    );
  }
}

class _ProfileContent extends ConsumerStatefulWidget {
  final Map<String, dynamic> profile;

  const _ProfileContent({required this.profile});

  @override
  ConsumerState<_ProfileContent> createState() => _ProfileContentState();
}

class _ProfileContentState extends ConsumerState<_ProfileContent> {
  bool _uploadingPhoto = false;

  Future<void> _pickAndUploadPhoto() async {
    setState(() => _uploadingPhoto = true);
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (photo == null || !mounted) return;

      if (await photo.length() > 5 * 1024 * 1024) {
        _showPhotoMessage('Choose a photo that is 5 MB or smaller.');
        return;
      }
      if (!mounted) return;

      await GetIt.I<ProfileRemoteDatasource>().uploadCreatorPhoto(photo.path);
      if (!mounted) return;

      ref.invalidate(influencerProfileProvider);
      _showPhotoMessage('Profile photo updated.');
    } on FormatException catch (error) {
      _showPhotoMessage(error.message);
    } catch (_) {
      _showPhotoMessage('Could not upload your photo. Please try again.');
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _showPhotoMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final photoUrl = profile['profilePhotoUrl'] as String?;
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;
    const photoPlaceholder = Icon(
      Icons.campaign_outlined,
      color: AppColors.primary,
      size: 44,
    );
    final fullName = profile['fullName'] as String? ?? 'Creator';
    final displayName = profile['displayName'] as String? ?? '';
    final phone = profile['phone'] as String? ?? '';
    final email = profile['email'] as String?;
    final bio = profile['bio'] as String?;
    final upiId = profile['upiId'] as String?;
    final followers = (profile['totalFollowers'] as num?)?.toInt() ?? 0;
    final platforms = (profile['platforms'] as List?)?.cast<String>() ?? const [];
    final status = (profile['status'] ?? 'PENDING').toString();
    final niche = profile['niche']?['name'] as String?;
    final city = profile['city']?['name'] as String?;

    final statusColor = status == 'ACTIVE'
        ? const Color(0xFF2E7D32)
        : const Color(0xFFB26A00);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xxxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Identity header
          Center(
            child: Column(
              children: [
                Container(
                  width: 96,
                  height: 96,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: hasPhoto
                      ? Image.network(
                          photoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => photoPlaceholder,
                        )
                      : photoPlaceholder,
                ),
                TextButton.icon(
                  onPressed: _uploadingPhoto ? null : _pickAndUploadPhoto,
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: Text(
                    _uploadingPhoto
                        ? 'Uploading photo…'
                        : hasPhoto
                        ? 'Change photo'
                        : 'Upload photo',
                  ),
                ),
                const SizedBox(height: 16),
                Text(displayName.isNotEmpty ? displayName : fullName,
                    style: AppTextStyles.headlineMD),
                const SizedBox(height: 4),
                Text(
                  fullName,
                  style: AppTextStyles.bodyMD.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'STATUS: $status',
                    style: AppTextStyles.labelSM.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Creator details
          _InfoCard(
            title: 'Creator Details',
            icon: Icons.auto_awesome_outlined,
            rows: [
              if (niche != null) _InfoField('NICHE', niche),
              if (city != null) _InfoField('CITY', city),
              _InfoField('FOLLOWERS', '$followers'),
              if (platforms.isNotEmpty)
                _InfoField('PLATFORMS', platforms.join(', ')),
              if (bio != null && bio.isNotEmpty) _InfoField('BIO', bio),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          // Contact & payout
          _InfoCard(
            title: 'Contact & Payout',
            icon: Icons.contact_page_outlined,
            rows: [
              _InfoField('MOBILE NUMBER', phone),
              if (email != null && email.isNotEmpty)
                _InfoField('EMAIL', email),
              if (upiId != null && upiId.isNotEmpty) _InfoField('UPI ID', upiId),
            ],
          ),
          const SizedBox(height: 40),

          // Logout
          ElevatedButton.icon(
            onPressed: () async {
              await ref.read(authNotifierProvider.notifier).logout();
              ref.invalidate(influencerProfileProvider);
              if (context.mounted) context.go('/login');
            },
            icon: const Icon(Icons.logout_rounded, size: 20),
            label: const Text('LOGOUT'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFEBEE),
              foregroundColor: const Color(0xFFD32F2F),
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle:
                  AppTextStyles.buttonText.copyWith(letterSpacing: 1.2),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<_InfoField> rows;

  const _InfoCard({
    required this.title,
    required this.icon,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(title, style: AppTextStyles.headlineSM.copyWith(fontSize: 16)),
            ],
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 24),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _InfoField extends StatelessWidget {
  final String label;
  final String value;

  const _InfoField(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.labelSM.copyWith(
            color: AppColors.textSecondary.withValues(alpha: 0.7),
            letterSpacing: 1.1,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 4),
        Text(value, style: AppTextStyles.bodyMD),
      ],
    );
  }
}

class _ProfileError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ProfileError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 64,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 16),
            Text(
              'Could not load your profile.',
              style: AppTextStyles.bodyMD,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTextStyles.bodySM.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
