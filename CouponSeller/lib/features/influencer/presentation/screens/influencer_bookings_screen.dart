import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/app_spacing.dart';
import '../providers/influencer_bookings_provider.dart';

/// Creator-facing bookings list. Rendered by the History branch of the shell
/// when the logged-in account has the `influencer` role.
class InfluencerBookingsScreen extends ConsumerWidget {
  const InfluencerBookingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(influencerBookingsProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: bookingsAsync.when(
        data: (bookings) => _buildList(context, ref, bookings),
        loading: () =>
            const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Failed to load bookings', style: AppTextStyles.bodyMD),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () =>
                    ref.read(influencerBookingsProvider.notifier).fetchBookings(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    WidgetRef ref,
    List<Map<String, dynamic>> bookings,
  ) {
    if (bookings.isEmpty) {
      return Center(
        child: Text(
          'No bookings yet.',
          style: AppTextStyles.bodyMD.copyWith(color: AppColors.textSecondary),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () =>
          ref.read(influencerBookingsProvider.notifier).fetchBookings(silent: true),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xxxl,
          AppSpacing.xl,
          AppSpacing.xxxl,
          120, // Bottom Nav Padding
        ),
        itemCount: bookings.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) =>
            _BookingCard(booking: bookings[index]),
      ),
    );
  }
}

class _BookingCard extends ConsumerWidget {
  final Map<String, dynamic> booking;

  const _BookingCard({required this.booking});

  static const _statusColors = <String, Color>{
    'ENQUIRED': Color(0xFFB26A00),
    'ACCEPTED': Color(0xFF0B6BCB),
    'IN_PROGRESS': Color(0xFF5B3FD6),
    'DELIVERED': Color(0xFF2E7D32),
    'CANCELLED': Color(0xFFC62828),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = (booking['status'] ?? 'ENQUIRED').toString();
    final statusColor = _statusColors[status] ?? AppColors.textSecondary;
    final service = booking['service']?['name'] as String? ?? 'Service';
    final user = booking['user'] as Map?;
    final customer = (user?['name'] as String?)?.trim();
    final phone = user?['phone'] as String?;
    final price = (booking['pricePaid'] as num?)?.toDouble() ?? 0;
    final note = booking['userNote'] as String?;
    final createdAt = booking['createdAt'] as String?;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(service, style: AppTextStyles.titleLG),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  status.replaceAll('_', ' '),
                  style: AppTextStyles.labelSM.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            [
              if (customer != null && customer.isNotEmpty) customer else 'Customer',
              if (phone != null && phone.isNotEmpty) phone,
            ].join(' · '),
            style: AppTextStyles.bodySM.copyWith(color: AppColors.textSecondary),
          ),
          if (note != null && note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              note,
              style: AppTextStyles.bodySM.copyWith(color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '₹${price.toStringAsFixed(0)}',
                style: AppTextStyles.headlineSM.copyWith(color: AppColors.primary),
              ),
              const Spacer(),
              if (createdAt != null)
                Text(
                  createdAt.split('T').first,
                  style: AppTextStyles.labelSM.copyWith(
                    color: AppColors.textSecondary.withValues(alpha: 0.6),
                  ),
                ),
            ],
          ),
          if (_actionsFor(status).isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: _actionsFor(status)
                  .map(
                    (action) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: OutlinedButton(
                        onPressed: () => _update(context, ref, action.status),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: action.isDestructive
                              ? AppColors.error
                              : AppColors.primary,
                          side: BorderSide(
                            color: (action.isDestructive
                                    ? AppColors.error
                                    : AppColors.primary)
                                .withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(action.label),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _update(BuildContext context, WidgetRef ref, String status) async {
    final ok = await ref
        .read(influencerBookingsProvider.notifier)
        .updateStatus(booking['id'] as String, status);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update booking. Try again.')),
      );
    }
  }

  List<_BookingAction> _actionsFor(String status) {
    switch (status) {
      case 'ENQUIRED':
        return const [
          _BookingAction('Accept', 'ACCEPTED'),
          _BookingAction('Decline', 'CANCELLED', isDestructive: true),
        ];
      case 'ACCEPTED':
      case 'IN_PROGRESS':
        return const [
          _BookingAction('Mark Delivered', 'DELIVERED'),
          _BookingAction('Cancel', 'CANCELLED', isDestructive: true),
        ];
      default:
        return const [];
    }
  }
}

class _BookingAction {
  final String label;
  final String status;
  final bool isDestructive;

  const _BookingAction(this.label, this.status, {this.isDestructive = false});
}
