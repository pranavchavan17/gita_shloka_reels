import 'package:flutter/material.dart';

import '../../core/theme/reel_themes.dart';
import '../../services/catalog_service.dart';
import '../../services/hybrid_audio_service.dart';
import '../../services/progress_service.dart';
import '../../services/subscription_service.dart';
import '../chapters/chapters_screen.dart';
import '../library/library_screen.dart';
import '../reels/reels_screen.dart';
import '../settings/settings_screen.dart';

class MainShell extends StatefulWidget {
  final CatalogService catalogService;
  final HybridAudioService audioService;
  final SubscriptionService subscriptionService;
  final ProgressService progressService;

  const MainShell({
    super.key,
    required this.catalogService,
    required this.audioService,
    required this.subscriptionService,
    required this.progressService,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedTab = 0;
  final ValueNotifier<int?> _jumpToOrderIndexNotifier = ValueNotifier<int?>(null);

  void _openShlokaInReels(int orderIndex) {
    setState(() => _selectedTab = 0);
    _jumpToOrderIndexNotifier.value = orderIndex;
  }

  @override
  void dispose() {
    _jumpToOrderIndexNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: ReelThemes.darkSurface,
      body: IndexedStack(
        index: _selectedTab,
        children: [
          ReelsScreen(
            catalogService: widget.catalogService,
            audioService: widget.audioService,
            subscriptionService: widget.subscriptionService,
            progressService: widget.progressService,
            jumpToOrderIndexNotifier: _jumpToOrderIndexNotifier,
            isVisible: _selectedTab == 0,
          ),
          ChaptersScreen(
            catalogService: widget.catalogService,
            audioService: widget.audioService,
            subscriptionService: widget.subscriptionService,
            progressService: widget.progressService,
            onOpenShloka: _openShlokaInReels,
          ),
          LibraryScreen(
            catalogService: widget.catalogService,
            audioService: widget.audioService,
            progressService: widget.progressService,
            onOpenShloka: _openShlokaInReels,
          ),
          SettingsScreen(
            catalogService: widget.catalogService,
            audioService: widget.audioService,
            subscriptionService: widget.subscriptionService,
            progressService: widget.progressService,
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF090D16),
          border: Border(
            top: BorderSide(
              color: Colors.white.withValues(alpha: 0.1),
            ),
          ),
        ),
        padding: EdgeInsets.only(bottom: bottomInset),
        child: NavigationBar(
          height: 64,
          backgroundColor: Colors.transparent,
          indicatorColor: ReelThemes.goldAccent.withValues(alpha: 0.18),
          selectedIndex: _selectedTab,
          onDestinationSelected: (idx) {
            if (idx != 0 && _selectedTab == 0) {
              widget.audioService.pause();
            }
            setState(() => _selectedTab = idx);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.play_circle_outline_rounded),
              selectedIcon: Icon(
                Icons.play_circle_filled_rounded,
                color: ReelThemes.goldAccent,
              ),
              label: 'Reels',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(
                Icons.menu_book_rounded,
                color: ReelThemes.goldAccent,
              ),
              label: 'Chapters',
            ),
            NavigationDestination(
              icon: Icon(Icons.bookmarks_outlined),
              selectedIcon: Icon(
                Icons.bookmarks_rounded,
                color: ReelThemes.goldAccent,
              ),
              label: 'Library',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(
                Icons.settings_rounded,
                color: ReelThemes.goldAccent,
              ),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
