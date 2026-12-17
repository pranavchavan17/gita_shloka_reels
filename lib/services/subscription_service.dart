import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../core/config/app_config.dart';
import '../core/utils/date_utils.dart';
import '../data/models/shloka_model.dart';

class PurchaseOutcome {
  final bool success;
  final bool cancelled;
  final String? message;

  const PurchaseOutcome({
    required this.success,
    this.cancelled = false,
    this.message,
  });
}

class SubscriptionService {
  static const String _boxName = 'subscription_box';
  static const String _cachedProKey = 'cached_is_pro';
  static const String _devProOverrideKey = 'dev_pro_override';
  static const String _dailyPreviewDateKey = 'daily_preview_date';
  static const String _dailyPreviewIndicesKey = 'daily_preview_indices';

  late final Box<dynamic> _box;

  final ValueNotifier<bool> isPro = ValueNotifier<bool>(false);
  bool _sdkReady = false;

  Future<void> init() async {
    _box = await Hive.openBox<dynamic>(_boxName);

    // Offline-first entitlement state from last known value.
    final cachedPro = _box.get(_cachedProKey, defaultValue: false) as bool;
    final devOverride =
        kDebugMode && (_box.get(_devProOverrideKey, defaultValue: false) as bool);
    isPro.value = cachedPro || devOverride;

    if (!AppConfig.isRevenueCatConfigured) {
      debugPrint(
        'SubscriptionService: RevenueCat API key placeholder detected. Running in Stage 1 local mode.',
      );
      return;
    }

    try {
      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.error);
      await Purchases.configure(
        PurchasesConfiguration(AppConfig.revenueCatGoogleApiKey),
      );
      _sdkReady = true;

      Purchases.addCustomerInfoUpdateListener(_handleCustomerInfo);
      final info = await Purchases.getCustomerInfo();
      _handleCustomerInfo(info);
    } catch (e) {
      debugPrint('SubscriptionService RevenueCat init fallback: $e');
    }
  }

  void _handleCustomerInfo(CustomerInfo info) {
    final active = info.entitlements.active.containsKey(AppConfig.entitlementId);
    _box.put(_cachedProKey, active);
    final devOverride =
        kDebugMode && (_box.get(_devProOverrideKey, defaultValue: false) as bool);
    isPro.value = active || devOverride;
  }

  /// Checks whether the user can access a shloka right now.
  /// Chapter 1 is always free; Chapters 2-18 allow 3 unique previews/day on Free tier.
  bool canAccessShloka(ShlokaModel shloka) {
    if (isPro.value) return true;
    if (shloka.chapter <= AppConfig.freeChaptersMax) return true;

    final viewedToday = _getTodayViewedLockedIndices();
    if (viewedToday.contains(shloka.orderIndex)) return true;
    return viewedToday.length < AppConfig.dailyFreePreviewLimit;
  }

  /// Records a view for a Chapter 2-18 shloka under the daily free preview quota.
  Future<void> recordFreePreviewView(ShlokaModel shloka) async {
    if (isPro.value || shloka.chapter <= AppConfig.freeChaptersMax) return;

    final today = AppDateUtils.todayKey();
    final viewed = _getTodayViewedLockedIndices();
    if (!viewed.contains(shloka.orderIndex) &&
        viewed.length < AppConfig.dailyFreePreviewLimit) {
      viewed.add(shloka.orderIndex);
      await _box.put(_dailyPreviewDateKey, today);
      await _box.put(_dailyPreviewIndicesKey, viewed);
    }
  }

  int get remainingFreePreviewsToday {
    if (isPro.value) return AppConfig.dailyFreePreviewLimit;
    final used = _getTodayViewedLockedIndices().length;
    return (AppConfig.dailyFreePreviewLimit - used)
        .clamp(0, AppConfig.dailyFreePreviewLimit);
  }

  List<int> _getTodayViewedLockedIndices() {
    final today = AppDateUtils.todayKey();
    final savedDate = _box.get(_dailyPreviewDateKey) as String?;
    if (savedDate != today) {
      _box.put(_dailyPreviewDateKey, today);
      _box.put(_dailyPreviewIndicesKey, <int>[]);
      return <int>[];
    }
    final raw = _box.get(_dailyPreviewIndicesKey, defaultValue: <dynamic>[])
        as List<dynamic>;
    return raw.map((e) => (e as num).toInt()).toList();
  }

  /// Fetches the primary monthly Package from RevenueCat current offering.
  Future<Package?> fetchMonthlyPackage() async {
    if (!_sdkReady) return null;
    try {
      final offerings = await Purchases.getOfferings();
      final current = offerings.current;
      if (current == null) return null;
      if (current.monthly != null) return current.monthly;

      for (final pkg in current.availablePackages) {
        if (pkg.storeProduct.identifier == AppConfig.monthlyProductId) {
          return pkg;
        }
      }
      return current.availablePackages.isNotEmpty
          ? current.availablePackages.first
          : null;
    } catch (e) {
      debugPrint('SubscriptionService fetchMonthlyPackage error: $e');
      return null;
    }
  }

  Future<PurchaseOutcome> purchaseMonthly(Package? package) async {
    if (!_sdkReady || package == null) {
      return const PurchaseOutcome(
        success: false,
        message:
            'Google Play Billing is not configured yet. Set your RevenueCat API key in AppConfig or use Dev Toggle in debug builds.',
      );
    }

    try {
      // ignore: deprecated_member_use
      await Purchases.purchasePackage(package);
      final info = await Purchases.getCustomerInfo();
      _handleCustomerInfo(info);

      if (isPro.value) {
        return const PurchaseOutcome(
          success: true,
          message: 'Welcome to Gita Reels Pro!',
        );
      }
      return const PurchaseOutcome(
        success: false,
        message: 'Purchase completed, awaiting entitlement activation.',
      );
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        return const PurchaseOutcome(success: false, cancelled: true);
      }
      return PurchaseOutcome(
        success: false,
        message: e.message ?? 'Unable to complete purchase. Please try again.',
      );
    } catch (e) {
      return PurchaseOutcome(
        success: false,
        message: 'Unexpected purchase error: $e',
      );
    }
  }

  Future<PurchaseOutcome> restorePurchases() async {
    if (!_sdkReady) {
      return const PurchaseOutcome(
        success: false,
        message: 'Configure RevenueCat in AppConfig to restore Play Store purchases.',
      );
    }
    try {
      final info = await Purchases.restorePurchases();
      _handleCustomerInfo(info);
      if (isPro.value) {
        return const PurchaseOutcome(
          success: true,
          message: 'Pro membership restored successfully.',
        );
      }
      return const PurchaseOutcome(
        success: false,
        message: 'No active Pro subscription found for this Google account.',
      );
    } catch (e) {
      return PurchaseOutcome(
        success: false,
        message: 'Could not restore purchases: $e',
      );
    }
  }

  /// Debug-only helper to test Pro gating before Play Console billing is live.
  Future<void> toggleDevProOverride() async {
    if (!kDebugMode) return;
    final current = _box.get(_devProOverrideKey, defaultValue: false) as bool;
    final next = !current;
    await _box.put(_devProOverrideKey, next);
    final cachedPro = _box.get(_cachedProKey, defaultValue: false) as bool;
    isPro.value = cachedPro || next;
  }

  void dispose() {
    isPro.dispose();
  }
}
