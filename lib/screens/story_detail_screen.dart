import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_comic.dart';
import '../data/sample_stories.dart';
import '../models/story.dart';
import '../services/language_service.dart';
import '../theme/app_theme.dart';
import '../widgets/language_toggle_button.dart';
import 'comic_reader_screen.dart';
import 'story_reader_screen.dart';

/// The story illustrations are optional in the starter data set. The comic
/// title card is a real bundled illustration, so Home and the detail screen
/// never fall back to a placeholder while the story-art pack is unavailable.
const String bahubaliHeroAsset =
    'assets/images/comics/bahubali/comic_page_14.jpeg';

class BahubaliTitleParts {
  final String title;
  final String subtitle;

  const BahubaliTitleParts(this.title, this.subtitle);

  factory BahubaliTitleParts.fromStory(Story story) {
    final parts = story.title.split(' — ');
    if (parts.length < 2) return BahubaliTitleParts(story.title, '');
    return BahubaliTitleParts(parts.first, parts.skip(1).join(' — '));
  }
}

class BahubaliDetailScreen extends StatelessWidget {
  const BahubaliDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final language = Get.find<LanguageService>();

    return Obx(() {
      language.currentLocale.value;
      final story = bahubaliStory();
      final copy = BahubaliTitleParts.fromStory(story);

      return Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          backgroundColor: AppColors.cream.withValues(alpha: .96),
          surfaceTintColor: Colors.transparent,
          title: Text(
            copy.title,
            style: AppFonts.display(
              Get.locale,
              base: const TextStyle(
                color: AppColors.ink,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: Get.back,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 10),
              child: LanguageToggleButton(),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            child: Column(
              children: [
                _DetailHero(),
                const SizedBox(height: 24),
                Text(
                  copy.title,
                  textAlign: TextAlign.center,
                  style: AppFonts.display(
                    Get.locale,
                    base: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 34,
                      height: 1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (copy.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    copy.subtitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.ink.withValues(alpha: .72),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                _StorybookRule(),
                const SizedBox(height: 16),
                _StoryMetadata(story: story),
                const SizedBox(height: 20),
                Text(
                  'story_detail_description'.tr,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.ink.withValues(alpha: .72),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 24),
                _ReadingChoices(),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _DetailHero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(34),
            bottomRight: Radius.circular(34),
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
          child: AspectRatio(
            aspectRatio: 1.12,
            child: Image.asset(
              bahubaliHeroAsset,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (context, error, stackTrace) => const ColoredBox(
                color: AppColors.parchment,
                child: Center(
                  child: Icon(
                    Icons.auto_stories_rounded,
                    color: AppColors.maroon,
                    size: 54,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -24,
          left: 0,
          right: 0,
          child: Center(child: BalnaduMark(size: 68)),
        ),
      ],
    );
  }
}

class BalnaduMark extends StatelessWidget {
  final double size;

  const BalnaduMark({super.key, this.size = 52});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFFFE9B7),
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: .86),
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.maroonDeep.withValues(alpha: .17),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.temple_hindu_rounded,
            size: size * .52,
            color: AppColors.maroonDeep,
          ),
          Positioned(
            bottom: size * .14,
            child: Icon(
              Icons.menu_book_rounded,
              size: size * .42,
              color: AppColors.maroonDeep,
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryMetadata extends StatelessWidget {
  final Story story;

  const _StoryMetadata({required this.story});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.menu_book_rounded, '${story.chapters.length}', 'chapters'.tr),
      (Icons.movie_creation_outlined, '${story.pages.length}', 'scenes'.tr),
      (Icons.schedule_rounded, '~${story.readingTimeMinutes}', 'min_read'.tr),
      (Icons.auto_stories_rounded, '$bahubaliComicPageCount', 'comic_pages'.tr),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E9),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.goldDeep.withValues(alpha: .18)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Container(
                width: 1,
                height: 36,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                color: AppColors.goldDeep.withValues(alpha: .18),
              ),
            Expanded(child: _MetadataItem(item: items[i])),
          ],
        ],
      ),
    );
  }
}

class _MetadataItem extends StatelessWidget {
  final (IconData, String, String) item;

  const _MetadataItem({required this.item});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(item.$1, size: 20, color: AppColors.goldDeep),
        const SizedBox(height: 5),
        Text(
          item.$2,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.display(
            Get.locale,
            base: const TextStyle(
              color: AppColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          item.$3,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.ink.withValues(alpha: .68),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ReadingChoices extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final choices = [
          _ReadingChoice(
            title: 'read_story'.tr,
            description: 'read_story_description'.tr,
            icon: Icons.menu_book_rounded,
            color: const Color(0xFFFFF0CC),
            iconColor: AppColors.goldDeep,
            onTap: () => Get.to(() => StoryReaderScreen()),
          ),
          _ReadingChoice(
            title: 'read_comic'.tr,
            description: 'read_comic_description'.tr,
            icon: Icons.auto_stories_rounded,
            color: const Color(0xFFF1EAF8),
            iconColor: const Color(0xFF5C3A8C),
            onTap: () => Get.to(() => ComicReaderScreen()),
          ),
        ];
        if (constraints.maxWidth < 350) {
          return Column(
            children: [choices.first, const SizedBox(height: 12), choices.last],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: choices.first),
            const SizedBox(width: 12),
            Expanded(child: choices.last),
          ],
        );
      },
    );
  }
}

class _ReadingChoice extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  const _ReadingChoice({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(25),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(25),
        child: Container(
          height: 250,
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: iconColor.withValues(alpha: .18)),
            boxShadow: [
              BoxShadow(
                color: AppColors.maroonDeep.withValues(alpha: .07),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: .16),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 31),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: AppFonts.display(
                  Get.locale,
                  base: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Expanded(
                child: Text(
                  description,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.ink.withValues(alpha: .74),
                    height: 1.35,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: SizedBox.square(
                  dimension: 48,
                  child: Material(
                    color: iconColor,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: onTap,
                      customBorder: const CircleBorder(),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StorybookRule extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 58,
          height: 1,
          color: AppColors.goldDeep.withValues(alpha: .48),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Icon(Icons.spa_rounded, size: 21, color: AppColors.goldDeep),
        ),
        Container(
          width: 58,
          height: 1,
          color: AppColors.goldDeep.withValues(alpha: .48),
        ),
      ],
    );
  }
}
