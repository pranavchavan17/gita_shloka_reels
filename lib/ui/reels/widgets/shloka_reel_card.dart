import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/reel_themes.dart';
import '../../../data/models/shloka_model.dart';
import 'vocab_highlight_card.dart';

class ShlokaReelCard extends StatefulWidget {
  final ShlokaModel shloka;
  final String lang;
  final bool isLocked;
  final VoidCallback onUnlockTap;
  final VoidCallback onSpeakVocab;

  const ShlokaReelCard({
    super.key,
    required this.shloka,
    required this.lang,
    required this.isLocked,
    required this.onUnlockTap,
    required this.onSpeakVocab,
  });

  @override
  State<ShlokaReelCard> createState() => _ShlokaReelCardState();
}

class _ShlokaReelCardState extends State<ShlokaReelCard> {
  bool _showEnglishWordInRegionalMode = false;

  @override
  Widget build(BuildContext context) {
    final content = widget.shloka.contentForLang(widget.lang);
    final showVocabCard =
        widget.lang == 'en' || _showEnglishWordInRegionalMode;

    if (widget.isLocked) {
      return _LockedShlokaOverlay(
        shloka: widget.shloka,
        lang: widget.lang,
        onUnlockTap: widget.onUnlockTap,
      );
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(right: 68, bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sanskrit Shloka Box with Golden Border & Copy Button
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 16),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: ReelThemes.goldAccent.withValues(alpha: 0.55),
                width: 1.2,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      'संस्कृत श्लोक • ${widget.shloka.verseTag}',
                      style: ReelThemes.bodyStyle(
                        'mr',
                        fontSize: 11,
                        color: ReelThemes.softGold.withValues(alpha: 0.8),
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        Clipboard.setData(
                          ClipboardData(
                            text:
                                '${widget.shloka.sanskrit}\n\n${content.meaning}',
                          ),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Shloka copied to clipboard'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.copy_rounded,
                          size: 16,
                          color: ReelThemes.softGold.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.shloka.sanskrit,
                  textAlign: TextAlign.center,
                  style: ReelThemes.sanskritStyle(fontSize: 22),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Meaning Section
          _SectionCard(
            label: _meaningHeading(widget.lang),
            icon: Icons.auto_stories_rounded,
            child: Text(
              content.meaning,
              style: ReelThemes.bodyStyle(widget.lang, fontSize: 16),
            ),
          ),

          const SizedBox(height: 12),

          // Life Lesson Section
          _SectionCard(
            label: _lessonHeading(widget.lang),
            icon: Icons.lightbulb_outline_rounded,
            child: Text(
              content.lifeLesson,
              style: ReelThemes.bodyStyle(widget.lang, fontSize: 16),
            ),
          ),

          const SizedBox(height: 14),

          // English Learning Vocab Card (always shown in 'en', toggleable in 'mr'/'hi')
          if (showVocabCard)
            VocabHighlightCard(
              vocab: widget.shloka.en.vocab,
              onSpeak: widget.onSpeakVocab,
            )
          else if (widget.shloka.en.vocab.word.isNotEmpty)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: ReelThemes.goldAccent,
                side: BorderSide(
                  color: ReelThemes.goldAccent.withValues(alpha: 0.5),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              onPressed: () {
                setState(() {
                  _showEnglishWordInRegionalMode = true;
                });
              },
              icon: const Icon(Icons.translate_rounded, size: 18),
              label: Text(
                'Show English Word (${widget.shloka.en.vocab.word})',
                style: ReelThemes.uiTextStyle(
                  fontSize: 13,
                  color: ReelThemes.goldAccent,
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _meaningHeading(String lang) {
    switch (lang) {
      case 'mr':
        return 'अर्थ (MEANING)';
      case 'hi':
        return 'अर्थ (MEANING)';
      default:
        return 'MEANING';
    }
  }

  String _lessonHeading(String lang) {
    switch (lang) {
      case 'mr':
        return 'जीवनोपयोगी धडा (LIFE LESSON)';
      case 'hi':
        return 'जीवन की सीख (LIFE LESSON)';
      default:
        return 'LIFE LESSON';
    }
  }
}

class _SectionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.label,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: ReelThemes.goldAccent),
              const SizedBox(width: 6),
              Text(
                label,
                style: ReelThemes.uiTextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: ReelThemes.softGold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _LockedShlokaOverlay extends StatelessWidget {
  final ShlokaModel shloka;
  final String lang;
  final VoidCallback onUnlockTap;

  const _LockedShlokaOverlay({
    required this.shloka,
    required this.lang,
    required this.onUnlockTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(right: 52),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: ReelThemes.goldAccent.withValues(alpha: 0.6),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.workspace_premium_rounded,
              color: ReelThemes.goldAccent,
              size: 46,
            ),
            const SizedBox(height: 12),
            Text(
              'Daily Free Preview Limit Reached',
              textAlign: TextAlign.center,
              style: ReelThemes.uiTextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Unlock all 18 chapters (700 shlokas), offline chapter downloads, and unlimited multilingual listening for ₹99/month.',
              textAlign: TextAlign.center,
              style: ReelThemes.bodyStyle(
                'en',
                fontSize: 14,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ReelThemes.goldAccent,
                  foregroundColor: const Color(0xFF0B1120),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: onUnlockTap,
                child: Text(
                  'Unlock Pro • ₹99 / month',
                  style: ReelThemes.uiTextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0B1120),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
