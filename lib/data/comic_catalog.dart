import '../models/comic_page.dart';
import '../models/story.dart';

import 'sample_comic.dart';
import 'parshvanath_comic.dart';
import 'sukumaraswami_comic.dart';
import 'chanakya_comic.dart';
import 'vidyucchora_comic.dart';
import 'padmavathi_hombucha_story.dart';
import 'namokara_mantra_mahime_story.dart';
import 'bhaktamara_story.dart';
import 'danthikumara_story.dart';
import 'maharakshasa_story.dart';
import 'gajakumara_comic.dart';
import 'chilataputra_comic.dart';

List<ComicPage> comicPagesForStory(String storyId) => switch (storyId) {
  'shravanabelagola' => shravanabelagolaComicPages(),
  'parshvanath' => parshvanathComicPages(),
  'sukumaraswami' => sukumaraswamiComicPages(),
  'chanakya_muni' => chanakyaComicPages(),
  'vidyucchora' => vidyucchoraComicPages(),
  padmavathiHombuchaId => padmavathiHombuchaComicPages(),
  namokaraMantraMahimeId => namokaraMantraMahimeComicPages(),
  bhaktamaraId => bhaktamaraComicPages(),
  danthikumaraId => danthikumaraComicPages(),
  maharakshasaId => maharakshasaComicPages(),
  'gajakumara_muni' => gajakumaraComicPages(),
  'chilataputra' => chilataputraComicPages(),
  _ => bahubaliStoryComicPages(),
};

/// Counts the active locale's reader pages for catalogue entries with a comic.
int actualComicPageCount(Story story) =>
    story.comicPageCount > 0 ? comicPagesForStory(story.id).length : 0;
