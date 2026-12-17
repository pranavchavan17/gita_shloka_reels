# Gita Shloka Reels (Flutter • Android 16 Ready)

Offline-first Bhagavad Gita & Mahabharata Shloka Reels mobile app in Flutter (Dart 3.x) with multilingual voiceovers (**English, Marathi, Hindi**), **English Learning by Listening** vocabulary flashcards, zero backend database, and a **₹99/month Pro subscription** powered by **RevenueCat**.

## Stage 1 — Local Development (Quick Start)

1. **Generate Chapter 1 voiceovers (141 compressed `.ogg` files at ₹0 cost):**
   ```bash
   pip install edge-tts pydub
   # Ensure ffmpeg is installed on PATH
   python scripts/generate_audio.py
   ```
   *(If you skip audio generation during early UI testing, the app automatically falls back to on-device `flutter_tts` in `en-IN`, `mr-IN`, and `hi-IN`.)*

2. **Install Flutter packages & run on Android:**
   ```bash
   flutter pub get
   flutter run
   ```
   *Tip: In debug builds, open the Pro Paywall and tap **"Dev: Toggle Pro Preview"** to test Pro features before configuring Play Console billing.*

## Stage 2 — Production Launch (GitHub Pages + Cloudflare R2 + Play Store)

1. Host `shlokas.json` on GitHub Pages and set `AppConfig.remoteCatalogUrl` in `lib/core/config/app_config.dart`.
2. Upload Chapters 2–18 `.ogg` files to Cloudflare R2 (`"is_bundled": false`) and set `AppConfig.r2AudioBaseUrlOverride`.
3. Create the `₹99/month` subscription (`gita_reels_pro_99_monthly`) in Google Play Console, link it in RevenueCat to entitlement `pro_access`, and paste your `goog_...` public SDK key into `AppConfig.revenueCatGoogleApiKey`.
4. Configure release signing in `android/app/build.gradle.kts` and build your Play Store bundle:
   ```bash
   flutter build appbundle --release
   ```
