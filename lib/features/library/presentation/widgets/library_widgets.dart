import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../workspace/presentation/widgets/membership_widgets.dart';
import '../../domain/library_models.dart';

String contentCategoryLabel(AppLocalizations l10n, ContentCategory category) =>
    switch (category) {
      ContentCategory.mantra => l10n.mantra,
      ContentCategory.aarti => l10n.aarti,
      ContentCategory.chalisa => l10n.chalisa,
      ContentCategory.bhajan => l10n.bhajan,
      ContentCategory.shlok => l10n.shlok,
      ContentCategory.stotra => l10n.stotra,
      ContentCategory.katha => l10n.katha,
      ContentCategory.scripture => l10n.scripture,
      ContentCategory.quote => l10n.quoteLabel,
      ContentCategory.audio => l10n.audioLabel,
      ContentCategory.video => l10n.videoLabel,
    };

IconData contentCategoryIcon(ContentCategory category) => switch (category) {
  ContentCategory.mantra => Icons.self_improvement_rounded,
  ContentCategory.aarti => Icons.local_fire_department_outlined,
  ContentCategory.chalisa => Icons.menu_book_outlined,
  ContentCategory.bhajan => Icons.music_note_outlined,
  ContentCategory.shlok => Icons.auto_stories_outlined,
  ContentCategory.stotra => Icons.auto_stories_outlined,
  ContentCategory.katha => Icons.import_contacts_outlined,
  ContentCategory.scripture => Icons.book_outlined,
  ContentCategory.quote => Icons.format_quote_rounded,
  ContentCategory.audio => Icons.headphones_outlined,
  ContentCategory.video => Icons.play_circle_outline_rounded,
};

String contentLanguageLabel(AppLocalizations l10n, ContentLanguage language) =>
    switch (language) {
      ContentLanguage.english => l10n.english,
      ContentLanguage.hindi => l10n.hindi,
      ContentLanguage.gujarati => l10n.gujarati,
      ContentLanguage.sanskrit => l10n.sanskrit,
      ContentLanguage.other => l10n.other,
    };

/// Compact category shortcut chip used on the Library home row.
class CategoryShortcut extends StatelessWidget {
  const CategoryShortcut({
    required this.category,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final ContentCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? theme.colorScheme.primaryContainer
          : theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 68,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  contentCategoryIcon(category),
                  color: selected
                      ? theme.colorScheme.onPrimaryContainer
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 4),
                Text(
                  contentCategoryLabel(l10n, category),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact content row used across Library lists.
class ContentCard extends StatelessWidget {
  const ContentCard({
    required this.content,
    required this.onTap,
    this.saved = false,
    super.key,
  });

  final SpiritualContent content;
  final VoidCallback onTap;
  final bool saved;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final image = content.imagePath;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (image != null && File(image).existsSync())
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(
                    File(image),
                    width: 46,
                    height: 46,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    contentCategoryIcon(content.category),
                    size: 20,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      content.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 6,
                      children: [
                        StatusChip(
                          label: contentCategoryLabel(l10n, content.category),
                        ),
                        StatusChip(
                          label: content.isWorkspaceContent
                              ? l10n.workspaceLibrary
                              : l10n.digimalaLibrary,
                          tone: content.isWorkspaceContent
                              ? StatusTone.neutral
                              : StatusTone.positive,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (saved)
                Icon(
                  Icons.bookmark_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
