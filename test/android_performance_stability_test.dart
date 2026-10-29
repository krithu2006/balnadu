import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/data/badges.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/story_image.dart';

class _RecordingBundle extends CachingAssetBundle {
  final loads = <String, int>{};
  @override
  Future<ByteData> load(String key) {
    loads.update(key, (count) => count + 1, ifAbsent: () => 1);
    // Hold illustrations pending to observe cache request ownership without
    // relying on host decoder timing. Real asset decoding is a separate review.
    if (key.endsWith('.jpg') || key.endsWith('.png')) {
      return Completer<ByteData>().future;
    }
    return rootBundle.load(key);
  }
}

void main() {
  tearDown(Get.reset);

  testWidgets('queued Search focus is harmless after controller disposal', (
    tester,
  ) async {
    final controller = Get.put(SearchTabController());
    controller.focusSearchField();
    await Get.delete<SearchTabController>();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('prose rewarms evicted neighbours without reloading cache hits', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    await Get.putAsync(() => ProfileService().init());
    Get.put(LanguageService());
    await Get.putAsync(() => SettingsService().init());
    final progress = await Get.putAsync(() => ProgressService().init());
    progress.earnedBadgeIds.addAll(allBadges.map((b) => b.id));
    Get.put(GlossaryService());
    final theme = await Get.putAsync(() => AppThemeService().init());
    final bundle = _RecordingBundle();
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: LanguageService.english,
        theme: theme.themeData,
        home: DefaultAssetBundle(
          bundle: bundle,
          child: StoryReaderScreen(storyId: 'bahubali'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Get.find<ReaderController>().currentPage.value = 1;
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(StoryReaderScreen));
    final path = bahubaliStory().pages[3].imagePath;
    final provider = StoryImage.providerFor(path);
    final config = createLocalImageConfiguration(context);
    final key = await provider.obtainKey(config);
    final cache = PaintingBinding.instance.imageCache;
    expect(cache.containsKey(key), isTrue);
    final initial = bundle.loads[path]!;
    Get.find<ReaderController>().currentPage.value = 2;
    await tester.pumpAndSettle();
    expect(
      bundle.loads[path],
      initial,
      reason: 'pending cache hits must not load again',
    );
    expect(cache.evict(key), isTrue);
    bundle.evict(path);
    Get.find<ReaderController>().currentPage.value = 1;
    await tester.pump();
    final rewarmed = cache.containsKey(key);
    // Host cache evidence, not Android frame-time or RSS measurements.
    debugPrint(
      'PREWARM_EVIDENCE initial_loads=$initial cached_request_delta=0 evicted_neighbour_requested=$rewarmed',
    );
    expect(
      rewarmed,
      isTrue,
      reason: 'evicted adjacent illustration must be warmed again',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await Get.delete<ReaderController>();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
