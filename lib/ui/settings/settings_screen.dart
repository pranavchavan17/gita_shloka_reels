import 'package:flutter/material.dart';

import '../../core/theme/reel_themes.dart';
import '../../services/catalog_service.dart';
import '../../services/hybrid_audio_service.dart';
import '../../services/progress_service.dart';
import '../../services/subscription_service.dart';
import '../paywall/pro_paywall_sheet.dart';

class SettingsScreen extends StatefulWidget {
  final CatalogService catalogService;
  final HybridAudioService audioService;
  final SubscriptionService subscriptionService;
  final ProgressService progressService;

  const SettingsScreen({
    super.key,
    required this.catalogService,
    required this.audioService,
    required this.subscriptionService,
    required this.progressService,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double _cacheSizeMb = 0.0;
  bool _syncing = false;
  bool _restoring = false;

  @override
  void initState() {
    super.initState();
    _refreshCacheSize();
  }

  Future<void> _refreshCacheSize() async {
    final mb = await widget.audioService.getAudioCacheSizeMb();
    if (mounted) setState(() => _cacheSizeMb = mb);
  }

  Future<void> _handleClearCache() async {
    await widget.audioService.clearAudioCache();
    await _refreshCacheSize();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cached online audio cleared.')),
    );
  }

  Future<void> _handleManualSync() async {
    setState(() => _syncing = true);
    final result = await widget.catalogService.syncRemoteCatalog();
    if (!mounted) return;
    setState(() => _syncing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
  }

  Future<void> _handleRestore() async {
    setState(() => _restoring = true);
    final outcome = await widget.subscriptionService.restorePurchases();
    if (!mounted) return;
    setState(() => _restoring = false);
    if (outcome.message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(outcome.message!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReelThemes.darkSurface,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
          children: [
            Text(
              'Settings & Membership',
              style: ReelThemes.uiTextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),

            // Pro Membership Card
            ValueListenableBuilder<bool>(
              valueListenable: widget.subscriptionService.isPro,
              builder: (context, isPro, _) {
                return Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isPro
                          ? const [Color(0xFF713F12), Color(0xFF1E1B4B)]
                          : const [Color(0xFF1E293B), Color(0xFF111827)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: ReelThemes.goldAccent.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.workspace_premium_rounded,
                            color: ReelThemes.goldAccent,
                            size: 26,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              isPro ? 'Pro Member • ₹99/mo' : 'Free Tier',
                              style: ReelThemes.uiTextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isPro
                            ? 'All 18 chapters, offline downloads, and unlimited multilingual reels are unlocked.'
                            : 'Chapter 1 is 100% free. Upgrade for all 18 chapters, offline chapter caching, and unlimited daily reels.',
                        style: ReelThemes.uiTextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          if (!isPro)
                            Expanded(
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: ReelThemes.goldAccent,
                                  foregroundColor: const Color(0xFF0B1120),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => ProPaywallSheet.show(
                                  context,
                                  widget.subscriptionService,
                                ),
                                child: Text(
                                  'Upgrade to Pro (₹99/mo)',
                                  style: ReelThemes.uiTextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF0B1120),
                                  ),
                                ),
                              ),
                            ),
                          if (!isPro) const SizedBox(width: 10),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white24),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _restoring ? null : _handleRestore,
                            child: Text(
                              _restoring ? 'Restoring...' : 'Restore Purchases',
                              style: ReelThemes.uiTextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 22),
            Text(
              'Preferences',
              style: ReelThemes.uiTextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: ReelThemes.softGold,
              ),
            ),
            const SizedBox(height: 10),

            AnimatedBuilder(
              animation: widget.progressService,
              builder: (context, _) {
                final lang = widget.progressService.preferredLang;
                final speed = widget.progressService.preferredSpeed;
                final autoAdv = widget.progressService.autoAdvance;

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF151C2F),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Default Audio & Text Language',
                        style: ReelThemes.uiTextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'en', label: Text('English')),
                          ButtonSegment(value: 'mr', label: Text('मराठी')),
                          ButtonSegment(value: 'hi', label: Text('हिंदी')),
                        ],
                        selected: {lang},
                        onSelectionChanged: (set) {
                          widget.progressService.setPreferredLang(set.first);
                        },
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Default Playback Speed',
                        style: ReelThemes.uiTextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<double>(
                        segments: const [
                          ButtonSegment(value: 0.75, label: Text('0.75x')),
                          ButtonSegment(value: 1.0, label: Text('1.0x')),
                          ButtonSegment(value: 1.25, label: Text('1.25x')),
                        ],
                        selected: {speed},
                        onSelectionChanged: (set) {
                          widget.progressService.setPreferredSpeed(set.first);
                          widget.audioService.setSpeed(set.first);
                        },
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Auto-Advance to Next Reel',
                          style: ReelThemes.uiTextStyle(fontSize: 14),
                        ),
                        subtitle: Text(
                          'Automatically scroll when voiceover finishes',
                          style: ReelThemes.uiTextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: Colors.white54,
                          ),
                        ),
                        activeThumbColor: ReelThemes.goldAccent,
                        value: autoAdv,
                        onChanged: widget.progressService.setAutoAdvance,
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 22),
            Text(
              'Storage & Sync Manager',
              style: ReelThemes.uiTextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: ReelThemes.softGold,
              ),
            ),
            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF151C2F),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.sd_storage_outlined,
                        color: ReelThemes.goldAccent,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Cached Online Audio',
                              style: ReelThemes.uiTextStyle(fontSize: 14),
                            ),
                            Text(
                              '${_cacheSizeMb.toStringAsFixed(2)} MB used (rolling 100-file cap)',
                              style: ReelThemes.uiTextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: Colors.white54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _handleClearCache,
                        child: Text(
                          'Clear Audio Cache',
                          style: ReelThemes.uiTextStyle(
                            fontSize: 12,
                            color: ReelThemes.goldAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ValueListenableBuilder<String>(
                    valueListenable: widget.catalogService.versionNotifier,
                    builder: (_, version, __) {
                      return Row(
                        children: [
                          const Icon(
                            Icons.sync_rounded,
                            color: ReelThemes.goldAccent,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Shloka Catalog Version',
                                  style: ReelThemes.uiTextStyle(fontSize: 14),
                                ),
                                Text(
                                  'v$version • ${widget.catalogService.shlokas.length} shlokas installed',
                                  style: ReelThemes.uiTextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.white54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: _syncing ? null : _handleManualSync,
                            child: Text(
                              _syncing ? 'Checking...' : 'Check for New Shlokas',
                              style: ReelThemes.uiTextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
