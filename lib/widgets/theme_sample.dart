import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../data/sample_stories.dart';
import '../models/avatar_family.dart';
import '../models/story.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'jain_heritage.dart';

enum ThemeSamplePage {
  library(
    'all_stories_title',
    Icons.auto_stories_rounded,
    HeritageFamily.grantha,
  ),
  book('theme_book_label', Icons.menu_book_rounded, HeritageFamily.grantha),
  profile('profile_title', Icons.person_rounded, HeritageFamily.shilpakala);

  const ThemeSamplePage(this.label, this.icon, this.family);
  final String label;
  final IconData icon;
  final HeritageFamily family;
}

/// Content-sized excerpts. No route, profile reads, global theme writes or
/// nested scrolling. Only the glass screen selector is interactive.
class ThemeSample extends StatelessWidget {
  const ThemeSample({
    super.key,
    required this.palette,
    required this.page,
    required this.onPage,
  });
  final AppPalette palette;
  final ThemeSamplePage page;
  final ValueChanged<ThemeSamplePage> onPage;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final story = bahubaliStory();
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: p.primaryAccent.withValues(alpha: .34)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.background, p.surfaceVariant, p.creamTint],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned.fill(child: JainHeritage(page.family, palette: p)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: LiquidNavigationGlass(
                      foregroundProtection: .35,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final item in ThemeSamplePage.values)
                            IconButton(
                              key: ValueKey('sample_${item.name}'),
                              tooltip: item.label.tr,
                              isSelected: item == page,
                              style: IconButton.styleFrom(
                                minimumSize: const Size(52, 48),
                                backgroundColor: item == page
                                    ? p.buttonFill
                                    : Colors.transparent,
                                foregroundColor: item == page
                                    ? p.onButton
                                    : p.primaryText,
                              ),
                              onPressed: () => onPage(item),
                              icon: Icon(item.icon),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    page.label.tr,
                    textAlign: TextAlign.center,
                    style: AppFonts.display(
                      Get.locale,
                      base: text.titleLarge!.copyWith(
                        color: p.primaryText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (page == ThemeSamplePage.library)
                    GranthaDivider(palette: p),
                  const SizedBox(height: 8),
                  if (page == ThemeSamplePage.library) ...[
                    _story(context, story),
                    const SizedBox(height: 10),
                    _story(context, shravanabelagolaStory()),
                  ] else if (page == ThemeSamplePage.book) ...[
                    _panel(
                      Stack(
                        children: [
                          Positioned.fill(
                            child: JainHeritage(
                              HeritageFamily.padma,
                              palette: p,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 30,
                            ),
                            child: Text(
                              story.pages.first.text,
                              style: text.bodyLarge?.copyWith(
                                height: 1.7,
                                color: p.primaryText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Icon(Icons.chevron_left, color: p.secondaryText),
                        Text(
                          '1',
                          style: text.titleMedium?.copyWith(
                            color: p.primaryAccent,
                          ),
                        ),
                        Icon(Icons.chevron_right, color: p.secondaryAccent),
                      ],
                    ),
                  ] else ...[
                    _panel(
                      ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              left: 75,
                              child: Image.asset(
                                AvatarResolver.bannerAsset(
                                  AvatarFamily.cat,
                                  AvatarMode.family,
                                ),
                                fit: BoxFit.cover,
                                alignment: Alignment.centerRight,
                                opacity: const AlwaysStoppedAnimation(.16),
                                cacheWidth: 480,
                                excludeFromSemantics: true,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Image.asset(
                                    AvatarResolver.asset(
                                      AvatarFamily.cat,
                                      AvatarStage.curious,
                                    ),
                                    width: 64,
                                    height: 72,
                                    fit: BoxFit.contain,
                                    cacheWidth: 180,
                                    excludeFromSemantics: true,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      children: [
                                        Text(
                                          'default_child_name'.tr,
                                          style: text.titleMedium?.copyWith(
                                            color: p.primaryAccent,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        Text(
                                          'level_beginner_seeker'.tr,
                                          style: text.bodySmall?.copyWith(
                                            color: p.secondaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final item in [
                          (
                            Icons.local_fire_department_rounded,
                            p.brightOrange,
                            'stat_current_streak',
                          ),
                          (Icons.star_rounded, p.violet, 'stat_total_points'),
                        ])
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                              ),
                              child: _panel(
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    children: [
                                      Icon(item.$1, color: item.$2),
                                      Text('0', style: text.titleMedium),
                                      Text(
                                        item.$3.tr,
                                        textAlign: TextAlign.center,
                                        style: text.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _panel(Widget child) => Container(
    decoration: BoxDecoration(
      color: palette.surface.withValues(alpha: .92),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Colors.white.withValues(alpha: .86)),
      boxShadow: [
        BoxShadow(
          offset: const Offset(0, 3),
          color: palette.primaryAccent.withValues(alpha: .10),
        ),
      ],
    ),
    child: child,
  );

  Widget _story(BuildContext context, Story story) => _panel(
    Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            story.displayTitle,
            style: AppFonts.display(
              Get.locale,
              base: TextStyle(
                color: palette.primaryText,
                fontWeight: FontWeight.w800,
                fontSize: 19,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  story.coverImagePath,
                  width: 68,
                  height: 68,
                  cacheWidth: 192,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  story.storyCardDescription,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.4,
                    color: palette.secondaryText,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: palette.inkFaint),
            ],
          ),
        ],
      ),
    ),
  );
}
