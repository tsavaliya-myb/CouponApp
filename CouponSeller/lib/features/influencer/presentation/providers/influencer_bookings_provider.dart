import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import '../../../../core/network/api_client.dart';

final influencerBookingsProvider =
    StateNotifierProvider<
      InfluencerBookingsNotifier,
      AsyncValue<List<Map<String, dynamic>>>
    >((ref) {
      return InfluencerBookingsNotifier();
    });

class InfluencerBookingsNotifier
    extends StateNotifier<AsyncValue<List<Map<String, dynamic>>>> {
  InfluencerBookingsNotifier() : super(const AsyncLoading()) {
    fetchBookings();
  }

  Future<void> fetchBookings({bool silent = false}) async {
    if (!silent) state = const AsyncLoading();
    try {
      final apiClient = GetIt.I<ApiClient>();
      final response = await apiClient.client.get('/influencers/me/bookings');
      state = AsyncData(
        List<Map<String, dynamic>>.from(response.data['data'] ?? const []),
      );
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  /// Moves a booking to the next status. Returns true on success.
  Future<bool> updateStatus(String bookingId, String status) async {
    try {
      final apiClient = GetIt.I<ApiClient>();
      await apiClient.client.patch(
        '/influencers/me/bookings/$bookingId',
        data: {'status': status},
      );
      await fetchBookings(silent: true);
      return true;
    } catch (_) {
      return false;
    }
  }
}
