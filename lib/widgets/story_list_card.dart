import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/story.dart';
import '../theme/app_theme.dart';
import 'adaptive_title.dart';
import 'glass.dart';
import 'responsive_layout.dart';
import 'story_image.dart';

/// Compact card shared by Home, All Stories, and future story lists.
class StoryListCard extends StatelessWidget {
  final Story story;
  final VoidCallback onTap;

  /// Optional native state observation; the owning screen chooses its feedback.
  final WidgetStatesController? statesController;

  const StoryListCard({
    super.key,
    required this.story,
    required this.onTap,
    this.statesController,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Three-column tablet cards are roughly 210–296px wide. Stack their
        // content so localized titles/captions get the full card width;
        // phone cards remain in the original horizontal arrangement.
        final narrowCard =
            MediaQuery.sizeOf(context).width >= ResponsiveLayout.tablet &&
            constraints.maxWidth < 320;
        // The row layout left the title barely 107-147pt beside a 92pt
        // cover, which squeezed "Shravanabelagola" down to an 8-12pt font —
        // technically one line, but not something a six-year-old can read.
        // Trimming the cover on phone-width cards (which is every common
        // phone: a 360pt screen yields a 320pt card) buys the title back
        // ~25pt and keeps it legible. Tablet grid cards are wider than this
        // and keep the full-size cover.
        final tightRow = constraints.maxWidth < 340;
        final coverSize = tightRow ? 68.0 : 76.0;
        final titleText = story.displayTitle;
        // "Shravanabelagola" has nowhere to break, so a wrapping Text split
        // it mid-word ("Shravanabel / agola") in the narrow column left
        // beside the cover. Step the size down by length first, then let
        // OneLineTitle measure what actually renders and shrink any
        // remaining overflow — which is what keeps the wide Kannada and
        // Hindi titles honest, since their grapheme counts are low.
        final title = OneLineTitle(
          text: titleText,
          style: AppFonts.display(
            Get.locale,
            base: TextStyle(
              color: AppColors.ink,
              fontSize: adaptiveTitleFontSize(
                titleText,
                base: narrowCard ? 18 : 21,
                medium: narrowCard ? 16 : 19,
                small: narrowCard ? 15 : 17,
              ),
              fontWeight: FontWeight.w800,
            ),
          ),
        );
        final caption = Text(
          story.storyCardDescription,
          softWrap: true,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.inkSoft,
            fontSize: narrowCard ? 12.5 : null,
            height: 1.4,
          ),
        );
        // A filled, bordered 48px disc on a card that is already entirely
        // tappable was redundant affordance competing with the cover art.
        // A plain chevron still says "there is more inside" and hands ~20px
        // of width back to the title column, which is most of what made the
        // long titles break in the first place.
        final action = Icon(
          Icons.chevron_right_rounded,
          size: narrowCard ? 26 : 30,
          color: AppColors.inkFaint,
        );

        final content = narrowCard
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: AspectRatio(
                      aspectRatio: 1.7,
                      child: StoryImage(
                        imagePath: story.cardBannerPath.isEmpty
                            ? story.coverImagePath
                            : story.cardBannerPath,
                        imageKey: ValueKey('story_thumbnail_${story.id}'),
                        fit: story.cardBannerPath.isEmpty
                            ? BoxFit.contain
                            : BoxFit.cover,
                        cardArtwork: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  title,
                  const SizedBox(height: 4),
                  caption,
                  const SizedBox(height: 9),
                  Align(alignment: Alignment.centerRight, child: action),
                ],
              )
            // The title gets its own full-width line above the cover row.
            //
            // This is not cosmetic. Once a title has to be scaled to fit, its
            // rendered size is decided entirely by the width available to it
            // — the font size picked beforehand cancels out. Beside a 92pt
            // cover and a chevron the title had ~173pt on a 360pt phone,
            // which rendered "Shravanabelagola" at 10.7pt however the base
            // size was chosen (8.2pt on a 320pt phone). It needs ~259pt to
            // hold 16pt, and only the full card width supplies that. On its
            // own line it lands at 18pt, with every shorter title untouched
            // at its full size.
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title,
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox.square(
                          dimension: coverSize,
                          child: StoryImage(
                            imagePath: story.coverImagePath,
                            imageKey: ValueKey('story_thumbnail_${story.id}'),
                            fit: BoxFit.contain,
                            cardArtwork: true,
                          ),
                        ),
                      ),
                      SizedBox(width: tightRow ? 11 : 14),
                      Expanded(child: caption),
                      SizedBox(width: tightRow ? 4 : 9),
                      action,
                    ],
                  ),
                ],
              );

        return GlassSurface(
          lens: Lens.artwork,
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              if (story.cardBannerPath.isNotEmpty)
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: Image.asset(
                      story.cardBannerPath,
                      key: ValueKey('story_banner_${story.id}'),
                      fit: BoxFit.cover,
                      cacheWidth: 900,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              if (story.cardBannerPath.isNotEmpty)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: AppColors.isDark
                              ? [
                                  AppColors.creamCard.withValues(alpha: .83),
                                  AppColors.creamCard.withValues(alpha: .83),
                                ]
                              : [
                                  AppColors.creamCard.withValues(alpha: .83),
                                  AppColors.creamCard.withValues(alpha: .83),
                                ],
                        ),
                      ),
                    ),
                  ),
                ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  statesController: statesController,
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 122),
                    padding: EdgeInsets.all(narrowCard ? 13 : 14),
                    child: content,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
