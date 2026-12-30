import 'package:flutter/rendering.dart' show RenderProxyBox;
import '../widgets/artwork_flight.dart';
import '../widgets/balnadu_motion.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/story_discovery.dart';
import '../services/profile_service.dart';
import '../services/progress_service.dart';
import '../services/in_app_notifications.dart';
import 'discovery_dialog.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../data/discovery_text.dart';
import '../models/story.dart';
import '../services/language_service.dart';
import '../services/parent_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import '../widgets/balnadu_wordmark.dart';
import '../widgets/glass.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/glass_nav_cluster.dart';
import 'package:flutter/services.dart' show SystemChannels;
import '../widgets/responsive_layout.dart';
import '../widgets/story_list_card.dart';
import '../widgets/search_lens.dart';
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

  final inputKey = GlobalKey();
  final librarySearch = false.obs;

  void focusSearchField() {
    if (library.value || hasActiveFilter) librarySearch.value = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isClosed ||
          searchFocusNode.context == null ||
          !searchFocusNode.canRequestFocus) {
        return;
      }
      if (searchFocusNode.hasFocus) {
        // Android Back can hide the keyboard without clearing field focus.
        SystemChannels.textInput.invokeMethod<void>('TextInput.show');
      } else {
        searchFocusNode.requestFocus();
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  final filters = const DiscoveryFilters().obs;
  final library = false.obs;
  final history = <String>[].obs;
  final typing = false.obs;
  final _catalogues = <String, DiscoveryIndex>{};
  DiscoveryIndex index(String locale) =>
      _catalogues.putIfAbsent(locale, () => DiscoveryIndex(allStories()));
  void retry() {
    _catalogues.clear();
    filters.refresh();
  }

  String? _owner;
  SharedPreferences? _prefs;
  String? get owner {
    if (!Get.isRegistered<ProfileService>()) return null;
    final profile = Get.find<ProfileService>().activeProfileId.value;
    final inbox = InAppNotifications.maybe;
    final scope = inbox?.scope;
    if (profile.isEmpty || inbox != null && scope == null) return null;
    return ProfileService.scopedKeyFor(
      profile,
      'search_v1_${InAppNotifications.storageKey((profileId: profile, accountId: scope?.accountId))}',
    );
  }

  bool _bound = false;
  bool bind(String? key) {
    if (_bound && _owner == key) return true;
    final reset = _bound;
    _bound = true;
    _owner = key;
    _prefs = null;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (isClosed || _owner != key) return;
      if (reset) {
        clearAll();
        history.clear();
        filters.refresh();
        searchFocusNode.unfocus();
      }
      if (key == null) return;
      final prefs = await SharedPreferences.getInstance();
      if (isClosed || _owner != key) return;
      _prefs = prefs;
      history.assignAll(prefs.getStringList(key) ?? []);
    });
    return !reset;
  }

  void saveHistory(Iterable<String> next) {
    if (_owner != owner) return;
    final copy = next.take(8).toList();
    history.assignAll(copy);
    if (_owner != null) _prefs?.setStringList(_owner!, copy);
  }

  void confirm(String input) {
    final value = input.trim().replaceAll(RegExp(r'\s+'), ' ');
    final key = canonicalQuery(value);
    typing.value = false;
    searchFocusNode.unfocus();
    if (key.isEmpty) return;
    textController.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    query.value = value;
    if (value.length <= 160) {
      saveHistory([value, ...history.where((e) => canonicalQuery(e) != key)]);
    }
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
    typing.value = false;
  }

  bool get hasActiveFilter =>
      query.value.trim().isNotEmpty ||
      filters.value.count > 0 ||
      selectedTags.isNotEmpty;
  void clearAll() {
    clearQuery();
    filters.value = const DiscoveryFilters();
    selectedTags.clear();
    librarySearch.value = false;
    library.value = false;
  }
}

class SearchTab extends StatefulWidget {
  const SearchTab({super.key, this.onTabSelected, this.keyboardOpen = false});
  final bool keyboardOpen;
  final ValueChanged<int>? onTabSelected;
  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  final c = Get.find<SearchTabController>();
  final scroll = ScrollController(keepScrollOffset: false);
  final scrolled = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      // Hysteresis avoids pulsing on tiny reversals at the threshold.
      if (scroll.offset >= 56) scrolled.value = true;
      if (scroll.offset <= 8) scrolled.value = false;
    });
  }

  final filterKey = GlobalKey(), valuesKey = GlobalKey();
  bool opening = false;
  @override
  void dispose() {
    scroll.dispose();
    scrolled.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(SearchTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.keyboardOpen && !widget.keyboardOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            !opening &&
            c.query.value.isEmpty &&
            !widget.keyboardOpen) {
          c.librarySearch.value = false;
        }
      });
    }
  }

  void top() {
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void reset() {
    c.searchFocusNode.unfocus();
    c.clearAll();
    top();
  }

  void apply(DiscoveryFilters filters) {
    c.searchFocusNode.unfocus();
    c.typing.value = false;
    c.librarySearch.value = false;
    c.filters.value = filters;
    top();
  }

  Future<void> details(Story story) async {
    if (opening ||
        Get.isRegistered<ParentService>() &&
            Get.find<ParentService>().quietHoursBlockAccess) {
      return;
    }
    opening = true;
    requestAcceptedLightHaptic();
    final restore = c.searchFocusNode.hasFocus;
    final owner = c.owner;
    if (c.query.value.trim().isNotEmpty) c.confirm(c.query.value);
    c.searchFocusNode.unfocus();
    try {
      await Get.to<void>(
        () => StoryDetailScreen(
          storyOverride: story,
          onTabSelected: widget.onTabSelected,
          artworkTag: ValueKey('discover_cover_${story.id}'),
        ),
        transition: Transition.noTransition,
        duration: BalnaduMotion.artwork,
      );
      if (mounted && restore && owner == c.owner) c.focusSearchField();
    } finally {
      opening = false;
    }
  }

  Future<void> popup(
    DiscoveryIndex index,
    Map<String, ReadingState> states, {
    bool values = false,
  }) async {
    if (opening) return;
    opening = true;
    final owner = c.owner;
    requestAcceptedLightHaptic();
    final restore = c.searchFocusNode.hasFocus;
    c.searchFocusNode.unfocus();
    try {
      final chosen = await discoveryDialog(
        context,
        origin: (values ? valuesKey : filterKey).currentContext!,
        index: index,
        states: states,
        query: c.query.value,
        initial: c.filters.value,
        valuesOnly: values,
      );
      if (!mounted || owner != c.owner) return;
      if (chosen != null) {
        apply(chosen);
        if (chosen.count == 0) c.library.value = true;
      } else if (restore) {
        c.focusSearchField();
      }
    } finally {
      opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final active = TickerMode.valuesOf(context).enabled;
    final language = Get.find<LanguageService>();
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.cream, AppColors.creamWarm, AppColors.creamTint],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: HeritageSurface(
              anchorViewport: true,
              strength: AppColors.isDark ? .13 : 1,
            ),
          ),
          SafeArea(
            bottom: false,
            child: ResponsiveContent(
              maxWidth: 820,
              child: LayoutBuilder(
                builder: (context, box) {
                  final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
                  final compact = box.maxHeight < 308;
                  final pad = box.maxWidth < 360 ? 14.0 : 18.0;
                  final h = math.max(56.0, 26 + 27 * scale);
                  final bottom =
                      widget.keyboardOpen ||
                          MediaQuery.viewInsetsOf(context).bottom > 0 ||
                          ResponsiveLayout.isDesktop(context)
                      ? 24.0
                      : kGlassNavContentUnderlapPadding +
                            GlassNavCluster.bottomSystemClearance(context);
                  return Obx(() {
                    final locale = language.currentLocale.value.languageCode;
                    final filters = c.filters.value;
                    if (!c.bind(c.owner)) return const SizedBox.shrink();
                    DiscoveryIndex index;
                    try {
                      index = c.index(locale);
                    } catch (_) {
                      index = DiscoveryIndex([]);
                    }
                    final states = index.snapshot(
                      Get.isRegistered<ProgressService>()
                          ? Get.find<ProgressService>()
                          : null,
                    );
                    final query = c.query.value;
                    final results = c.hasActiveFilter || c.library.value;
                    final hits = index.find(
                      query,
                      filters,
                      states,
                      tags: c.selectedTags,
                    );
                    final recent = c.history.toList();

                    final suggestions =
                        results && c.typing.value && query.trim().isNotEmpty
                        ? hits
                              .map((e) => e.item.story.title)
                              .where(
                                (t) =>
                                    canonicalQuery(t) != canonicalQuery(query),
                              )
                              .take(3)
                              .toList()
                        : <String>[];
                    final empty = index.entries.isEmpty;
                    return PopScope(
                      canPop: !active || !results,
                      onPopInvokedWithResult: (didPop, _) {
                        if (active && !didPop && results) reset();
                      },
                      child: ClipRect(
                        key: const ValueKey('discover_scroll_viewport'),
                        // Paint the measured header above the list. Its scroll extent
                        // supplies the initial inset, while its paint extent remains pinned.
                        child: CustomScrollView(
                          key: const ValueKey('discover_scroll_view'),
                          controller: scroll,
                          physics: const ClampingScrollPhysics(),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          slivers: [
                            PinnedHeaderSliver(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (results)
                                    Padding(
                                      padding: EdgeInsets.fromLTRB(
                                        pad,
                                        6,
                                        pad,
                                        0,
                                      ),
                                      child: Row(
                                        children: [
                                          Tooltip(
                                            message: DiscoveryText.back.label,
                                            child: SearchLens(
                                              key: const ValueKey(
                                                'discover_section',
                                              ),
                                              lens: Lens.search,
                                              radius: 24,
                                              tint: Theme.of(
                                                context,
                                              ).colorScheme.surface,
                                              onTap: () {
                                                requestAcceptedLightHaptic();
                                                reset();
                                              },
                                              child: SizedBox.square(
                                                dimension: 48,
                                                child: Icon(
                                                  Icons.arrow_back_rounded,
                                                  color: AppColors.ink,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: _ResultsSearch(
                                              scrolled: scrolled,
                                              expanded:
                                                  c.librarySearch.value ||
                                                  query.isNotEmpty,
                                              bar: _Bar(
                                                c,
                                                h,
                                                filterKey,
                                                0,
                                                null,
                                                top,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  else ...[
                                    if (!compact)
                                      Padding(
                                        padding: EdgeInsets.fromLTRB(
                                          pad,
                                          2,
                                          pad,
                                          6,
                                        ),
                                        child: const _DiscoverHeader(
                                          key: ValueKey(
                                            'discover_fixed_header',
                                          ),
                                        ),
                                      ),
                                    Padding(
                                      key: const ValueKey(
                                        'discover_input_dock',
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: pad,
                                      ),
                                      child: _Bar(
                                        c,
                                        h,
                                        filterKey,
                                        filters.count,
                                        () => popup(index, states),
                                        top,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(
                                pad,
                                results ? 2 : 14,
                                pad,
                                bottom + 18,
                              ),
                              sliver: SliverList.builder(
                                itemCount: empty || !results
                                    ? 1
                                    : 1 + math.max(hits.length, 1),
                                itemBuilder: (context, i) {
                                  if (empty) {
                                    return _Empty(
                                      DiscoveryText.unavailable,
                                      DiscoveryText.retry,
                                      c.retry,
                                    );
                                  }
                                  if (!results) {
                                    return _Landing(
                                      c,
                                      recent,
                                      valuesKey,
                                      () {
                                        popup(index, states, values: true);
                                      },
                                      (s) {
                                        requestAcceptedLightHaptic();
                                        c.librarySearch.value = false;
                                        c.library.value =
                                            s == ReadingStatus.any;
                                        apply(DiscoveryFilters(status: s));
                                      },
                                      top,
                                    );
                                  }
                                  if (i == 0) {
                                    return _ResultsHeader(
                                      filters,
                                      suggestions,
                                      apply,
                                      (q) {
                                        c.confirm(q);
                                        top();
                                      },
                                    );
                                  }
                                  if (hits.isEmpty) {
                                    final message = query.trim().isNotEmpty
                                        ? DiscoveryText.empty
                                        : filters.values.isNotEmpty
                                        ? DiscoveryText.noFilter
                                        : switch (filters.status) {
                                            ReadingStatus.unread =>
                                              DiscoveryText.noUnread,
                                            ReadingStatus.reading =>
                                              DiscoveryText.noPartial,
                                            ReadingStatus.completed =>
                                              DiscoveryText.noFinished,
                                            _ => DiscoveryText.noFilter,
                                          };
                                    return _Empty(
                                      message,
                                      DiscoveryText.clearBoth,
                                      reset,
                                    );
                                  }
                                  final hit = hits[i - 1];
                                  return _Result(
                                    hit,
                                    () => details(hit.item.story),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  });
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Only the results viewport can lose its main field. Keep the landing
/// header pinned. The same lens grows to fit the editor, whose layout and
/// selection never depend on the current animation width.
class _ResultsSearch extends StatelessWidget {
  const _ResultsSearch({
    required this.scrolled,
    required this.expanded,
    required this.bar,
  });
  final ValueNotifier<bool> scrolled;
  final bool expanded;
  final _Bar bar;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: scrolled,
    builder: (context, away, _) {
      final visible = expanded || away;
      return IgnorePointer(
        ignoring: !visible,
        child: ExcludeSemantics(
          excluding: !visible,
          child: TweenAnimationBuilder<double>(
            tween: Tween(
              end: expanded
                  ? 1.0
                  : visible
                  ? 0.0
                  : -1.0,
            ),
            curve: BalnaduMotion.transfer,
            duration: BalnaduMotion.duration(context, BalnaduMotion.component),
            child: expanded ? _PinnedEditor(child: bar.editor(context)) : null,
            builder: (context, value, editor) {
              if (value <= -1 && !visible) return const SizedBox.shrink();
              final reveal = value.clamp(0.0, 1.0);
              return LayoutBuilder(
                builder: (context, bounds) {
                  final width = 48 + (bounds.maxWidth - 48) * reveal;
                  final height = 48 + (bar.height - 48) * reveal;
                  return Align(
                    alignment: Alignment.centerRight,
                    child: Transform.translate(
                      offset: Offset(0, -12 * math.min(value, 0)),
                      child: Opacity(
                        opacity: (1 + value).clamp(0, 1),
                        child: SizedBox(
                          width: width,
                          height: height,
                          child: SearchLens(
                            key: ValueKey(
                              expanded
                                  ? 'discover_search_field'
                                  : 'discover_compact_search',
                            ),
                            lens: Lens.search,
                            tint: Theme.of(context).colorScheme.surface,
                            radius:
                                24 -
                                4 * reveal +
                                2 * math.sin(math.pi * reveal),
                            onTap: expanded
                                ? null
                                : () {
                                    requestAcceptedLightHaptic();
                                    bar.c.focusSearchField();
                                  },
                            child: expanded
                                ? ClipRect(
                                    child: OverflowBox(
                                      alignment: Alignment.centerLeft,
                                      minWidth: bounds.maxWidth,
                                      maxWidth: bounds.maxWidth,
                                      minHeight: bar.height,
                                      maxHeight: bar.height,
                                      child: editor,
                                    ),
                                  )
                                : Transform.scale(
                                    scale:
                                        .72 + .28 * (1 + math.min(0.0, value)),
                                    child: Icon(
                                      Icons.search_rounded,
                                      semanticLabel: DiscoveryText.search.label,
                                      color: AppColors.goldText,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      );
    },
  );
}

/// The pinned header is already on screen. The IME asks EditableText to
/// reveal its caret on every inset change. Passing that up to the sliver
/// viewport would scroll the results back to the header's *logical* origin.
/// The editor still performs its own horizontal caret scrolling.
class _PinnedEditor extends SingleChildRenderObjectWidget {
  const _PinnedEditor({required super.child});
  @override
  RenderProxyBox createRenderObject(BuildContext context) => _PinnedEditorBox();
}

class _PinnedEditorBox extends RenderProxyBox {
  @override
  void showOnScreen({
    RenderObject? descendant,
    Rect? rect,
    Duration duration = Duration.zero,
    Curve curve = Curves.ease,
  }) {}
}

class _Bar extends StatelessWidget {
  const _Bar(
    this.c,
    this.height,
    this.filterKey,
    this.count,
    this.filter,
    this.top,
  );
  final SearchTabController c;
  final double height;
  final GlobalKey filterKey;
  final int count;
  final VoidCallback? filter;
  final VoidCallback top;
  Widget editor(BuildContext context) {
    final theme = Theme.of(context);
    final accent = AppColors.goldText;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: c.searchFocusNode.requestFocus,
      excludeFromSemantics: true,
      child: Row(
        children: [
          SizedBox(
            width: 46,
            child: Icon(Icons.search_rounded, size: 23, color: accent),
          ),
          Expanded(
            child: Semantics(
              label: DiscoveryText.search.label,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  if (c.query.value.isEmpty)
                    ExcludeSemantics(
                      child: IgnorePointer(
                        child: Text(
                          DiscoveryText.search.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: AppColors.inkSoft,
                            shadows: LiquidNavigationGlass.foregroundShadows(
                              context,
                            ),
                          ),
                        ),
                      ),
                    ),
                  TextField(
                    key: c.inputKey,
                    controller: c.textController,
                    focusNode: c.searchFocusNode,
                    textInputAction: TextInputAction.search,
                    textAlignVertical: TextAlignVertical.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: AppColors.ink,
                    ),
                    decoration: null,
                    onChanged: (value) {
                      c.query.value = value;
                      c.typing.value = true;
                      top();
                    },
                    onSubmitted: (value) {
                      c.confirm(value);
                      top();
                    },
                  ),
                ],
              ),
            ),
          ),
          if (c.query.value.isNotEmpty)
            IconButton(
              key: const ValueKey('discover_clear_search'),
              enableFeedback: false,
              tooltip: DiscoveryText.clearSearch.label,
              color: AppColors.ink,
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                if (c.query.value.isEmpty) return;
                requestAcceptedLightHaptic();
                c.clearQuery();
                top();
              },
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = AppColors.goldText;
    final radius = math.min(22.0, height * .36);
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SearchLens(
              key: const ValueKey('discover_search_field'),
              lens: Lens.search,
              tint: theme.colorScheme.surface,
              radius: radius,
              child: editor(context),
            ),
          ),
          if (filter != null) ...[
            const SizedBox(width: 10),
            SizedBox.square(
              key: filterKey,
              dimension: height,
              child: SearchLens(
                key: const ValueKey('discover_filter'),
                lens: Lens.search,
                tint: theme.colorScheme.surface,
                radius: radius,
                onTap: filter,
                child: Center(
                  child: Semantics(
                    label: DiscoveryText.filter.label,
                    value: count == 0 ? null : '$count',
                    child: Badge(
                      isLabelVisible: count > 0,
                      backgroundColor: AppColors.ink,
                      textColor: AppColors.cream,
                      label: Text('$count'),
                      child: Icon(Icons.tune_rounded, color: accent),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Widget _section(BuildContext context, String label) => Text(
  label,
  style: Theme.of(context).textTheme.titleMedium?.copyWith(
    color: AppColors.ink,
    fontWeight: FontWeight.w800,
  ),
);

class _Landing extends StatelessWidget {
  const _Landing(
    this.c,
    this.recent,
    this.valuesKey,
    this.values,
    this.browse,
    this.top,
  );
  final SearchTabController c;
  final List<String> recent;
  final GlobalKey valuesKey;
  final VoidCallback values, top;
  final ValueChanged<ReadingStatus> browse;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _section(context, DiscoveryText.explore.label),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth;
            final size = MediaQuery.textScalerOf(context).scale(16);
            final cols = width >= math.max(284, size * 15) ? 2 : 1;

            const gap = 12.0;
            final side = (width - gap * (cols - 1)) / cols;
            final compact = side < 156;
            final inset = (side * .06).clamp(8.0, 24.0);
            final iconSide = compact ? 30.0 : (side * .22).clamp(39.0, 60.0);
            final titleStyle = theme.textTheme.titleMedium!.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: compact ? 15 : (side * .08).clamp(16.0, 22.0),
              color: AppColors.ink,
            );
            final noteStyle = theme.textTheme.bodySmall!.copyWith(
              color: AppColors.inkSoft,
              fontSize: compact ? 12 : (side * .065).clamp(13.0, 17.0),
            );
            // Measure every translation at the same inner width. Reserve the
            // tallest slot in each row of text, including wrapped subtitles.
            double slot(TextStyle style, List<DiscoveryText> labels) {
              final painter = TextPainter(
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
                locale: Localizations.localeOf(context),
              );
              double height = 0;
              for (final label in labels) {
                painter.text = TextSpan(text: label.label, style: style);
                painter.layout(maxWidth: side - 2 * inset);
                height = math.max(height, painter.height);
              }
              painter.dispose();
              return height.ceilToDouble();
            }

            final titleHeight = slot(titleStyle, [
              DiscoveryText.library,
              DiscoveryText.byValue,
              DiscoveryText.unread,
              DiscoveryText.reading,
            ]);
            final noteHeight = slot(noteStyle, [
              DiscoveryText.libraryNote,
              DiscoveryText.valuesNote,
              DiscoveryText.unreadNote,
              DiscoveryText.readingNote,
            ]);
            final height = math.max(
              cols == 1 ? 142.0 : side,
              2 * inset + iconSide + 9 + titleHeight + noteHeight,
            );
            Widget tile(
              String id,
              IconData icon,
              Color color,
              DiscoveryText title,
              DiscoveryText note,
              VoidCallback action,
            ) {
              return SearchLens(
                key: ValueKey('discover_$id'),
                onTap: action,
                lens: Lens.control,
                radius: 22,
                child: Padding(
                  padding: EdgeInsets.all(inset),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: .115),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: SizedBox.square(
                              dimension: iconSide,
                              child: Icon(
                                icon,
                                size: iconSide * .6,
                                color: color,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.north_east_rounded,
                            size: 17,
                            color: color,
                          ),
                        ],
                      ),
                      const Spacer(flex: 2),
                      SizedBox(
                        height: titleHeight,
                        child: Text(title.label, style: titleStyle),
                      ),
                      const SizedBox(height: 3),
                      SizedBox(
                        height: noteHeight,
                        child: Text(note.label, style: noteStyle),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
              );
            }

            final cards = [
              tile(
                'view_all',
                Icons.local_library_outlined,
                AppColors.goldText,
                DiscoveryText.library,
                DiscoveryText.libraryNote,
                () => browse(ReadingStatus.any),
              ),
              KeyedSubtree(
                key: valuesKey,
                child: tile(
                  'values',
                  Icons.volunteer_activism_outlined,
                  AppColors.softGreenDeep,
                  DiscoveryText.byValue,
                  DiscoveryText.valuesNote,
                  values,
                ),
              ),
              tile(
                'unread',
                Icons.menu_book_rounded,
                AppColors.clay,
                DiscoveryText.unread,
                DiscoveryText.unreadNote,
                () => browse(ReadingStatus.unread),
              ),
              tile(
                'reading',
                Icons.auto_stories_outlined,
                AppColors.violet,
                DiscoveryText.reading,
                DiscoveryText.readingNote,
                () => browse(ReadingStatus.reading),
              ),
            ];

            return Padding(
              padding: const EdgeInsets.only(bottom: gap),
              child: Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final card in cards)
                    SizedBox(width: side, height: height, child: card),
                ],
              ),
            );
          },
        ),
        if (recent.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _section(context, DiscoveryText.recent.label),
              TextButton(
                onPressed: () {
                  requestAcceptedLightHaptic();
                  c.saveHistory([]);
                },
                child: Text(DiscoveryText.clearAll.label),
              ),
            ],
          ),
          for (final q in recent)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: AppColors.ink.withValues(alpha: .10),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SpringPressFeedback.builder(
                      builder: (context, states) => InkWell(
                        statesController: states,
                        enableFeedback: false,
                        onTap: () {
                          requestAcceptedLightHaptic();
                          c.confirm(q);
                          top();
                        },
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 54),
                          child: Row(
                            children: [
                              Icon(
                                Icons.history_rounded,
                                size: 20,
                                color: AppColors.goldText,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  q,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '${DiscoveryText.remove.label} $q',
                    onPressed: () {
                      requestAcceptedSelectionHaptic();
                      c.saveHistory(recent.where((e) => e != q));
                    },
                    enableFeedback: false,
                    icon: const Icon(Icons.close_rounded, size: 19),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _ResultsHeader extends StatelessWidget {
  const _ResultsHeader(this.f, this.suggestions, this.apply, this.select);
  final DiscoveryFilters f;
  final List<String> suggestions;
  final ValueChanged<DiscoveryFilters> apply;
  final ValueChanged<String> select;
  @override
  Widget build(BuildContext context) {
    void change(DiscoveryFilters next) {
      requestAcceptedSelectionHaptic();
      apply(next);
    }

    Widget chip(String label, DiscoveryFilters next) => SearchLens(
      key: ValueKey('remove_$label'),
      radius: 18,
      onTap: () => change(next),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(label, style: TextStyle(color: AppColors.ink)),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.close_rounded,
                size: 17,
                semanticLabel: DiscoveryText.remove.label,
                color: AppColors.ink,
              ),
            ],
          ),
        ),
      ),
    );
    final chips = Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        if (f.status != ReadingStatus.any)
          chip(f.status.text.label, f.withStatus(ReadingStatus.any)),
        for (final id in f.values) chip(searchValues[id]!.label, f.toggle(id)),
        if (f.alpha)
          chip(
            f.descending ? "Z–A" : DiscoveryText.alpha.label,
            f.withSort(false),
          ),
        if (f.count > 0)
          TextButton(
            onPressed: () => change(const DiscoveryFilters()),
            child: Text(DiscoveryText.clearFilters.label),
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (suggestions.isNotEmpty) ...[
          _section(context, DiscoveryText.suggestions.label),
          for (final suggestion in suggestions)
            TextButton(
              onPressed: () {
                requestAcceptedSelectionHaptic();
                select(suggestion);
              },
              child: Row(
                children: [
                  const Icon(Icons.north_west, size: 17),
                  const SizedBox(width: 8),
                  Expanded(child: Text(suggestion)),
                ],
              ),
            ),
        ],
        if (BalnaduMotion.reduced(context))
          chips
        else
          AnimatedSize(
            curve: BalnaduMotion.transfer,
            duration: BalnaduMotion.component,
            alignment: Alignment.topLeft,
            child: chips,
          ),
        const SizedBox(height: 10),
      ],
    );
  }
}

class _Result extends StatelessWidget {
  const _Result(this.hit, this.open);
  final SearchHit hit;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final story = hit.item.story;
    final activity = hit.reading;
    final small = theme.bodySmall?.copyWith(
      color: AppColors.inkSoft,
      fontSize: 13,
    );
    final photo = ArtworkFlight(
      tag: ValueKey('discover_cover_${story.id}'),
      radius: 13,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Image.asset(
          story.coverImagePath,
          key: ValueKey('discover_cover_${story.id}'),
          fit: BoxFit.contain,
          width: 84,
          height: 98,
          cacheWidth: (118 * MediaQuery.devicePixelRatioOf(context)).round(),
          excludeFromSemantics: true,
          errorBuilder: (_, e, s) => const SizedBox.square(
            dimension: 72,
            child: Icon(Icons.book_outlined),
          ),
        ),
      ),
    );
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          story.displayTitle,
          style: theme.titleMedium?.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          story.cardDescription.isNotEmpty
              ? story.cardDescription
              : story.description,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: small,
        ),
        if (activity.matches(ReadingStatus.unread))
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Text(
              DiscoveryText.unread.label,
              style: small?.copyWith(
                color: AppColors.goldText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        for (final (mode, name) in [
          (activity.prose, DiscoveryText.prose),
          (activity.comic, DiscoveryText.comic),
        ])
          if (mode.unfinished || mode.finished) ...[
            const SizedBox(height: 8),
            Text(
              [
                name.label,
                if (mode.finished) DiscoveryText.completed.label,
                if (mode.unfinished)
                  '${mode.current}/${mode.length}  ${mode.percent}%',
              ].join(' · '),
              style: small?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (mode.unfinished)
              LinearProgressIndicator(
                value: mode.percent / 100,
                color: AppColors.goldText,
                backgroundColor: AppColors.ink.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(6),
              ),
          ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: SearchLens(
        key: ValueKey('discover_story_${story.id}'),
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: LayoutBuilder(
            builder: (context, box) {
              final arrow = Icon(
                Icons.chevron_right_rounded,
                color: AppColors.goldText,
              );
              if (box.maxWidth < MediaQuery.textScalerOf(context).scale(188)) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [photo, arrow],
                    ),
                    const SizedBox(height: 8),
                    info,
                  ],
                );
              }
              return Row(
                children: [
                  photo,
                  const SizedBox(width: 13),
                  Expanded(child: info),
                  arrow,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.message, this.action, this.run);
  final DiscoveryText message, action;
  final VoidCallback run;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28),
    child: Column(
      children: [
        Icon(Icons.search_off_rounded, size: 54, color: AppColors.goldText),
        const SizedBox(height: 14),
        _section(context, message.label),
        if (message == DiscoveryText.empty || message == DiscoveryText.noFilter)
          Text(DiscoveryText.hint.label, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        OutlinedButton(onPressed: run, child: Text(action.label)),
      ],
    ),
  );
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
  const _DiscoverHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: Align(
        alignment: Alignment.centerLeft,
        child: FittedBox(
          key: const ValueKey('discover_wordmark'),
          fit: BoxFit.scaleDown,
          child: const LiquidNavigationGlass(
            padding: EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            child: BalnaduWordmark(),
          ),
        ),
      ),
    );
  }
}
