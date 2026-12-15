import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import '../security/token_service.dart';

final userRoleProvider = FutureProvider<String?>((ref) async {
  final tokenService = GetIt.I<TokenService>();
  return await tokenService.getRole();
});

/// True when the stored access token belongs to an influencer (creator).
/// Used to gate seller-only navigation and endpoints.
final isCreatorProvider = FutureProvider<bool>((ref) async {
  final tokenService = GetIt.I<TokenService>();
  final role = await tokenService.getRole();
  return role == 'influencer';
});
