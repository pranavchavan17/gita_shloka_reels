import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../core/theme/reel_themes.dart';
import '../../services/subscription_service.dart';

class ProPaywallSheet extends StatefulWidget {
  final SubscriptionService subscriptionService;

  const ProPaywallSheet({
    super.key,
    required this.subscriptionService,
  });

  static Future<void> show(
    BuildContext context,
    SubscriptionService subscriptionService,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ProPaywallSheet(
        subscriptionService: subscriptionService,
      ),
    );
  }

  @override
  State<ProPaywallSheet> createState() => _ProPaywallSheetState();
}

class _ProPaywallSheetState extends State<ProPaywallSheet> {
  Package? _monthlyPackage;
  bool _loadingOffering = true;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _loadOffering();
  }

  Future<void> _loadOffering() async {
    final pkg = await widget.subscriptionService.fetchMonthlyPackage();
    if (!mounted) return;
    setState(() {
      _monthlyPackage = pkg;
      _loadingOffering = false;
    });
  }

  String get _priceDisplay {
    final storePrice = _monthlyPackage?.storeProduct.priceString;
    if (storePrice != null && storePrice.isNotEmpty) {
      return '$storePrice / month';
    }
    return '₹99 / month';
  }

  Future<void> _handlePurchase() async {
    setState(() => _processing = true);
    final outcome =
        await widget.subscriptionService.purchaseMonthly(_monthlyPackage);
    if (!mounted) return;
    setState(() => _processing = false);

    if (outcome.cancelled) return;

    if (outcome.success) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(outcome.message ?? 'Pro access unlocked!'),
          backgroundColor: const Color(0xFF15803D),
        ),
      );
    } else if (outcome.message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(outcome.message!)),
      );
    }
  }

  Future<void> _handleRestore() async {
    setState(() => _processing = true);
    final outcome = await widget.subscriptionService.restorePurchases();
    if (!mounted) return;
    setState(() => _processing = false);

    if (outcome.success) {
      Navigator.of(context).pop();
    }
    if (outcome.message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(outcome.message!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E1B4B), Color(0xFF0B1120)],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(22, 14, 22, 22 + bottomPad),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ReelThemes.goldAccent.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: ReelThemes.goldAccent.withValues(alpha: 0.5),
                ),
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                color: ReelThemes.goldAccent,
                size: 36,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Gita Shloka Reels Pro',
              style: ReelThemes.uiTextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Complete chronological wisdom + English fluency through daily listening.',
              textAlign: TextAlign.center,
              style: ReelThemes.bodyStyle(
                'en',
                fontSize: 14,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 20),
            const _BenefitRow(
              icon: Icons.menu_book_rounded,
              title: 'All 18 Chapters • 700 Shlokas',
              subtitle: 'Unrestricted access beyond Chapter 1 & daily 3-reel preview.',
            ),
            const SizedBox(height: 12),
            const _BenefitRow(
              icon: Icons.download_for_offline_rounded,
              title: 'Offline Chapter Audio Downloads',
              subtitle: 'Pre-cache Marathi, Hindi & English voiceovers for travel.',
            ),
            const SizedBox(height: 12),
            const _BenefitRow(
              icon: Icons.record_voice_over_rounded,
              title: 'Full English Vocab Flashcards',
              subtitle: 'Master 700+ contextual English words with pronunciation.',
            ),
            const SizedBox(height: 22),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: ReelThemes.goldAccent.withValues(alpha: 0.55),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Monthly Plan',
                          style: ReelThemes.uiTextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Cancel anytime via Google Play • UPI supported',
                          style: ReelThemes.uiTextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _loadingOffering
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: ReelThemes.goldAccent,
                          ),
                        )
                      : Text(
                          _priceDisplay,
                          style: ReelThemes.uiTextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: ReelThemes.goldAccent,
                          ),
                        ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ReelThemes.goldAccent,
                  foregroundColor: const Color(0xFF0B1120),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _processing ? null : _handlePurchase,
                child: _processing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Color(0xFF0B1120),
                        ),
                      )
                    : Text(
                        'Continue • $_priceDisplay',
                        style: ReelThemes.uiTextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0B1120),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: _processing ? null : _handleRestore,
                  child: Text(
                    'Restore Purchases',
                    style: ReelThemes.uiTextStyle(
                      fontSize: 13,
                      color: Colors.white70,
                    ),
                  ),
                ),
                if (kDebugMode) ...[
                  const Text('•', style: TextStyle(color: Colors.white38)),
                  TextButton(
                    onPressed: () async {
                      await widget.subscriptionService.toggleDevProOverride();
                      if (!context.mounted) return;
                      final nowPro = widget.subscriptionService.isPro.value;
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            nowPro
                                ? 'Dev Pro Preview ENABLED'
                                : 'Dev Pro Preview DISABLED',
                          ),
                        ),
                      );
                    },
                    child: ValueListenableBuilder<bool>(
                      valueListenable: widget.subscriptionService.isPro,
                      builder: (_, isPro, __) {
                        return Text(
                          isPro
                              ? 'Dev: Switch to Free'
                              : 'Dev: Toggle Pro Preview',
                          style: ReelThemes.uiTextStyle(
                            fontSize: 12,
                            color: ReelThemes.softGold,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: ReelThemes.goldAccent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: ReelThemes.goldAccent, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: ReelThemes.uiTextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: ReelThemes.uiTextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: Colors.white60,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
