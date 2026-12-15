// lib/features/splash/presentation/screens/splash_screen.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/security/token_service.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );

    _scaleAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
      ),
    );

    _animController.forward();
    _checkAuthAndNavigate();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _checkAuthAndNavigate() async {
    // Minimum splash display time for brand impression
    await Future.delayed(const Duration(milliseconds: 2000));

    if (!mounted) return;

    final tokenService = getIt<TokenService>();
    final loggedIn = await tokenService.isLoggedIn();

    if (!mounted) return;

    if (!loggedIn) {
      context.go('/login');
      return;
    }

    final role = await tokenService.getRole();
    if (!mounted) return;

    // Resolve the real account state so PENDING / REJECTED / SUSPENDED
    // accounts cannot reach the dashboard by simply restarting the app.
    final destination = await _resolveDestination(role);
    if (!mounted) return;

    if (destination.status != null) {
      context.go(destination.path, extra: destination.status);
    } else {
      context.go(destination.path);
    }
  }

  /// Reads the account status from the backend and maps it to a route.
  Future<({String path, String? status})> _resolveDestination(
    String? role,
  ) async {
    final apiClient = getIt<ApiClient>();
    final isInfluencer = role == 'influencer';

    try {
      final response = await apiClient.client.get(
        isInfluencer ? '/influencers/me' : '/sellers/me',
      );
      final data = response.data['data'] as Map<String, dynamic>? ?? {};
      final status = (data['status'] ?? 'PENDING').toString().toUpperCase();

      if (status != 'ACTIVE') {
        return (path: '/approval-pending', status: status);
      }

      return (path: '/dashboard', status: null);
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 401 || code == 403) {
        // Session is no longer valid — force a fresh OTP login.
        await getIt<TokenService>().clearTokens();
        return (path: '/login', status: null);
      }
      // Network/offline: don't lock the user out, let the dashboard retry.
      return (path: '/dashboard', status: null);
    } catch (_) {
      return (path: '/dashboard', status: null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: ScaleTransition(
            scale: _scaleAnim,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo container
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.discount_rounded,
                    size: 48,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Coupon360',
                  style: AppTextStyles.headlineLG.copyWith(
                    color: Colors.white,
                    fontSize: 30,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Seller Portal',
                  style: AppTextStyles.bodyMD.copyWith(
                    color: Colors.white.withValues(alpha: 0.5),
                    letterSpacing: 2.5,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 64),
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Colors.white.withValues(alpha: 0.4),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
