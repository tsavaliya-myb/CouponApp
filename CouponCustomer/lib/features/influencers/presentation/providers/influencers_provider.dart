import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import '../../../../core/network/api_client.dart';

// A simple class with equality or just a comma separated string.
final customerInfluencersProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, query) async {
  final apiClient = GetIt.I<ApiClient>();
  final params = <String, String>{};
  if (query.isNotEmpty) {
    params['search'] = query;
  }
  final response = await apiClient.client.get('/influencers', queryParameters: params);
  return List<Map<String, dynamic>>.from(response.data['data']);
});

final influencerDetailProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, id) async {
  final apiClient = GetIt.I<ApiClient>();
  final response = await apiClient.client.get('/influencers/$id');
  return response.data['data'] as Map<String, dynamic>;
});

final bookInfluencerServiceProvider = StateNotifierProvider<BookServiceNotifier, AsyncValue<void>>((ref) {
  return BookServiceNotifier();
});

class BookServiceNotifier extends StateNotifier<AsyncValue<void>> {
  BookServiceNotifier() : super(const AsyncData(null));

  Future<bool> book(String serviceId, int coinsToUse, {String? userNote}) async {
    state = const AsyncLoading();
    try {
      final apiClient = GetIt.I<ApiClient>();
      // Backend route is POST /influencers/book; prices, commission and coin
      // compensation are computed server-side from the service record.
      await apiClient.client.post('/influencers/book', data: {
        'serviceId': serviceId,
        'coinsToUse': coinsToUse,
        if (userNote != null && userNote.isNotEmpty) 'userNote': userNote,
      });
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

final customerBookingsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final apiClient = GetIt.I<ApiClient>();
  final response = await apiClient.client.get('/influencers/me/bookings');
  return List<Map<String, dynamic>>.from(response.data['data']);
});
