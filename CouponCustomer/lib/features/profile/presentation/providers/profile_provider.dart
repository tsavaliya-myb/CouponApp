import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import '../../data/models/user_model.dart';
import '../../data/models/area_model.dart';
import '../../data/models/user_settings_model.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../../../services/notification_service.dart';

class ProfileNotifier extends AsyncNotifier<UserModel> {
  @override
  Future<UserModel> build() async {
    ref.keepAlive(); // Never dispose — avoids re-fetching on every tab switch
    final repository = GetIt.I<ProfileRepository>();
    final result = await repository.getUser();
    final user = result.fold((f) => throw f.message, (u) => u);
    await _syncPushIdentity(user);
    return user;
  }

  Future<void> updateUser(Map<String, dynamic> data) async {
    final repository = GetIt.I<ProfileRepository>();
    final result = await repository.updateUser(data);
    final user = result.fold((f) => throw f.message, (u) => u);
    await _syncPushIdentity(user);
    state = AsyncData(user);
  }

  /// Keeps OneSignal identity + segmentation tags in sync with the profile.
  /// Runs on every profile load so city/area changes actually reach the
  /// backend's city broadcasts.
  Future<void> _syncPushIdentity(UserModel user) async {
    await GetIt.I<NotificationService>().syncIdentity(
      userId: user.id,
      subscriptionStatus: user.subscriptionStatus,
      phone: user.phone,
      cityId: user.cityId,
      areaId: user.areaId,
    );
  }
}

final profileProvider = AsyncNotifierProvider<ProfileNotifier, UserModel>(
  ProfileNotifier.new,
);

final areasProvider = FutureProvider.family<List<AreaModel>, String>((ref, cityId) async {
  final repository = GetIt.I<ProfileRepository>();
  final result = await repository.getAreas(cityId);
  return result.fold(
    (f) => throw f.message,
    (areas) => areas.where((a) => a.isActive).toList(),
  );
});

final citiesProvider = FutureProvider<List<CityModel>>((ref) async {
  final repository = GetIt.I<ProfileRepository>();
  final result = await repository.getCities();
  return result.fold(
    (f) => throw f.message,
    (cities) => cities.where((c) => c.status == 'ACTIVE').toList(),
  );
});

final userSettingsProvider = FutureProvider<UserSettingsModel>((ref) async {
  final repository = GetIt.I<ProfileRepository>();
  final result = await repository.getUserSettings();
  return result.fold(
    (f) => throw f.message,
    (settings) => settings,
  );
});
