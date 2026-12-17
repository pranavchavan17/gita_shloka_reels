import 'package:flutter/material.dart';

import '../../core/theme/reel_themes.dart';
import '../../services/catalog_service.dart';
import '../../services/hybrid_audio_service.dart';
import '../../services/progress_service.dart';

class LibraryScreen extends StatefulWidget {
  final CatalogService catalogService;
  final HybridAudioService audioService;
  final ProgressService progressService;
  final void Function(int orderIndex) onOpenShloka;

  const LibraryScreen({
    super.key,
    required this.catalogService,
    required this.audioService,
    required this.progressService,
    required this.onOpenShloka,
  });

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int _flashcardIndex = 0;
  bool _showBack = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReelThemes.darkSurface,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Text(
                'Your Library',
                style: ReelThemes.uiTextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TabBar(
              controller: _tabController,
              indicatorColor: ReelThemes.goldAccent,
              labelColor: ReelThemes.goldAccent,
              unselectedLabelColor: Colors.white60,
              dividerColor: Colors.white12,
              tabs: const [
                Tab(text: 'Bookmarked Reels'),
                Tab(text: 'English Vocab Deck'),
              ],
            ),
            Expanded(
              child: AnimatedBuilder(
                animation: widget.progressService,
                builder: (context, _) {
                  return TabBarView(
                    controller: _tabController,
                    children: [
                      _buildBookmarksTab(),
                      _buildVocabDeckTab(),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookmarksTab() {
    final bookmarkIds = widget.progressService.bookmarkedIndices;
    final lang = widget.progressService.preferredLang;

    if (bookmarkIds.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.bookmark_border_rounded,
                size: 52,
                color: Colors.white24,
              ),
              const SizedBox(height: 12),
              Text(
                'No Bookmarked Shlokas Yet',
                style: ReelThemes.uiTextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tap the bookmark icon on any reel to save your favorite verses for quick revision.',
                textAlign: TextAlign.center,
                style: ReelThemes.uiTextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: Colors.white54,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: bookmarkIds.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final orderIndex = bookmarkIds[idx];
        final shloka = widget.catalogService.findByOrderIndex(orderIndex);
        if (shloka == null) return const SizedBox.shrink();

        final palette = ReelThemes.fromKey(shloka.theme);
        final content = shloka.contentForLang(lang);

        return InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => widget.onOpenShloka(shloka.orderIndex),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: palette.backgroundGradient,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: ReelThemes.goldAccent.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'BG ${shloka.verseTag}',
                      style: ReelThemes.uiTextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: ReelThemes.goldAccent,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.bookmark_remove_rounded,
                        color: Colors.white70,
                        size: 20,
                      ),
                      onPressed: () => widget.progressService
                          .toggleBookmark(shloka.orderIndex),
                    ),
                  ],
                ),
                Text(
                  shloka.sanskrit,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ReelThemes.sanskritStyle(fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  content.meaning,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ReelThemes.bodyStyle(
                    lang,
                    fontSize: 13.5,
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildVocabDeckTab() {
    final learned = widget.progressService.learnedVocabWords;

    // If user hasn't finished a full English reel yet, let them practice words from all loaded shlokas or completed ones.
    final deck = learned.isNotEmpty
        ? learned
        : widget.catalogService.shlokas
            .take(5)
            .map(
              (s) => LearnedVocabItem(
                orderIndex: s.orderIndex,
                verseTag: s.verseTag,
                word: s.en.vocab.word,
                pronunciation: s.en.vocab.pronunciation,
                meaningMr: s.en.vocab.meaningMr,
                meaningHi: s.en.vocab.meaningHi,
              ),
            )
            .toList();

    if (deck.isEmpty) {
      return const Center(child: Text('No vocabulary words available yet.'));
    }

    final safeIndex = _flashcardIndex.clamp(0, deck.length - 1);
    final item = deck[safeIndex];
    final masteredCount = learned.where((e) => e.mastered).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                learned.isNotEmpty
                    ? '${learned.length} Learned • $masteredCount Mastered'
                    : 'Starter Deck • Finish English reels to grow your deck',
                style: ReelThemes.uiTextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white60,
                ),
              ),
              const Spacer(),
              Text(
                '${safeIndex + 1} / ${deck.length}',
                style: ReelThemes.uiTextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ReelThemes.goldAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Interactive Flashcard
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _showBack = !_showBack),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: item.mastered
                        ? const Color(0xFF22C55E)
                        : ReelThemes.goldAccent.withValues(alpha: 0.55),
                    width: 1.4,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'BG ${item.verseTag}',
                            style: ReelThemes.uiTextStyle(
                              fontSize: 12,
                              color: ReelThemes.softGold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.volume_up_rounded,
                            color: ReelThemes.goldAccent,
                            size: 28,
                          ),
                          onPressed: () =>
                              widget.audioService.speakWord(item.word),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      item.word,
                      textAlign: TextAlign.center,
                      style: ReelThemes.uiTextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '/${item.pronunciation}/',
                      style: ReelThemes.uiTextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: ReelThemes.softGold.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_showBack) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'मराठी: ${item.meaningMr}',
                              textAlign: TextAlign.center,
                              style: ReelThemes.bodyStyle('mr', fontSize: 17),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'हिंदी: ${item.meaningHi}',
                              textAlign: TextAlign.center,
                              style: ReelThemes.bodyStyle('hi', fontSize: 17),
                            ),
                          ],
                        ),
                      ),
                    ] else
                      Text(
                        'Tap card to reveal Marathi & Hindi meanings',
                        style: ReelThemes.uiTextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.white54,
                        ),
                      ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (learned.isNotEmpty)
                          FilterChip(
                            selected: item.mastered,
                            selectedColor:
                                const Color(0xFF22C55E).withValues(alpha: 0.22),
                            checkmarkColor: const Color(0xFF22C55E),
                            label: Text(
                              item.mastered ? 'Mastered' : 'Mark as Mastered',
                              style: ReelThemes.uiTextStyle(
                                fontSize: 13,
                                color: item.mastered
                                    ? const Color(0xFF4ADE80)
                                    : Colors.white,
                              ),
                            ),
                            onSelected: (_) => widget.progressService
                                .toggleVocabMastered(item.orderIndex),
                          ),
                        const SizedBox(width: 10),
                        TextButton.icon(
                          onPressed: () =>
                              widget.onOpenShloka(item.orderIndex),
                          icon: const Icon(
                            Icons.play_circle_outline_rounded,
                            size: 18,
                            color: ReelThemes.goldAccent,
                          ),
                          label: Text(
                            'Open Reel',
                            style: ReelThemes.uiTextStyle(
                              fontSize: 13,
                              color: ReelThemes.goldAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white24),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: safeIndex > 0
                      ? () => setState(() {
                            _flashcardIndex = safeIndex - 1;
                            _showBack = false;
                          })
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                  label: const Text('Previous'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: ReelThemes.goldAccent,
                    foregroundColor: const Color(0xFF0B1120),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: safeIndex + 1 < deck.length
                      ? () => setState(() {
                            _flashcardIndex = safeIndex + 1;
                            _showBack = false;
                          })
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                  label: const Text('Next Word'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
