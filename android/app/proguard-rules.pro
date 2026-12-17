# Keep RevenueCat and Google Play Billing classes intact during R8 shrinking
-keep class com.revenuecat.** { *; }
-keep class com.android.billingclient.** { *; }
-dontwarn com.revenuecat.**
