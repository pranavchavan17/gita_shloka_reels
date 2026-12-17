import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/reel_themes.dart';
import '../../../data/models/shloka_model.dart';

class VocabHighlightCard extends StatelessWidget {
  final VocabModel vocab;
  final VoidCallback onSpeak;
  final bool compact;

  const VocabHighlightCard({
    super.key,
    required this.vocab,
    required this.onSpeak,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (vocab.word.trim().isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 12 : 14),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.32),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: ReelThemes.goldAccent.withValues(alpha: 0.45),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: ReelThemes.goldAccent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'ENGLISH VOCAB • LISTEN & LEARN',
                  style: ReelThemes.uiTextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: ReelThemes.goldAccent,
                  ),
                ),
              ),
              const Spacer(),
              Material(
                color: ReelThemes.goldAccent.withValues(alpha: 0.2),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onSpeak,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      Icons.volume_up_rounded,
                      color: ReelThemes.goldAccent,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                vocab.word,
                style: ReelThemes.uiTextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              if (vocab.pronunciation.isNotEmpty)
                Text(
                  '/${vocab.pronunciation}/',
                  style: ReelThemes.uiTextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: ReelThemes.softGold.withValues(alpha: 0.85),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _MeaningChip(
                  label: 'मराठी',
                  value: vocab.meaningMr,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MeaningChip(
                  label: 'हिंदी',
                  value: vocab.meaningHi,
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.08, end: 0);
  }
}

class _MeaningChip extends StatelessWidget {
  final String label;
  final String value;

  const _MeaningChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: ReelThemes.bodyStyle(
              'mr',
              fontSize: 10,
              color: Colors.white60,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ReelThemes.bodyStyle(
              'mr',
              fontSize: 13,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
