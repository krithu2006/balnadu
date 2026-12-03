import 'story_chapter.dart';
import 'story_page.dart';

class Story {
  final String id;
  final String title;

  /// Optional localized label for cards and navigation.
  final String? shortTitle;
  final String subtitle;
  final String description;
  final String coverImagePath;
  final String heroImagePath;

  /// Optional wide artwork behind compact story cards. Empty uses plain glass.
  final String cardBannerPath;

  /// Short card copy; falls back to [description] for future stories.
  final String cardDescription;
  final List<StoryPage> pages;
  final String language;

  /// Scenes grouped into natural stopping points, ordered by
  /// [StoryChapter.number]. Each page names its chapter via
  /// [StoryPage.chapter]. May be empty for a story short enough not to need
  /// chapters — the reader then just runs straight through.
  final List<StoryChapter> chapters;

  /// Roughly how long the story takes a child to read, for the Home card.
  final int readingTimeMinutes;
  final int comicPageCount;

  // Tagging metadata for the Search feature. Values are canonical (English,
  // locale-independent) identifiers — e.g. 'Ahimsa', 'Bahubali' — matched
  // against lib/data/search_taxonomy.dart, not display strings.
  final List<String> characters;
  final List<String> virtues;
  final List<String> festivals;
  final String location;

  const Story({
    required this.id,
    required this.title,
    this.shortTitle,
    this.subtitle = '',
    required this.description,
    required this.coverImagePath,
    this.heroImagePath = '',
    this.cardBannerPath = '',
    this.cardDescription = '',
    required this.pages,
    this.language = 'en',
    this.chapters = const [],
    this.readingTimeMinutes = 0,
    this.comicPageCount = 0,
    this.characters = const [],
    this.virtues = const [],
    this.festivals = const [],
    this.location = '',
  });

  /// The chapter [pageIndex] belongs to, or null if this story has none.
  StoryChapter? chapterAt(int pageIndex) {
    if (pageIndex < 0 || pageIndex >= pages.length) return null;
    final number = pages[pageIndex].chapter;
    for (final c in chapters) {
      if (c.number == number) return c;
    }
    return null;
  }

  /// True when [pageIndex] is the final scene of its chapter — the point the
  /// reader offers a break at. Also true for the very last page of the story.
  bool isChapterEnd(int pageIndex) {
    if (pageIndex < 0 || pageIndex >= pages.length) return false;
    if (chapters.isEmpty) return false;
    if (pageIndex == pages.length - 1) return true;
    return pages[pageIndex].chapter != pages[pageIndex + 1].chapter;
  }

  factory Story.fromJson(Map<String, dynamic> json) {
    return Story(
      id: json['id'] as String,
      title: json['title'] as String,
      shortTitle: json['shortTitle'] as String?,
      subtitle: json['subtitle'] as String? ?? '',
      description: json['description'] as String,
      coverImagePath: json['coverImagePath'] as String,
      heroImagePath: json['heroImagePath'] as String? ?? '',
      cardBannerPath: json['cardBannerPath'] as String? ?? '',
      cardDescription: json['cardDescription'] as String? ?? '',
      pages: (json['pages'] as List)
          .map((p) => StoryPage.fromJson(p as Map<String, dynamic>))
          .toList(),
      language: json['language'] as String? ?? 'en',
      chapters: (json['chapters'] as List? ?? [])
          .map((c) => StoryChapter.fromJson(c as Map<String, dynamic>))
          .toList(),
      readingTimeMinutes: json['readingTimeMinutes'] as int? ?? 0,
      comicPageCount: json['comicPageCount'] as int? ?? 0,
      characters: List<String>.from(json['characters'] as List? ?? []),
      virtues: List<String>.from(json['virtues'] as List? ?? []),
      festivals: List<String>.from(json['festivals'] as List? ?? []),
      location: json['location'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      if (shortTitle != null) 'shortTitle': shortTitle,
      'subtitle': subtitle,
      'description': description,
      'coverImagePath': coverImagePath,
      'heroImagePath': heroImagePath,
      'cardBannerPath': cardBannerPath,
      'cardDescription': cardDescription,
      'pages': pages.map((p) => p.toJson()).toList(),
      'language': language,
      'chapters': chapters.map((c) => c.toJson()).toList(),
      'readingTimeMinutes': readingTimeMinutes,
      'comicPageCount': comicPageCount,
      'characters': characters,
      'virtues': virtues,
      'festivals': festivals,
      'location': location,
    };
  }

  String get displayTitle => shortTitle ?? title;

  String get storyCardDescription =>
      cardDescription.isEmpty ? description : cardDescription;
}
