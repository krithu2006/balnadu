import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../data/search_taxonomy.dart';
import '../models/story.dart';
import '../services/language_service.dart';
import '../services/parent_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import '../widgets/balnadu_wordmark.dart';
import '../widgets/glass.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/glass_nav_cluster.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/story_list_card.dart';
import '../widgets/story_image.dart';
import '../widgets/spring_press_feedback.dart';
import '../widgets/heritage_surface.dart';
import '../widgets/jain_heritage.dart';
import 'comic_reader_screen.dart';
import 'story_detail_screen.dart';
import 'story_reader_screen.dart';

/// Registered once in main.dart so changing tabs or languages does not wipe
/// an in-progress search.
class SearchTabController extends GetxController {
  final RxString query = ''.obs;
  final RxSet<String> selectedTags = <String>{}.obs;
  final TextEditingController textController = TextEditingController();
  final FocusNode searchFocusNode = FocusNode();
  bool _readerRouteOpen = false;

  Future<void> openReader(Story story, {required bool comic}) async {
    if (Get.isRegistered<ParentService>() &&
        Get.find<ParentService>().quietHoursBlockAccess) {
      return;
    }
    if (_readerRouteOpen) return;
    requestAcceptedLightHaptic();
    searchFocusNode.unfocus();
    _readerRouteOpen = true;
    try {
      await Get.to<void>(
        () => comic
            ? ComicReaderScreen(story: story)
            : StoryReaderScreen(story: story),
      );
    } finally {
      _readerRouteOpen = false;
    }
  }

  /// Wait for Home's tab rebuild before focusing the field, so a repeated
  /// Search-nav tap opens a keyboard-ready search page even from another tab.
  void focusSearchField() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (searchFocusNode.canRequestFocus) {
        searchFocusNode.requestFocus();
      }
    });
  }

  @override
  void onClose() {
    textController.dispose();
    searchFocusNode.dispose();
    super.onClose();
  }

  void clearQuery() {
    textController.clear();
    query.value = '';
  }

  bool get hasActiveFilter =>
      query.value.trim().isNotEmpty || selectedTags.isNotEmpty;

  void clearAll() {
    clearQuery();
    selectedTags.clear();
  }

  void toggleTag(String id) {
    if (selectedTags.contains(id)) {
      selectedTags.remove(id);
    } else {
      selectedTags.add(id);
    }
  }
}

List<Story> _filterStories(
  List<Story> stories,
  String query,
  Set<String> tags,
) {
  final q = query.trim().toLowerCase();
  return stories
      .where((story) {
        final matchesText =
            q.isEmpty ||
            story.title.toLowerCase().contains(q) ||
            (story.shortTitle?.toLowerCase().contains(q) ?? false) ||
            story.description.toLowerCase().contains(q) ||
            story.location.toLowerCase().contains(q) ||
            (storySearchAliases[story.id]?.any((alias) => alias.contains(q)) ??
                false) ||
            story.characters.any((value) => value.toLowerCase().contains(q)) ||
            story.virtues.any((value) => value.toLowerCase().contains(q)) ||
            [...characterTags, ...virtueTags].any(
              (tag) =>
                  (story.characters.contains(tag.id) ||
                      story.virtues.contains(tag.id)) &&
                  tag.labelKey.tr.toLowerCase().contains(q),
            );
        if (!matchesText) return false;
        if (tags.isEmpty) return true;
        final storyTags = {
          ...story.characters,
          ...story.virtues,
          ...story.festivals,
        };
        return storyTags.any(tags.contains);
      })
      .toList(growable: false);
}

List<SearchTag> _featuredFirst(List<SearchTag> tags, List<String> ids) {
  final rank = {for (var i = 0; i < ids.length; i++) ids[i]: i};
  final ordered = [...tags];
  ordered.sort((a, b) {
    final aRank = rank[a.id] ?? ids.length + tags.indexOf(a);
    final bRank = rank[b.id] ?? ids.length + tags.indexOf(b);
    return aRank.compareTo(bRank);
  });
  return ordered;
}

class SearchTab extends StatelessWidget {
  const SearchTab({super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Refresh the page gradient on color-theme changes.
    final controller = Get.find<SearchTabController>();
    final language = Get.find<LanguageService>();
    void toggleSearchTag(String id) {
      final wasSelected = controller.selectedTags.contains(id);
      controller.toggleTag(id);
      if (controller.selectedTags.contains(id) != wasSelected) {
        requestAcceptedSelectionHaptic();
      }
    }

    return Obx(() {
      language.currentLocale.value;
      final selected = controller.selectedTags;
      final results = _filterStories(
        allStories(),
        controller.query.value,
        selected,
      );

      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppColors.isDark
                ? [AppColors.cream, AppColors.creamTint, AppColors.cream]
                : [AppColors.cream, AppColors.creamWarm, AppColors.creamTint],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: HeritageSurface(anchorViewport: true)),
            SafeArea(
              bottom: false,
              child: ResponsiveContent(
                maxWidth: 960,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRect(
                        key: const ValueKey('discover_scroll_viewport'),
                        child: ListView(
                          key: const ValueKey('discover_scroll_view'),
                          padding: EdgeInsets.fromLTRB(
                            18,
                            80,
                            18,
                            kGlassNavContentUnderlapPadding +
                                GlassNavCluster.bottomSystemClearance(context),
                          ),
                          children: [
                            _SearchField(
                              controller: controller.textController,
                              focusNode: controller.searchFocusNode,
                              hasValue: controller.query.value.isNotEmpty,
                              onChanged: (value) =>
                                  controller.query.value = value,
                              onClear: () {
                                final hadQuery =
                                    controller.textController.text.isNotEmpty ||
                                    controller.query.value.isNotEmpty;
                                controller.clearQuery();
                                if (hadQuery) requestAcceptedLightHaptic();
                              },
                            ),
                            const SizedBox(height: 20),
                            _SectionHeading(
                              label: 'stories_section'.tr,
                              actionLabel: 'view_all'.tr,
                              onAction: () {
                                requestAcceptedLightHaptic();
                                Get.to(() => const AllStoriesPage());
                              },
                            ),
                            const SizedBox(height: 11),
                            if (results.isEmpty)
                              const _EmptyResults()
                            else
                              _StoryRail(stories: results),
                            const SizedBox(height: 22),
                            _DiscoverTagSection(
                              labelKey: 'search_virtues_label',
                              tags: _featuredFirst(virtueTags, const [
                                'Ahimsa',
                                'Humility',
                                'Forgiveness',
                                'Peace',
                              ]),
                              selected: selected,
                              onTap: toggleSearchTag,
                            ),
                            const SizedBox(height: 20),
                            _DiscoverTagSection(
                              labelKey: 'search_characters_label',
                              tags: _featuredFirst(characterTags, const [
                                'Bahubali',
                                'Bharata',
                                'Rishabhanatha',
                              ]),
                              selected: selected,
                              onTap: toggleSearchTag,
                            ),
                            const SizedBox(height: 20),
                            _DiscoverTagSection(
                              labelKey: 'search_festivals_label',
                              tags: _featuredFirst(festivalTags, const [
                                'Paryushan',
                                'MahavirJayanti',
                              ]),
                              selected: selected,
                              onTap: toggleSearchTag,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      child: const Padding(
                        key: ValueKey('discover_fixed_header'),
                        padding: EdgeInsets.fromLTRB(18, 8, 18, 0),
                        child: _DiscoverHeader(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class AllStoriesPage extends StatelessWidget {
  const AllStoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Refresh the page gradient on color-theme changes.
    final language = Get.find<LanguageService>();

    return Obx(() {
      language.currentLocale.value;
      final stories = allStories();

      return Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: AppColors.isDark
                  ? [AppColors.cream, AppColors.creamTint, AppColors.cream]
                  : [AppColors.cream, AppColors.creamWarm, AppColors.creamTint],
            ),
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                child: JainHeritage(HeritageFamily.grantha),
              ),
              SafeArea(
                child: ResponsiveContent(
                  maxWidth: 560,
                  child: FloatingPageOverlay(
                    header: ClearNavigation(
                      child: FloatingPageHeader(
                        title: 'all_stories_title'.tr,
                        backKey: const ValueKey('all_stories_back_button'),
                        titleKey: const ValueKey('all_stories_header_title'),
                      ),
                    ),
                    collapseOnScroll: true,
                    child: FloatingPageScrollView.separated(
                      key: const ValueKey('all_stories_list'),
                      underlapOnScroll: true,
                      padding: EdgeInsets.fromLTRB(
                        18,
                        FloatingPageOverlay.bodyTopPadding,
                        18,
                        24,
                      ),
                      itemCount: stories.isEmpty ? 2 : stories.length + 1,
                      separatorBuilder: (_, index) =>
                          SizedBox(height: index == 0 ? 8 : 16),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return const GranthaDivider();
                        }

                        if (stories.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            child: Center(
                              child: Text(
                                'all_stories_empty'.tr,
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(color: AppColors.inkSoft),
                              ),
                            ),
                          );
                        }

                        final story = stories[index - 1];
                        return SpringPressFeedback.builder(
                          builder: (context, states) => StoryListCard(
                            statesController: states,
                            key: ValueKey('all_stories_card_${story.id}'),
                            story: story,
                            onTap: () {
                              requestAcceptedLightHaptic();
                              Get.to(
                                () =>
                                    BahubaliDetailScreen(storyOverride: story),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _DiscoverHeader extends StatelessWidget {
  const _DiscoverHeader();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final languageWidth = math.min(112.0, constraints.maxWidth * .27);
          return Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    key: const ValueKey('discover_wordmark'),
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: const LiquidNavigationGlass(
                      padding: EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      child: BalnaduWordmark(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                key: const ValueKey('discover_language_selector'),
                width: languageWidth,
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: LanguageToggleButton(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasValue;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.hasValue,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final glow = AppColors.goldDeep.withValues(
      alpha: AppColors.isDark ? .02 : .03,
    );
    return GlassSurface.chrome(
      lens: Lens.field,
      key: const ValueKey('discover_search_field'),
      borderRadius: BorderRadius.circular(28),
      fill: AppColors.glassFillStrong,
      border: Border.all(
        color: AppColors.goldDeep.withValues(
          alpha: AppColors.isDark ? .26 : .20,
        ),
        width: 1.15,
      ),
      boxShadow: [
        BoxShadow(
          color: glow,
          blurRadius: AppColors.isDark ? 10 : 22,
          spreadRadius: AppColors.isDark ? 0 : 1,
        ),
        ...AppColors.glassShadowLifted,
      ],
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        onTapOutside: (_) => focusNode.unfocus(),
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: AppColors.ink,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          hintText: 'search_placeholder'.tr,
          hintStyle: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.inkFaint),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 25,
            color: AppColors.goldDeep,
          ),
          suffixIcon: hasValue
              ? SpringPressFeedback.builder(
                  builder: (context, states) => IconButton(
                    key: const ValueKey('discover_clear_search'),
                    statesController: states,
                    tooltip: MaterialLocalizations.of(context).closeButtonLabel,
                    icon: Icon(Icons.close_rounded, color: AppColors.goldDeep),
                    onPressed: onClear,
                  ),
                )
              : null,
          filled: true,
          fillColor: Colors.transparent,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 17),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String label;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool showChevron;

  const _SectionHeading({
    required this.label,
    this.actionLabel,
    this.onAction,
    this.showChevron = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                softWrap: true,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.goldText,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .8,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                width: 82,
                height: 1.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.goldDeep,
                      AppColors.gold.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (actionLabel != null)
          SpringPressFeedback.builder(
            enabled: onAction != null,
            builder: (context, states) => TextButton.icon(
              statesController: states,
              key: const ValueKey('discover_view_all'),
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.goldText,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(0, 48),
              ),
              label: Text(
                actionLabel!,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              icon: const Icon(Icons.chevron_right_rounded, size: 22),
              iconAlignment: IconAlignment.end,
            ),
          )
        else if (showChevron)
          Icon(Icons.chevron_right_rounded, color: AppColors.goldDeep),
      ],
    );
  }
}

class _StoryRail extends StatelessWidget {
  final List<Story> stories;

  const _StoryRail({required this.stories});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 720;
        final enlarged = MediaQuery.textScalerOf(context).scale(18) > 22;
        final cardWidth = enlarged
            ? math.min(320.0, constraints.maxWidth * .94)
            : wide
            ? math.min(250.0, (constraints.maxWidth - 24) / 3)
            : math.min(190.0, math.max(170.0, constraints.maxWidth * .58));
        // Reserve real text height below the artwork, including translated
        // copy and the user's text scale; positioned text must not cover it.
        double textHeight(String value, TextStyle style) {
          final painter = TextPainter(
            text: TextSpan(text: value, style: style),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            // Account for both card borders as well as the positioned padding.
            // Otherwise a longer localized title can wrap in the widget while
            // the height measurement assumes fewer lines.
          )..layout(maxWidth: cardWidth - 26 - 2.5);
          final height = painter.height;
          painter.dispose();
          return height;
        }

        final cardHeight = stories.fold<double>(208, (height, story) {
          final title = textHeight(
            story.displayTitle,
            DefaultTextStyle.of(context).style.merge(
              AppFonts.display(
                Get.locale,
                base: const TextStyle(
                  fontSize: 18,
                  height: 1.1,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          );
          final description = textHeight(
            story.storyCardDescription,
            DefaultTextStyle.of(context).style.merge(
              const TextStyle(
                fontSize: 13.2,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
          return math.max(height, 134 + title + 5 + description + 13);
        });
        return SizedBox(
          height: cardHeight,
          child: SingleChildScrollView(
            key: const ValueKey('discover_story_rail'),
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var index = 0; index < stories.length; index++) ...[
                  SizedBox(
                    width: cardWidth,
                    height: cardHeight,
                    child: _DiscoverStoryCard(story: stories[index]),
                  ),
                  if (index != stories.length - 1) const SizedBox(width: 12),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DiscoverStoryCard extends StatelessWidget {
  final Story story;

  const _DiscoverStoryCard({required this.story});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);
    return SpringPressFeedback.builder(
      compressionScale: .98,
      enabled: !MediaQuery.accessibleNavigationOf(context),
      builder: (context, states) => Container(
        key: ValueKey('discover_story_${story.id}'),
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: Colors.transparent, width: 1.25),
          boxShadow: [
            BoxShadow(
              color: AppColors.goldDeep.withValues(
                alpha: AppColors.isDark ? .025 : .04,
              ),
              blurRadius: AppColors.isDark ? 9 : 18,
              spreadRadius: AppColors.isDark ? 0 : 1,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: OpticalGlass(
          lens: Lens.artwork,
          press: SpringPressFeedback.animationOf(context),
          radius: radius,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              statesController: states,
              onTap: () => Get.find<SearchTabController>().openReader(
                story,
                comic: false,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (story.cardBannerPath.isNotEmpty)
                    ExcludeSemantics(
                      child: Image.asset(
                        story.cardBannerPath,
                        key: ValueKey('discover_banner_${story.id}'),
                        fit: BoxFit.cover,
                        cacheWidth: 600,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: AppColors.isDark
                            ? [
                                AppColors.creamCard.withValues(alpha: .76),
                                AppColors.creamCard.withValues(alpha: .88),
                              ]
                            : [
                                AppColors.creamCard.withValues(alpha: .76),
                                AppColors.creamCard.withValues(alpha: .88),
                              ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 18,
                    left: 13,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: SizedBox.square(
                        dimension: 99,
                        child: StoryImage(
                          imagePath: story.coverImagePath,
                          imageKey: ValueKey('discover_cover_${story.id}'),
                          fit: BoxFit.contain,
                          cardArtwork: true,
                          cacheWidth: 240,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 3,
                    right: 3,
                    child: Tooltip(
                      message: 'read_comic'.tr,
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          key: ValueKey('discover_comic_${story.id}'),
                          customBorder: const CircleBorder(),
                          onTap: () => Get.find<SearchTabController>()
                              .openReader(story, comic: true),
                          child: SizedBox.square(
                            dimension: 48,
                            child: Center(
                              child: Ink(
                                decoration: BoxDecoration(
                                  color: UiPigments.imageBadgeFill,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.gold.withValues(
                                      alpha: .72,
                                    ),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Icon(
                                    Icons.menu_book_rounded,
                                    size: 18,
                                    color: AppColors.gold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 13,
                    right: 13,
                    top: 134,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          story.displayTitle,
                          softWrap: true,
                          style: AppFonts.display(
                            Get.locale,
                            base: TextStyle(
                              color: AppColors.ink,
                              fontSize: 18,
                              height: 1.1,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          story.storyCardDescription,
                          softWrap: true,
                          style: TextStyle(
                            color: AppColors.inkSoft,
                            fontSize: 13.2,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DiscoverTagSection extends StatelessWidget {
  static const _pillHeight = 54.0;
  static const _pillBreathingRoom = 14.0;
  final String labelKey;
  final List<SearchTag> tags;
  final Set<String> selected;
  final ValueChanged<String> onTap;

  const _DiscoverTagSection({
    required this.labelKey,
    required this.tags,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeading(label: labelKey.tr, showChevron: true),
        const SizedBox(height: 11),
        SizedBox(
          height: _pillHeight + (_pillBreathingRoom * 2),
          child: ListView.separated(
            key: ValueKey('discover_${labelKey}_rail'),
            scrollDirection: Axis.horizontal,
            // This viewport has no surface of its own. The vertical inset
            // keeps every pill's individual shadow within its layout space;
            // Clip.none lets the glow use the Search page's existing side
            // inset instead of creating a hard rectangular crop.
            clipBehavior: Clip.none,
            padding: const EdgeInsets.symmetric(vertical: _pillBreathingRoom),
            itemCount: tags.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final tag = tags[index];
              return _DiscoverChip(
                tag: tag,
                selected: selected.contains(tag.id),
                onTap: () => onTap(tag.id),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DiscoverChip extends StatelessWidget {
  final SearchTag tag;
  final bool selected;
  final VoidCallback onTap;

  const _DiscoverChip({
    required this.tag,
    required this.selected,
    required this.onTap,
  });

  IconData get _icon =>
      tag.icon ??
      switch (tag.id) {
        'Bahubali' => Icons.workspace_premium_rounded,
        'Bharata' => Icons.shield_rounded,
        'Rishabhanatha' || 'Rishabhadeva' => Icons.self_improvement_rounded,
        'Paryushan' => Icons.temple_hindu_rounded,
        'MahavirJayanti' => Icons.spa_rounded,
        'Mahamastakabhisheka' => Icons.water_drop_rounded,
        'Diwali' => Icons.local_fire_department_rounded,
        _ => Icons.person_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark;
    final radius = BorderRadius.circular(27);
    final reducedMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    return SpringPressFeedback.builder(
      compressionScale: .98,
      enabled: !MediaQuery.accessibleNavigationOf(context),
      builder: (context, states) => GlassSurface(
        lens: Lens.button,
        blurSigma: 0,
        borderRadius: radius,
        fill: AppColors.glassFillStrong,
        border: Border.all(
          color: AppColors.softGreen.withValues(
            alpha: selected ? .60 : (isDark ? .20 : .16),
          ),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.softGreen.withValues(
              alpha: isDark ? (selected ? .04 : .02) : (selected ? .06 : .03),
            ),
            blurRadius: isDark ? 8 : (selected ? 16 : 11),
            spreadRadius: isDark ? 0 : (selected ? .5 : 0),
            offset: const Offset(0, 3),
          ),
          ...AppColors.glassShadow,
        ],
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            statesController: states,
            key: ValueKey('discover_chip_${tag.id}'),
            borderRadius: radius,
            onTap: onTap,
            child: AnimatedContainer(
              duration: reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: selected
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.softGreen.withValues(
                            alpha: isDark ? .20 : .17,
                          ),
                          AppColors.softGreen.withValues(
                            alpha: isDark ? .28 : .20,
                          ),
                        ],
                      )
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_icon, size: 20, color: AppColors.softGreen),
                  const SizedBox(width: 8),
                  Text(
                    tag.labelKey.tr,
                    softWrap: false,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults();

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      lens: Lens.card,
      borderRadius: BorderRadius.circular(24),
      fill: AppColors.glassFillStrong,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 150),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 38,
                  color: AppColors.goldDeep,
                ),
                const SizedBox(height: 9),
                Text(
                  'search_no_results'.tr,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.inkSoft,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
