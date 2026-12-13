import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/data/chanakya_comic.dart';
import 'package:jain_stories_app/data/chilataputra_comic.dart';
import 'package:jain_stories_app/data/gajakumara_comic.dart';
import 'package:jain_stories_app/data/parshvanath_comic.dart';
import 'package:jain_stories_app/data/sample_comic.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/sukumaraswami_comic.dart';
import 'package:jain_stories_app/data/vidyucchora_comic.dart';
import 'package:jain_stories_app/models/comic_page.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const ids = [
    'bahubali',
    'shravanabelagola',
    'parshvanath',
    'sukumaraswami',
    'chanakya_muni',
    'gajakumara_muni',
    'chilataputra',
    'vidyucchora',
    'padmavathi_hombucha',
    'namokara_mantra_mahime',
    'bhaktamara_stotra',
    'danthikumara',
    'maharakshasa_vidyadhara',
  ];
  final comicPages = <String, List<ComicPage> Function()>{
    'bahubali': bahubaliComicPages,
    'shravanabelagola': shravanabelagolaComicPages,
    'parshvanath': parshvanathComicPages,
    'sukumaraswami': sukumaraswamiComicPages,
    'chanakya_muni': chanakyaComicPages,
    'gajakumara_muni': gajakumaraComicPages,
    'chilataputra': chilataputraComicPages,
    'vidyucchora': vidyucchoraComicPages,
    'padmavathi_hombucha': () => comicPagesForStory('padmavathi_hombucha'),
    'namokara_mantra_mahime': () =>
        comicPagesForStory('namokara_mantra_mahime'),
    'bhaktamara_stotra': () => comicPagesForStory('bhaktamara_stotra'),
    'danthikumara': () => comicPagesForStory('danthikumara'),
    'maharakshasa_vidyadhara': () =>
        comicPagesForStory('maharakshasa_vidyadhara'),
  };

  bool exactFileExists(String asset) {
    if (!asset.startsWith('assets/')) return false;
    var directory = Directory.current;
    final parts = asset.split('/');
    for (final part in parts.take(parts.length - 1)) {
      final matches = directory.listSync().whereType<Directory>().where(
        (child) =>
            child.uri.pathSegments.where((s) => s.isNotEmpty).last == part,
      );
      if (matches.length != 1) return false;
      directory = matches.single;
    }
    return directory.listSync().whereType<File>().any(
      (file) => file.uri.pathSegments.last == parts.last,
    );
  }

  test('stable story IDs and exact case for available art', () {
    final stories = allStories();
    expect(stories.map((story) => story.id).toList(), ids);
    final missing = <String>[];
    for (final story in stories) {
      expect(story.coverImagePath, startsWith('assets/stories/${story.id}/'));
      expect(story.cardBannerPath, startsWith('assets/stories/${story.id}/'));
      final paths = [
        story.coverImagePath,
        story.cardBannerPath,
        if (story.heroImagePath.isNotEmpty) story.heroImagePath,
        ...story.pages
            .map((page) => page.imagePath)
            .where((path) => path.isNotEmpty),
        ...comicPages[story.id]!().map((page) => page.imagePath),
      ];
      for (final path in paths) {
        if (!exactFileExists(path)) missing.add(path);
      }
    }
    // Chilataputra art is explicitly pending in its story/comic README files.
    expect(missing.toSet(), {
      'assets/stories/chilataputra/story/page_02.jpg',
      'assets/stories/chilataputra/story/page_03.jpg',
      'assets/stories/chilataputra/story/page_05.jpg',
      'assets/stories/chilataputra/story/page_07.jpg',
      'assets/stories/chilataputra/story/page_08.jpg',
      for (var n = 1; n <= 9; n++)
        'assets/stories/chilataputra/comic/page_${n.toString().padLeft(2, '0')}.jpg',
    });
  });

  test('production Dart has no deprecated story roots', () {
    final dartFiles = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    for (final file in dartFiles) {
      final contents = file.readAsStringSync();
      for (final root in [
        'assets/images/stories/',
        'assets/images/comics/',
        'assets/images/story_banners/',
        'assets/images/story_thumbnails/',
        'assets/images/template/',
      ]) {
        expect(contents, isNot(contains(root)), reason: file.path);
      }
    }
  });
}
