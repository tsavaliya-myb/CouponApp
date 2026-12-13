// lib/services/notification_service.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

// ---------------------------------------------------------------------------
// Payment request data model — populated from OneSignal additional_data
// ---------------------------------------------------------------------------

class PaymentRequestData {
  final double finalAmount;
  final double discountAmount;
  final double billAmount;
  final String sellerName;
  final String redemptionId;
  final String? sellerUpiId; // null = seller hasn't set a UPI ID
  final int coinsUsed;       // coins applied to this transaction (0 if none)

  const PaymentRequestData({
    required this.finalAmount,
    required this.discountAmount,
    required this.billAmount,
    required this.sellerName,
    required this.redemptionId,
    this.sellerUpiId,
    this.coinsUsed = 0,
  });

  factory PaymentRequestData.fromMap(Map<String, dynamic> data) {
    return PaymentRequestData(
      finalAmount:    double.tryParse(data['finalAmount']?.toString()    ?? '') ?? 0,
      discountAmount: double.tryParse(data['discountAmount']?.toString() ?? '') ?? 0,
      billAmount:     double.tryParse(data['billAmount']?.toString()     ?? '') ?? 0,
      sellerName:     data['sellerName']?.toString()  ?? 'Seller',
      redemptionId:   data['redemptionId']?.toString() ?? '',
      sellerUpiId:    data['sellerUpiId']?.toString(), // null if not present
      coinsUsed:      int.tryParse(data['coinsUsed']?.toString() ?? '0') ?? 0,
    );
  }
}

/// OneSignal v5 push notification service.
///
/// Lifecycle:
///   1. [init]              → called in main() before runApp(). Initialises OneSignal.
///   2. [requestPermission] → called after login with a rationale bottom sheet.
///   3. [syncIdentity]      → links device to backend userId, sets tags and
///                            pushes the subscription id to the backend.
///   4. [logout]            → dissociates device from user on sign-out.
///
/// Deep-link routing:
///   Backend sends `additional_data` with a `route` key (e.g. "/coupons").
///   The click listener navigates via [navigatorKey] wired into app.dart's GoRouter.
///
/// Payment popup:
///   Backend sends `additional_data` with `type: "payment_request"`.
///   Foreground: banner is suppressed, event emitted to [paymentRequestStream].
///   Background: notification click emits to [paymentRequestStream] for app.dart to handle.
class NotificationService {
  final String _appId;
  final Logger _log = Logger();

  /// Called with the OneSignal subscription id so the backend can store it
  /// (admin reporting / manual targeting). Injected by DI to avoid a
  /// service → network dependency cycle.
  final Future<void> Function(String subscriptionId)? _onSubscriptionId;

  NotificationService(
    this._appId, {
    Future<void> Function(String subscriptionId)? onSubscriptionId,
  }) : _onSubscriptionId = onSubscriptionId;

  /// Build flavour used for the `env` segmentation tag.
  static String get _env => kReleaseMode ? 'prod' : 'dev';

  // ---------------------------------------------------------------------------
  // Global navigator key — wire this into GoRouter in app.dart
  // ---------------------------------------------------------------------------

  /// Wire this into GoRouter:
  ///   final _router = GoRouter(navigatorKey: NotificationService.navigatorKey, ...);
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'rootNavigator');

  // ---------------------------------------------------------------------------
  // Payment request stream — app.dart listens to show bottom sheet
  // ---------------------------------------------------------------------------

  static final StreamController<PaymentRequestData> paymentRequestStream =
      StreamController<PaymentRequestData>.broadcast();

  void _emitPaymentRequest(Map<String, dynamic> data) {
    try {
      final payload = PaymentRequestData.fromMap(data);
      paymentRequestStream.add(payload);
      _log.i('[NotificationService] PaymentRequest emitted: ₹${payload.finalAmount} at ${payload.sellerName}');
    } catch (e) {
      _log.e('[NotificationService] Failed to parse payment_request data', error: e);
    }
  }

  // ---------------------------------------------------------------------------
  // Init — call before runApp()
  // ---------------------------------------------------------------------------

  Future<void> init() async {
    // Enable verbose logging in debug builds only
    assert(() {
      OneSignal.Debug.setLogLevel(OSLogLevel.verbose);
      return true;
    }());

    OneSignal.initialize(_appId);

    // If permission was already granted on a previous launch, make sure this
    // device is opted in — otherwise OneSignal keeps it out of the audience.
    if (OneSignal.Notifications.permission) {
      OneSignal.User.pushSubscription.optIn();
    }

    // Always display notification banners even when app is in foreground,
    // EXCEPT for payment_request type — those become in-app bottom sheets.
    OneSignal.Notifications.addForegroundWillDisplayListener(
      (OSNotificationWillDisplayEvent event) {
        final data = event.notification.additionalData;
        _log.d('[OneSignal] Foreground notification: ${event.notification.title}, data=$data');

        if (data != null && data['type'] == 'payment_request') {
          // Suppress the banner — show the in-app payment sheet instead
          event.preventDefault();
          _emitPaymentRequest(data);
        } else {
          event.notification.display();
        }
      },
    );

    // Handle notification tap → deep-link or payment popup
    OneSignal.Notifications.addClickListener(
      (OSNotificationClickEvent event) {
        final data = event.notification.additionalData;
        _log.i('[OneSignal] Notification tapped. data=$data');

        if (data != null && data['type'] == 'payment_request') {
          // App was backgrounded — emit so app.dart shows the bottom sheet
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _emitPaymentRequest(data);
          });
        } else {
          _handleClick(data);
        }
      },
    );

    _log.i('[NotificationService] OneSignal initialised. AppId=$_appId');
  }

  // ---------------------------------------------------------------------------
  // Permission request
  // ---------------------------------------------------------------------------

  /// Whether the user has already granted push notification permission.
  bool get hasPermission => OneSignal.Notifications.permission;

  /// Request OS-level push permission.
  /// Always show a rationale bottom sheet BEFORE calling this.
  Future<bool> requestPermission() async {
    final granted = await OneSignal.Notifications.requestPermission(true);
    _log.i('[NotificationService] Permission granted=$granted');
    return granted;
  }

  // ---------------------------------------------------------------------------
  // User identification
  // ---------------------------------------------------------------------------

  /// Link device to backend userId (call on login success).
  Future<void> identifyUser(String userId) async {
    if (userId.isEmpty) return;
    await OneSignal.login(userId);
    _log.i('[NotificationService] identifyUser: $userId');
  }

  /// Dissociate device from user (call on logout).
  Future<void> logout() async {
    // Drop user-scoped tags so a shared device does not keep the previous
    // account's segmentation (city / phone / subscription state).
    OneSignal.User.removeTags([
      'phone',
      'cityId',
      'area',
      'subscription_status',
      'env',
    ]);
    await OneSignal.logout();
    _log.i('[NotificationService] OneSignal user logged out');
  }

  /// Add SMS (phone number) identity for the user
  Future<void> setPhoneNumber(String phone) async {
    if (phone.isEmpty) return;
    OneSignal.User.addSms(phone);
    _log.i('[NotificationService] Phone number added to OneSignal');
  }

  // ---------------------------------------------------------------------------
  // Segmentation tags
  // ---------------------------------------------------------------------------

  /// Set tags for campaign targeting. Call after successful login.
  ///
  /// Recommended keys:
  ///   subscription_status  → "active" | "expired" | "none"
  ///   cityId               → city UUID (used by backend city broadcasts)
  ///   area                 → area UUID
  ///   env                  → "dev" | "prod" (derived from build mode)
  Future<void> setUserTags(Map<String, String> tags) async {
    if (tags.isEmpty) return;
    OneSignal.User.addTags(tags);
    _log.d('[NotificationService] Tags set: $tags');
  }

  /// Single entry point for "this device belongs to this user" work.
  /// Always call it once the user's profile is known (login, OTP verify,
  /// session restore, profile refresh) so the audience stays in sync.
  Future<void> syncIdentity({
    required String userId,
    required String subscriptionStatus,
    String? phone,
    String? cityId,
    String? areaId,
  }) async {
    await identifyUser(userId);

    await setPhoneNumber(phone ?? '');

    await setUserTags({
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'subscription_status': subscriptionStatus.toLowerCase(),
      'env': _env,
      if (cityId != null && cityId.isNotEmpty) 'cityId': cityId,
      if (areaId != null && areaId.isNotEmpty) 'area': areaId,
    });

    // Don't block the caller (profile load) on the backend round-trip.
    unawaited(_syncSubscriptionId());
  }

  // ---------------------------------------------------------------------------
  // Subscription id (backend store)
  // ---------------------------------------------------------------------------

  /// Current OneSignal subscription id. The SDK may still be registering the
  /// device right after init, so poll briefly before giving up.
  Future<String?> getSubscriptionId({int attempts = 6}) async {
    for (var i = 0; i < attempts; i++) {
      final id = OneSignal.User.pushSubscription.id;
      if (id != null && id.isNotEmpty) return id;
      if (i < attempts - 1) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }
    return null;
  }

  Future<void> _syncSubscriptionId() async {
    final sink = _onSubscriptionId;
    if (sink == null) return;

    final id = await getSubscriptionId();
    if (id == null) {
      _log.w('[NotificationService] Subscription id not ready yet; will retry on next sync');
      return;
    }

    try {
      await sink(id);
      _log.d('[NotificationService] Subscription id synced to backend');
    } catch (e) {
      _log.w('[NotificationService] Failed to sync subscription id: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Click handler — deep-links into app via GoRouter
  // ---------------------------------------------------------------------------

  /// Allowed routes from notification payloads.
  static const _allowedRoutes = {
    '/home',
    '/coupons',
    '/wallet',
    '/subscribe',
    '/my-subscriptions',
    '/profile',
    '/sellers',
    '/qr',
    '/account-settings',
    '/refer-and-earn',
    '/leaderboard',
    '/support',
  };

  void _handleClick(Map<String, dynamic>? data) {
    if (data == null) return;

    var route = data['route'] as String?;
    if (route == null || route.isEmpty) {
      _log.w('[NotificationService] No route in notification payload');
      return;
    }

    if (!_allowedRoutes.contains(route)) {
      _log.w('[NotificationService] Unknown route in payload: $route, falling back to /home');
      route = '/home'; // Reassign to home for fallback
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tryNavigate(route!, 0);
    });
  }

  void _tryNavigate(String route, int attempt) {
    final context = navigatorKey.currentContext;
    if (context != null) {
      _log.i('[NotificationService] Deep-linking to: $route');
      GoRouter.of(context).go(route);
    } else {
      if (attempt < 10) {
        _log.d('[NotificationService] Context null, retrying navigation in 200ms...');
        Future.delayed(const Duration(milliseconds: 200), () => _tryNavigate(route, attempt + 1));
      } else {
        _log.w('[NotificationService] Navigator context is null after retries, cannot navigate');
      }
    }
  }
}


