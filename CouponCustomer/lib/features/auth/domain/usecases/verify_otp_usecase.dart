// lib/features/auth/domain/usecases/verify_otp_usecase.dart
import 'package:dartz/dartz.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/error/failures.dart';
import '../../../../services/notification_service.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

@injectable
class VerifyOtpUsecase {
  final AuthRepository _repository;

  const VerifyOtpUsecase(this._repository);

  /// Validates inputs, calls verify-otp API, then on success:
  ///   1. Links this device to the backend userId in OneSignal.
  ///   2. Sets segmentation tags for targeted campaigns.
  Future<Either<Failure, UserEntity>> call({
    required String phone,
    required String otp,
  }) async {
    if (otp.trim().length != 6) {
      return Left(ValidationFailure('OTP must be exactly 6 digits.'));
    }

    final result = await _repository.verifyOtp(
      phone: phone.trim(),
      otp: otp.trim(),
    );

    // On success — link this device to the user in OneSignal.
    // NOTE: fold is awaited so login/tags complete before the caller resumes.
    await result.fold(
      (_) async {}, // failure: nothing to do
      (user) async {
        await GetIt.I<NotificationService>().syncIdentity(
          userId: user.id,
          subscriptionStatus: user.subscriptionStatus,
          phone: user.phone,
          cityId: user.cityId,
          areaId: user.areaId,
        );
      },
    );

    return result;
  }
}
