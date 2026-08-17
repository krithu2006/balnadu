import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../models/story.dart';
import '../services/language_service.dart';
import '../theme/app_theme.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/responsive_layout.dart';
import 'comic_reader_screen.dart';
import 'story_reader_screen.dart';

class BahubaliTitleParts {
  final String title;
  final String subtitle;

  const BahubaliTitleParts(this.title, this.subtitle);

  factory BahubaliTitleParts.fromStory(Story story) {
    if (story.subtitle.isNotEmpty) {
      return BahubaliTitleParts(story.title, story.subtitle);
    }
    final parts = story.title.split(' — ');
    if (parts.length < 2) return BahubaliTitleParts(story.title, '');
    return BahubaliTitleParts(parts.first, parts.skip(1).join(' — '));
  }
}

class BahubaliDetailScreen extends StatelessWidget {
  final ValueChanged<int>? onTabSelected;
  final Story? storyOverride;

  const BahubaliDetailScreen({
    super.key,
    this.onTabSelected,
    this.storyOverride,
  });

  void _selectTab(int index) {
    Get.back();
    if (index == 0 || onTabSelected == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onTabSelected!(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final language = Get.find<LanguageService>();

    return Obx(() {
      language.currentLocale.value;
      final story = storyOverride == null
          ? bahubaliStory()
          : storyForId(storyOverride!.id);
      final copy = BahubaliTitleParts.fromStory(story);

      return Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          toolbarHeight: 64,
          backgroundColor: AppColors.cream,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: Text(
            copy.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.display(
              Get.locale,
              base: TextStyle(
                color: AppColors.ink,
                fontSize: 24,
                height: 1,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: Get.back,
            icon: Icon(Icons.arrow_back_rounded, color: AppColors.maroonDeep),
          ),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 8),
              child: LanguageToggleButton(),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(14),
            child: _GoldRule(width: 142),
          ),
        ),
        body: SafeArea(
          top: false,
          child: ResponsiveContent(
            maxWidth: 900,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final availableHeight = constraints.hasBoundedHeight
                    ? constraints.maxHeight
                    : MediaQuery.sizeOf(context).height - 64 - 70;
                final compact = availableHeight < 690;
                final widthPadding = constraints.maxWidth < 370 ? 12.0 : 16.0;
                final heroHeight = math.min(
                  270.0,
                  math.max(184.0, constraints.maxHeight * .335),
                );
                final titleHeight = compact ? 70.0 : 82.0;
                final metadataHeight = compact ? 88.0 : 98.0;
                final descriptionHeight = compact ? 58.0 : 68.0;
                final actionHeight = compact ? 78.0 : 88.0;
                final gap = compact ? 6.0 : 9.0;

                return SizedBox(
                  height: availableHeight,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      widthPadding,
                      4,
                      widthPadding,
                      6,
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          height: heroHeight,
                          width: double.infinity,
                          child: _DetailHero(assetPath: story.coverImagePath),
                        ),
                        SizedBox(height: gap),
                        SizedBox(
                          height: titleHeight,
                          child: _TitleSection(copy: copy, compact: compact),
                        ),
                        SizedBox(height: gap),
                        SizedBox(
                          height: metadataHeight,
                          child: _StoryMetadata(story: story, compact: compact),
                        ),
                        SizedBox(height: gap),
                        SizedBox(
                          height: descriptionHeight,
                          child: Text(
                            story.description,
                            maxLines: compact ? 2 : 3,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: AppColors.inkSoft,
                                  height: 1.25,
                                  fontSize: compact ? 13.2 : 14.2,
                                ),
                          ),
                        ),
                        const Spacer(),
                        SizedBox(height: gap),
                        SizedBox(
                          height: actionHeight,
                          child: _ReadingChoices(
                            story: story,
                            compact: compact,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: 0,
          onDestinationSelected: _selectTab,
          height: 70,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: 'home'.tr,
            ),
            NavigationDestination(
              icon: const Icon(Icons.search_outlined),
              selectedIcon: const Icon(Icons.search_rounded),
              label: 'search'.tr,
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: const Icon(Icons.person_rounded),
              label: 'profile'.tr,
            ),
          ],
        ),
      );
    });
  }
}

class _DetailHero extends StatelessWidget {
  final String assetPath;

  const _DetailHero({required this.assetPath});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: AppColors.goldDeep.withValues(alpha: .72),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(
              alpha: AppColors.isDark ? .38 : .14,
            ),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: LayoutBuilder(
          builder: (context, constraints) => OverflowBox(
            alignment: Alignment.topCenter,
            minWidth: constraints.maxWidth,
            maxWidth: constraints.maxWidth,
            minHeight: constraints.maxHeight * 3,
            maxHeight: constraints.maxHeight * 3,
            child: Image.asset(
              assetPath,
              width: constraints.maxWidth,
              height: constraints.maxHeight * 3,
              fit: BoxFit.fill,
              errorBuilder: (context, error, stackTrace) => ColoredBox(
                color: AppColors.parchment,
                child: Center(
                  child: Icon(
                    Icons.auto_stories_rounded,
                    color: AppColors.maroon,
                    size: 48,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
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
        color: AppColors.goldTint,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.creamCard.withValues(alpha: .86),
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(
              alpha: AppColors.isDark ? .54 : .17,
            ),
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

class _TitleSection extends StatelessWidget {
  final BahubaliTitleParts copy;
  final bool compact;

  const _TitleSection({required this.copy, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.eco_rounded, color: AppColors.goldDeep, size: 18),
            const SizedBox(width: 8),
            Text(
              copy.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.display(
                Get.locale,
                base: TextStyle(
                  color: AppColors.ink,
                  fontSize: compact ? 29 : 33,
                  height: .98,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.eco_rounded, color: AppColors.goldDeep, size: 18),
          ],
        ),
        if (copy.subtitle.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            copy.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.inkSoft,
              fontSize: compact ? 13.2 : 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 4),
        _GoldRule(width: compact ? 112 : 142),
      ],
    );
  }
}

class _GoldRule extends StatelessWidget {
  final double width;

  const _GoldRule({required this.width});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: width * .42,
          height: 1,
          color: AppColors.goldDeep.withValues(alpha: .42),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Icon(Icons.spa_rounded, size: 15, color: AppColors.goldDeep),
        ),
        Container(
          width: width * .42,
          height: 1,
          color: AppColors.goldDeep.withValues(alpha: .42),
        ),
      ],
    );
  }
}

class _StoryMetadata extends StatelessWidget {
  final Story story;
  final bool compact;

  const _StoryMetadata({required this.story, required this.compact});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.menu_book_rounded, '${story.chapters.length}', 'chapters'.tr),
      (Icons.movie_creation_outlined, '${story.pages.length}', 'scenes'.tr),
      (Icons.schedule_rounded, '~${story.readingTimeMinutes}', 'min_read'.tr),
      (Icons.auto_stories_rounded, '${story.comicPageCount}', 'comic_pages'.tr),
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 5, vertical: compact ? 7 : 9),
      decoration: BoxDecoration(
        color: AppColors.creamWarm,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.goldDeep.withValues(alpha: .22)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(
              alpha: AppColors.isDark ? .24 : .06,
            ),
            blurRadius: 9,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Container(
                width: 1,
                height: compact ? 42 : 48,
                color: AppColors.goldDeep.withValues(alpha: .24),
              ),
            Expanded(
              child: _MetadataItem(item: items[i], compact: compact),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetadataItem extends StatelessWidget {
  final (IconData, String, String) item;
  final bool compact;

  const _MetadataItem({required this.item, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(item.$1, size: compact ? 17 : 19, color: AppColors.goldDeep),
        SizedBox(height: compact ? 2 : 3),
        Text(
          item.$2,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.display(
            Get.locale,
            base: TextStyle(
              color: AppColors.ink,
              fontSize: compact ? 18 : 20,
              height: .95,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          item.$3,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.inkSoft,
            fontSize: compact ? 9.1 : 9.8,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ReadingChoices extends StatelessWidget {
  final Story story;
  final bool compact;

  const _ReadingChoices({required this.story, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ReadingChoice(
            title: 'read_story'.tr,
            icon: Icons.menu_book_rounded,
            color: AppColors.goldTintSoft,
            iconColor: AppColors.goldDeep,
            compact: compact,
            onTap: () => Get.to(() => StoryReaderScreen(story: story)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ReadingChoice(
            title: 'read_comic'.tr,
            icon: Icons.auto_stories_rounded,
            color: AppColors.creamWarm,
            iconColor: AppColors.maroonDeep,
            compact: compact,
            onTap: () => Get.to(() => ComicReaderScreen(story: story)),
          ),
        ),
      ],
    );
  }
}

class _ReadingChoice extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Color iconColor;
  final bool compact;
  final VoidCallback onTap;

  const _ReadingChoice({
    required this.title,
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconSize = compact ? 42.0 : 48.0;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: compact ? 9 : 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColors.goldDeep.withValues(alpha: .30),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow.withValues(
                  alpha: AppColors.isDark ? .26 : .07,
                ),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: iconSize,
                height: iconSize,
                decoration: BoxDecoration(
                  color: AppColors.creamCard.withValues(alpha: .78),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.goldDeep.withValues(alpha: .30),
                  ),
                ),
                child: Icon(icon, color: iconColor, size: compact ? 23 : 26),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.display(
                    Get.locale,
                    base: TextStyle(
                      color: AppColors.ink,
                      fontSize: compact ? 15.5 : 17,
                      fontWeight: FontWeight.w800,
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
