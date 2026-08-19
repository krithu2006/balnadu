import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../data/search_taxonomy.dart';
import '../models/story.dart';
import '../services/language_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import 'home_screen.dart';
import '../widgets/story_card.dart';
import '../widgets/responsive_layout.dart';
import 'comic_reader_screen.dart';
import 'story_reader_screen.dart';

/// Registered once in main.dart (not per-widget) so switching tabs or
/// toggling the language — both of which can reconstruct this widget —
/// doesn't wipe an in-progress search.
class SearchTabController extends GetxController {
  final RxString query = ''.obs;
  final RxSet<String> selectedTags = <String>{}.obs;

  /// Owned here (not rebuilt in the widget) so typing doesn't lose focus —
  /// an Obx-driven rebuild would otherwise hand the TextField a fresh
  /// controller on every keystroke.
  final TextEditingController textController = TextEditingController();

  @override
  void onClose() {
    textController.dispose();
    super.onClose();
  }

  void clearQuery() {
    textController.clear();
    query.value = '';
  }

  bool get hasActiveFilter =>
      query.value.trim().isNotEmpty || selectedTags.isNotEmpty;

  void toggleTag(String id) {
    if (selectedTags.contains(id)) {
      selectedTags.remove(id);
    } else {
      selectedTags.add(id);
    }
  }

  /// From the "Browse by Virtue" grid: replace any active filter with just
  /// this one virtue.
  void browseVirtue(String id) {
    clearQuery();
    selectedTags
      ..clear()
      ..add(id);
  }
}

List<Story> _filterStories(
  List<Story> stories,
  String query,
  Set<String> tags,
) {
  final q = query.trim().toLowerCase();
  return stories.where((s) {
    final matchesText =
        q.isEmpty ||
        s.title.toLowerCase().contains(q) ||
        s.description.toLowerCase().contains(q) ||
        s.characters.any((c) => c.toLowerCase().contains(q)) ||
        s.virtues.any((v) => v.toLowerCase().contains(q));
    if (!matchesText) return false;
    if (tags.isEmpty) return true;
    final storyTags = {...s.characters, ...s.virtues, ...s.festivals};
    return storyTags.any(tags.contains);
  }).toList();
}

class SearchTab extends StatelessWidget {
  const SearchTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SearchTabController>();
    final languageService = Get.find<LanguageService>();

    return Obx(() {
      languageService.currentLocale.value;
      final query = controller.query.value;
      final selected = controller.selectedTags;
      final hasFilter = controller.hasActiveFilter;
      final results = _filterStories(allStories(), query, selected);

      return SafeArea(
        child: ResponsiveContent(
          maxWidth: 960,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                child: _SearchField(
                  controller: controller.textController,
                  hasValue: query.isNotEmpty,
                  onChanged: (v) => controller.query.value = v,
                  onClear: controller.clearQuery,
                ),
              ),
              _TagSection(
                labelKey: 'search_virtues_label',
                tags: virtueTags,
                selected: selected,
                onTap: controller.toggleTag,
              ),
              _TagSection(
                labelKey: 'search_characters_label',
                tags: characterTags,
                selected: selected,
                onTap: controller.toggleTag,
              ),
              _TagSection(
                labelKey: 'search_festivals_label',
                tags: festivalTags,
                selected: selected,
                onTap: controller.toggleTag,
              ),
              const SizedBox(height: 4),
              Expanded(
                child: hasFilter
                    ? (results.isEmpty
                          ? const _EmptyResults()
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                10,
                                20,
                                24 + kGlassNavBarInset,
                              ),
                              itemCount: results.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 16),
                              itemBuilder: (context, i) => StoryCard(
                                story: results[i],
                                onRead: () => Get.to(
                                  () => StoryReaderScreen(story: results[i]),
                                ),
                                onComic: () => Get.to(
                                  () => ComicReaderScreen(story: results[i]),
                                ),
                                comicPageCount: results[i].comicPageCount,
                              ),
                            ))
                    : _BrowseByVirtueGrid(onTap: controller.browseVirtue),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final bool hasValue;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchField({
    required this.controller,
    required this.hasValue,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: glassDecoration(radius: 24),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: Theme.of(context).textTheme.bodyLarge,
        decoration: InputDecoration(
          hintText: 'search_placeholder'.tr,
          hintStyle: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: AppColors.inkFaint),
          prefixIcon: Icon(Icons.search_rounded, color: AppColors.maroon),
          suffixIcon: hasValue
              ? IconButton(
                  icon: Icon(Icons.close_rounded, color: AppColors.maroon),
                  onPressed: onClear,
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

class _TagSection extends StatelessWidget {
  final String labelKey;
  final List<SearchTag> tags;
  final Set<String> selected;
  final ValueChanged<String> onTap;

  const _TagSection({
    required this.labelKey,
    required this.tags,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20, bottom: 6),
            child: Text(
              labelKey.tr,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.inkFaint,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: tags.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final tag = tags[i];
                return _ToggleChip(
                  label: tag.labelKey.tr,
                  icon: tag.icon,
                  selected: selected.contains(tag.id),
                  onTap: () => onTap(tag.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleChip({
    required this.label,
    required this.onTap,
    required this.selected,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.brightOrange : AppColors.creamCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? AppColors.brightOrange
                  : AppColors.saffron.withValues(alpha: 0.5),
              width: 1.4,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.brightOrange.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: selected ? Colors.white : AppColors.saffronDeep,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected ? Colors.white : AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrowseByVirtueGrid extends StatelessWidget {
  final ValueChanged<String> onTap;

  const _BrowseByVirtueGrid({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24 + kGlassNavBarInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'search_browse_by_virtue'.tr,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: 1.15,
            children: [
              for (final tag in virtueTags)
                _VirtueBrowseCard(tag: tag, onTap: () => onTap(tag.id)),
            ],
          ),
        ],
      ),
    );
  }
}

class _VirtueBrowseCard extends StatelessWidget {
  final SearchTag tag;
  final VoidCallback onTap;

  const _VirtueBrowseCard({required this.tag, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // GlassSurface + a transparent Material for the ink response, rather
    // than Material's own colour/elevation — same reasoning as the story
    // cards: this rests on the page, so no backdrop blur (see GlassSurface).
    return GlassSurface(
      borderRadius: BorderRadius.circular(22),
      sheen: false,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.saffron.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(tag.icon, size: 30, color: AppColors.saffronDeep),
                ),
                const SizedBox(height: 12),
                Text(
                  tag.labelKey.tr,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 56,
              color: AppColors.saffron.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 12),
            Text(
              'search_no_results'.tr,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: AppColors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}
