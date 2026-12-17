class AppConfig {
  AppConfig._();

  // Stage 1 (Dev): Leave empty to use local assets/data/shlokas.json only.
  // Stage 2 (Prod): Paste your GitHub Pages raw JSON URL here.
  static const String remoteCatalogUrl = '';
  // Example Prod URL: 'https://<username>.github.io/gita-reels-data/shlokas.json'

  // Stage 1 (Dev): Leave empty to use r2_base_url from shlokas.json or TTS fallback.
  // Stage 2 (Prod): Paste your Cloudflare R2 public bucket URL here.
  static const String r2AudioBaseUrlOverride = '';
  // Example Prod URL: 'https://pub-xxxxxxxx.r2.dev/audio'

  // RevenueCat Configuration (Option A)
  static const String revenueCatGoogleApiKey =
      'goog_REPLACE_WITH_REVENUECAT_PUBLIC_KEY';
  static const String entitlementId = 'pro_access';
  static const String monthlyProductId = 'gita_reels_pro_99_monthly';

  // Free Tier Limits
  static const int freeChaptersMax = 1; // Chapter 1 (all 47 shlokas) is 100% free
  static const int dailyFreePreviewLimit = 3; // 3 free reels/day for Chapters 2-18

  static bool get isRevenueCatConfigured =>
      revenueCatGoogleApiKey.isNotEmpty &&
      !revenueCatGoogleApiKey.contains('REPLACE_WITH');
}
