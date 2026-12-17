import 'package:flutter/material.dart';

import '../../../core/theme/reel_themes.dart';
import '../../../data/models/shloka_model.dart';

/// Distraction-free 9:16 WhatsApp Status share card rendered off-screen via ScreenshotController.
class ShareCardTemplate extends StatelessWidget {
  final ShlokaModel shloka;
  final String lang;

  const ShareCardTemplate({
    super.key,
    required this.shloka,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ReelThemes.fromKey(shloka.theme);
    final content = shloka.contentForLang(lang);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        width: 360,
        height: 640,
        decoration: BoxDecoration(
          gradient: palette.backgroundGradient,
        ),
        padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: ReelThemes.goldAccent.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    '${shloka.chapterTitleForLang(lang)} • ${shloka.verseTag}',
                    style: ReelThemes.bodyStyle(
                      lang,
                      fontSize: 11,
                      color: ReelThemes.softGold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: ReelThemes.goldAccent.withValues(alpha: 0.65),
                  width: 1.2,
                ),
              ),
              child: Text(
                shloka.sanskrit,
                textAlign: TextAlign.center,
                style: ReelThemes.sanskritStyle(fontSize: 17),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _meaningLabel(lang),
              style: ReelThemes.uiTextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: ReelThemes.goldAccent,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              content.meaning,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: ReelThemes.bodyStyle(
                lang,
                fontSize: 13.5,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _lessonLabel(lang),
              style: ReelThemes.uiTextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: ReelThemes.goldAccent,
              ),
            ),
            const SizedBox(height: 5),
            Expanded(
              child: Text(
                content.lifeLesson,
                maxLines: 9,
                overflow: TextOverflow.ellipsis,
                style: ReelThemes.bodyStyle(
                  lang,
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Bhagavad Gita Shloka Reels',
                  style: ReelThemes.uiTextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: ReelThemes.softGold.withValues(alpha: 0.85),
                  ),
                ),
                Text(
                  'BG ${shloka.verseTag}',
                  style: ReelThemes.uiTextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _meaningLabel(String lang) {
    switch (lang) {
      case 'mr':
        return 'अर्थ';
      case 'hi':
        return 'अर्थ';
      default:
        return 'MEANING';
    }
  }

  String _lessonLabel(String lang) {
    switch (lang) {
      case 'mr':
        return 'जीवनोपयोगी धडा';
      case 'hi':
        return 'जीवन की सीख';
      default:
        return 'LIFE LESSON';
    }
  }
}
