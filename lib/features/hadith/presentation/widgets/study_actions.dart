import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../data/hadith_learning_store.dart';
import 'hadith_ui.dart';

/// "Read and understood" / "Memorized" toggle for one hadith.
class StudyStatusBar extends StatelessWidget {
  const StudyStatusBar({super.key, required this.studyKey});

  final String studyKey;

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    final store = HadithLearningStore.instance;
    return ValueListenableBuilder<Box>(
      valueListenable: store.listenable(),
      builder: (context, _, __) {
        final current = store.status(studyKey);
        Widget option(StudyStatus s, IconData icon) {
          final selected = current == s;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () =>
                  store.setStatus(studyKey, selected ? StudyStatus.fresh : s),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: selected ? p.primary : p.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: selected ? p.primary : p.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      selected ? Icons.check_circle_rounded : icon,
                      size: 18,
                      color: selected ? p.onPrimary : p.accent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      s.label,
                      style: TextStyle(
                        color: selected ? p.onPrimary : p.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Row(
          children: [
            option(StudyStatus.understood, Icons.lightbulb_outline_rounded),
            const SizedBox(width: 10),
            option(StudyStatus.memorized, Icons.psychology_alt_rounded),
          ],
        );
      },
    );
  }
}

/// Heart button that saves a hadith to favorites.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.entry, this.color});

  /// Builds the entry to save.
  final SavedHadith Function() entry;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final store = HadithLearningStore.instance;
    return ValueListenableBuilder<Box>(
      valueListenable: store.listenable(),
      builder: (context, _, __) {
        final e = entry();
        final saved = store.isFavorite(e.key);
        return IconButton(
          tooltip: saved ? 'إزالة من المحفوظات' : 'حفظ في المفضلة',
          onPressed: () async {
            final nowSaved = await store.toggleFavorite(e);
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    nowSaved
                        ? 'تمت الإضافة إلى المفضلة'
                        : 'تمت الإزالة من المفضلة',
                  ),
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 2),
                ),
              );
          },
          icon: Icon(
            saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: saved ? HadithPalette.daif : color,
          ),
        );
      },
    );
  }
}
