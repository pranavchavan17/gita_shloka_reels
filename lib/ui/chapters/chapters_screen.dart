import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/reel_themes.dart';
import '../../data/models/shloka_model.dart';
import '../../services/catalog_service.dart';
import '../../services/hybrid_audio_service.dart';
import '../../services/progress_service.dart';
import '../../services/subscription_service.dart';
import '../paywall/pro_paywall_sheet.dart';

class _GitaChapterMeta {
  final int number;
  final String titleEn;
  final int totalVerses;

  const _GitaChapterMeta(this.number, this.titleEn, this.totalVerses);
}

const List<_GitaChapterMeta> _allGitaChapters = [
  _GitaChapterMeta(1, "Arjuna's Dilemma", 47),
  _GitaChapterMeta(2, 'Sankhya Yoga • Transcendental Knowledge', 72),
  _GitaChapterMeta(3, 'Karma Yoga • Path of Action', 43),
  _GitaChapterMeta(4, 'Jnana Karma Sanyasa Yoga', 42),
  _GitaChapterMeta(5, 'Karma Sanyasa Yoga', 29),
  _GitaChapterMeta(6, 'Dhyana Yoga • Meditation', 47),
  _GitaChapterMeta(7, 'Jnana Vijnana Yoga', 30),
  _GitaChapterMeta(8, 'Aksara Brahma Yoga', 28),
  _GitaChapterMeta(9, 'Raja Vidya Raja Guhya Yoga', 34),
  _GitaChapterMeta(10, 'Vibhuti Yoga', 42),
  _GitaChapterMeta(11, 'Vishwarupa Darshana Yoga', 55),
  _GitaChapterMeta(12, 'Bhakti Yoga • Devotion', 20),
  _GitaChapterMeta(13, 'Kshetra Kshetrajna Vibhaga Yoga', 35),
  _GitaChapterMeta(14, 'Gunatraya Vibhaga Yoga', 27),
  _GitaChapterMeta(15, 'Purushottama Yoga', 20),
  _GitaChapterMeta(16, 'Daivasura Sampad Vibhaga Yoga', 24),
  _GitaChapterMeta(17, 'Shraddhatraya Vibhaga Yoga', 28),
  _GitaChapterMeta(18, 'Moksha Sanyasa Yoga', 78),
];

class ChaptersScreen extends StatefulWidget {
  final CatalogService catalogService;
  final HybridAudioService audioService;
  final SubscriptionService subscriptionService;
  final ProgressService progressService;
  final void Function(int orderIndex) onOpenShloka;

  const ChaptersScreen({
    super.key,
    required this.catalogService,
    required this.audioService,
    required this.subscriptionService,
    required this.progressService,
    required this.onOpenShloka,
  });

  @override
  State<ChaptersScreen> createState() => _ChaptersScreenState();
}

class _ChaptersScreenState extends State<ChaptersScreen> {
  final Map<int, double> _downloadProgress = {};

  Future<void> _downloadChapterOffline(
    int chapter,
    List<ShlokaModel> chapterShlokas,
    bool isPro,
  ) async {
    if (!isPro) {
      await ProPaywallSheet.show(context, widget.subscriptionService);
      return;
    }

    final lang = widget.progressService.preferredLang;
    setState(() => _downloadProgress[chapter] = 0.01);

    final count = await widget.audioService.downloadChapterAudio(
      chapterShlokas,
      lang,
      onProgress: (done, total) {
        if (!mounted) return;
        setState(() => _downloadProgress[chapter] = done / total);
      },
    );

    if (!mounted) return;
    setState(() => _downloadProgress.remove(chapter));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Chapter $chapter ready offline ($count/${chapterShlokas.length} audio files cached).',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReelThemes.darkSurface,
      body: SafeArea(
        bottom: false,
        child: ValueListenableBuilder<List<ShlokaModel>>(
          valueListenable: widget.catalogService.shlokasNotifier,
          builder: (context, allShlokas, _) {
            return ValueListenableBuilder<bool>(
              valueListenable: widget.subscriptionService.isPro,
              builder: (context, isPro, __) {
                return AnimatedBuilder(
                  animation: widget.progressService,
                  builder: (context, ___) {
                    final completedSet =
                        widget.progressService.completedIndices.toSet();
                    final lang = widget.progressService.preferredLang;

                    return CustomScrollView(
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Chapters & Index',
                                  style: ReelThemes.uiTextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Chronological Bhagavad Gita • ${completedSet.length} / ${allShlokas.length} completed',
                                  style: ReelThemes.uiTextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white60,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          sliver: SliverList.separated(
                            itemCount: _allGitaChapters.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, idx) {
                              final meta = _allGitaChapters[idx];
                              final chapterShlokas = widget.catalogService
                                  .shlokasForChapter(meta.number);
                              final isLoaded = chapterShlokas.isNotEmpty;
                              final isFreeChapter =
                                  meta.number <= AppConfig.freeChaptersMax;
                              final isLocked = !isFreeChapter && !isPro;

                              final completedCount = chapterShlokas
                                  .where(
                                      (s) => completedSet.contains(s.orderIndex))
                                  .length;
                              final totalCount = isLoaded
                                  ? chapterShlokas.length
                                  : meta.totalVerses;
                              final progress = totalCount > 0
                                  ? completedCount / totalCount
                                  : 0.0;
                              final dlProg = _downloadProgress[meta.number];

                              return Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF151C2F),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: isLoaded
                                        ? ReelThemes.goldAccent
                                            .withValues(alpha: 0.35)
                                        : Colors.white12,
                                  ),
                                ),
                                child: Theme(
                                  data: Theme.of(context).copyWith(
                                    dividerColor: Colors.transparent,
                                  ),
                                  child: ExpansionTile(
                                    tilePadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    childrenPadding: const EdgeInsets.fromLTRB(
                                      16,
                                      0,
                                      16,
                                      16,
                                    ),
                                    leading: Container(
                                      width: 42,
                                      height: 42,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: isFreeChapter
                                            ? ReelThemes.goldAccent
                                                .withValues(alpha: 0.16)
                                            : Colors.white.withValues(alpha: 0.07),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${meta.number}',
                                        style: ReelThemes.uiTextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: isFreeChapter
                                              ? ReelThemes.goldAccent
                                              : Colors.white70,
                                        ),
                                      ),
                                    ),
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            isLoaded
                                                ? chapterShlokas.first
                                                    .chapterTitleForLang(lang)
                                                : 'Chapter ${meta.number} • ${meta.titleEn}',
                                            style: ReelThemes.bodyStyle(
                                              isLoaded ? lang : 'en',
                                              fontSize: 15,
                                              color: isLoaded
                                                  ? Colors.white
                                                  : Colors.white70,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        _BadgeChip(
                                          label: isFreeChapter
                                              ? 'FREE'
                                              : (isPro ? 'PRO' : 'LOCKED'),
                                          gold: isFreeChapter || isPro,
                                        ),
                                      ],
                                    ),
                                    subtitle: Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            child: LinearProgressIndicator(
                                              value: progress,
                                              minHeight: 5,
                                              backgroundColor: Colors.white12,
                                              color: ReelThemes.goldAccent,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            isLoaded
                                                ? '$completedCount / $totalCount Completed'
                                                : '$totalCount Verses • Coming via Cloud Sync',
                                            style: ReelThemes.uiTextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.white54,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    children: [
                                      if (!isLoaded)
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.cloud_download_outlined,
                                              size: 18,
                                              color: Colors.white54,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                isLocked
                                                    ? 'Upgrade to Pro (₹99/mo) to unlock Chapters 2–18 as they sync.'
                                                    : 'This chapter will appear automatically once published to your GitHub catalog.',
                                                style: ReelThemes.uiTextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w400,
                                                  color: Colors.white60,
                                                ),
                                              ),
                                            ),
                                          ],
                                        )
                                      else ...[
                                        Row(
                                          children: [
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor:
                                                      ReelThemes.goldAccent,
                                                  side: BorderSide(
                                                    color: ReelThemes.goldAccent
                                                        .withValues(alpha: 0.5),
                                                  ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(12),
                                                  ),
                                                ),
                                                onPressed: dlProg != null
                                                    ? null
                                                    : () =>
                                                        _downloadChapterOffline(
                                                          meta.number,
                                                          chapterShlokas,
                                                          isPro,
                                                        ),
                                                icon: Icon(
                                                  isPro
                                                      ? Icons
                                                          .download_for_offline_rounded
                                                      : Icons.lock_rounded,
                                                  size: 18,
                                                ),
                                                label: Text(
                                                  dlProg != null
                                                      ? 'Caching ${(dlProg * 100).round()}%...'
                                                      : 'Download Chapter Offline (Pro)',
                                                  style: ReelThemes.uiTextStyle(
                                                    fontSize: 12,
                                                    color: ReelThemes.goldAccent,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        GridView.builder(
                                          shrinkWrap: true,
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          gridDelegate:
                                              const SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: 6,
                                            mainAxisSpacing: 8,
                                            crossAxisSpacing: 8,
                                            childAspectRatio: 1.2,
                                          ),
                                          itemCount: chapterShlokas.length,
                                          itemBuilder: (_, sIdx) {
                                            final s = chapterShlokas[sIdx];
                                            final done = completedSet
                                                .contains(s.orderIndex);
                                            return InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              onTap: () => widget
                                                  .onOpenShloka(s.orderIndex),
                                              child: Container(
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  color: done
                                                      ? ReelThemes.goldAccent
                                                          .withValues(alpha: 0.25)
                                                      : Colors.white
                                                          .withValues(alpha: 0.07),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: done
                                                        ? ReelThemes.goldAccent
                                                        : Colors.white12,
                                                  ),
                                                ),
                                                child: Text(
                                                  '${s.verse}',
                                                  style: ReelThemes.uiTextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: done
                                                        ? ReelThemes.goldAccent
                                                        : Colors.white,
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final String label;
  final bool gold;

  const _BadgeChip({required this.label, required this.gold});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: gold
            ? ReelThemes.goldAccent.withValues(alpha: 0.16)
            : Colors.white10,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: gold
              ? ReelThemes.goldAccent.withValues(alpha: 0.5)
              : Colors.white24,
        ),
      ),
      child: Text(
        label,
        style: ReelThemes.uiTextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: gold ? ReelThemes.goldAccent : Colors.white60,
        ),
      ),
    );
  }
}
