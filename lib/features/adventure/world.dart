import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/learning_games.dart';
import '../../data/review_quiz_question.dart';
import '../../services/progress_service.dart';
import '../../services/parent_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/reading_access_gate.dart';
import '../../widgets/spring_press_feedback.dart';
import 'games.dart';

enum Place {
  heritage(
    .188,
    Icons.account_balance_outlined,
    ('Heritage Hills', 'ಪರಂಪರೆಯ ಬೆಟ್ಟ', 'धरोहर पहाड़ी'),
    (
      'Discover Jain temples and the places around them.',
      'ಜೈನ ದೇವಾಲಯಗಳು ಮತ್ತು ಅವುಗಳ ಸುತ್ತಲಿನ ಸ್ಥಳಗಳನ್ನು ಅನ್ವೇಷಿಸಿ.',
      'जैन मंदिरों और उनके आसपास की जगहों को जानें।',
    ),
  ),
  library(
    .315,
    Icons.menu_book_rounded,
    ('Wisdom Library', 'ಜ್ಞಾನ ಗ್ರಂಥಾಲಯ', 'ज्ञान पुस्तकालय'),
    (
      'Explore words and objects from the stories.',
      'ಕಥೆಗಳಲ್ಲಿನ ಪದಗಳು ಮತ್ತು ವಸ್ತುಗಳನ್ನು ಅನ್ವೇಷಿಸಿ.',
      'कहानियों के शब्दों और वस्तुओं को जानें।',
    ),
  ),
  symbols(
    .417,
    Icons.spa_outlined,
    ('Symbol Forest', 'ಚಿಹ್ನೆಗಳ ವನ', 'चिह्न वन'),
    (
      'Learn about Tirthankaras and their symbols.',
      'ತೀರ್ಥಂಕರರು ಮತ್ತು ಅವರ ಚಿಹ್ನೆಗಳ ಬಗ್ಗೆ ತಿಳಿಯಿರಿ.',
      'तीर्थंकरों और उनके चिह्नों के बारे में जानें।',
    ),
  ),
  puzzle(
    .52,
    Icons.extension_outlined,
    ('Puzzle Valley', 'ಒಗಟಿನ ಕಣಿವೆ', 'पहेली घाटी'),
    (
      'Fit pieces together to reveal a picture.',
      'ಚಿತ್ರವನ್ನು ನೋಡಲು ತುಣುಕುಗಳನ್ನು ಜೋಡಿಸಿ.',
      'टुकड़े जोड़कर चित्र बनाएँ।',
    ),
  ),
  memory(
    .61,
    Icons.filter_none_rounded,
    ('Memory Garden', 'ನೆನಪಿನ ತೋಟ', 'यादों का बाग़'),
    (
      'Find matching pictures from Bahubali’s story.',
      'ಬಾಹುಬಲಿಯ ಕಥೆಯ ಒಂದೇ ರೀತಿಯ ಚಿತ್ರಗಳನ್ನು ಹುಡುಕಿ.',
      'बाहुबली की कहानी के एक जैसे चित्र खोजें।',
    ),
  ),
  stories(
    .75,
    Icons.auto_stories_outlined,
    ('Story Kingdom', 'ಕಥಾ ರಾಜ್ಯ', 'कहानी राज्य'),
    (
      'Put scenes in story order.',
      'ದೃಶ್ಯಗಳನ್ನು ಕಥೆಯ ಕ್ರಮದಲ್ಲಿ ಜೋಡಿಸಿ.',
      'दृश्यों को कहानी के क्रम में लगाएँ।',
    ),
  ),
  compassion(
    .835,
    Icons.eco_outlined,
    ('Compassion Garden', 'ಕರುಣೆಯ ತೋಟ', 'करुणा उद्यान'),
    (
      'Explore kindness and forgiveness through choices.',
      'ಆಯ್ಕೆಗಳ ಮೂಲಕ ದಯೆ ಮತ್ತು ಕ್ಷಮೆಯನ್ನು ತಿಳಿಯಿರಿ.',
      'अपने चुनावों से दया और क्षमा को समझें।',
    ),
  );

  const Place(this.y, this.icon, this.title, this.description);
  final double y;
  final IconData icon;
  final QuizCopy title, description;
}

class AdventureWorld extends StatefulWidget {
  const AdventureWorld({super.key});
  @override
  State<AdventureWorld> createState() => _AdventureWorldState();
}

class _AdventureWorldState extends State<AdventureWorld> {
  bool list = false;
  String get preview =>
      gameCopy(('Design preview', 'ವಿನ್ಯಾಸದ ಮುನ್ನೋಟ', 'डिज़ाइन पूर्वावलोकन'));
  void explore(Place place) async {
    final owner = Get.find<ParentService>().captureTarget(
      includeSession: false,
    );
    final start = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(place.icon, size: 38, color: AppColors.saffronText),
              Text(
                gameCopy(place.title),
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              Text(preview, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 12),
              Text(gameCopy(place.description), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              if (place == Place.memory)
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(gameTitle(LearningActivity.memory)),
                ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('close'.tr),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || !owner() || start != true) return;
    final page = const BoardEntry(LearningActivity.memory).buildFor('bahubali');
    if (page != null) Get.to(() => page);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final large = MediaQuery.textScalerOf(context).scale(16) > 19;
    final rows = large || list || MediaQuery.accessibleNavigationOf(context);
    return Obx(() {
      final progress = Get.find<ProgressService>();
      if (quietHoursBlockReading || reachedDailyReadingLimit) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            (quietHoursBlockReading
                    ? 'quiet_hours_paused_title'
                    : 'reading_limit_reached_message')
                .tr,
          ),
        );
      }
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(preview, style: theme.textTheme.labelLarge),
                    ),
                    Icon(
                      Icons.spa_rounded,
                      color: AppColors.saffronText,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${progress.totalPoints}',
                      semanticsLabel:
                          "${'stat_total_points'.tr} ${progress.totalPoints}",
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        gameCopy((
                          'Adventure World',
                          'ಸಾಹಸ ಲೋಕ',
                          'रोमांच की दुनिया',
                        )),
                        style: AppFonts.display(
                          Get.locale,
                          base: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            height: 1.14,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                    if (!large && !MediaQuery.accessibleNavigationOf(context))
                      IconButton(
                        tooltip: list
                            ? gameCopy(('Show map', 'ನಕ್ಷೆ', 'नक्शा'))
                            : gameCopy(('Show list', 'ಪಟ್ಟಿ', 'सूची')),
                        onPressed: () => setState(() => list = !list),
                        icon: Icon(
                          list
                              ? Icons.map_outlined
                              : Icons.format_list_bulleted_rounded,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (rows)
            for (final p in Place.values)
              ListTile(
                key: ValueKey(p.name),
                leading: Icon(p.icon),
                title: Text(gameCopy(p.title)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => explore(p),
              )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: AspectRatio(
                aspectRatio: 2 / 3,
                child: LayoutBuilder(
                  builder: (context, box) => Stack(
                    children: [
                      Positioned.fill(
                        child: Image.asset(
                          'assets/adventure/world/valley.png',
                          key: const ValueKey('landscape'),
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          color: AppColors.isDark ? Colors.black26 : null,
                          colorBlendMode: BlendMode.darken,
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  AppColors.cream,
                                  AppColors.cream.withValues(alpha: 0),
                                  AppColors.cream.withValues(alpha: 0),
                                  AppColors.cream.withValues(alpha: .85),
                                ],
                                stops: const [0, .055, .87, 1],
                              ),
                            ),
                          ),
                        ),
                      ),
                      for (final p in Place.values)
                        Positioned(
                          // A half-width tap area covers both the painted landmark and its label.
                          top: box.maxHeight * (p.y - .17) + 29,
                          height: box.maxHeight * .17,
                          width: box.maxWidth * .5 - 10,
                          left: p.index.isOdd ? 10 : null,
                          right: p.index.isEven ? 10 : null,
                          child: SpringPressFeedback(
                            child: TextButton(
                              key: ValueKey(p.name),
                              onPressed: () => explore(p),
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(48, 48),
                                alignment: Alignment.bottomCenter,
                                foregroundColor: AppColors.ink,
                              ),
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
                                decoration: BoxDecoration(
                                  color: AppColors.creamCard.withValues(
                                    alpha: .96,
                                  ),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: AppColors.gold,
                                    width: 1.4,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black38,
                                      blurRadius: 7,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      p.icon,
                                      size: 17,
                                      color: AppColors.saffronText,
                                    ),
                                    const SizedBox(width: 5),
                                    ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxWidth: box.maxWidth * .5 - 56,
                                      ),
                                      child: Text(
                                        gameCopy(p.title),
                                        textAlign: TextAlign.center,
                                        style: AppFonts.display(
                                          Get.locale,
                                          base: TextStyle(
                                            color: AppColors.ink,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                            height: 1.22,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}
