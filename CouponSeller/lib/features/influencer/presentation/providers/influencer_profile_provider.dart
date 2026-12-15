import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import '../../../../core/network/api_client.dart';

/// Loads the creator's own profile from `/influencers/me`.
final influencerProfileProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
      final apiClient = GetIt.I<ApiClient>();
      final response = await apiClient.client.get('/influencers/me');
      return Map<String, dynamic>.from(response.data['data'] as Map);
    });
