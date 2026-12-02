/// Emotional mood of a scene, used to drive the Story Reader's per-page
/// background treatment and entry animation.
enum SceneMood { majestic, tense, playful, epiphany, stillness, joyful }

/// Controls how a prose page is composed in the Story Reader.
///
/// [legacy] preserves the established full-width illustration layout for
/// stories that predate per-page art direction. Newer stories can opt into a
/// smaller, text-forward illustration or a completely image-free page.
enum StoryPageLayout { legacy, illustrated, textOnly, cover }

class StoryPage {
  final String imagePath;

  /// Scene heading shown above the body text in the reader.
  final String title;
  final String text;

  /// Art-direction brief for the illustrator (from the content research doc).
  /// Also doubles as alt-text until real illustrations are added.
  final String sceneDescription;
  final SceneMood mood;
  final StoryPageLayout layoutType;
  final double? imageAspectRatio;

  /// 1-based chapter this scene belongs to, matching [StoryChapter.number].
  /// Defaults to 1 so a story that doesn't use chapters still reads as one.
  final int chapter;

  const StoryPage({
    required this.imagePath,
    required this.title,
    required this.text,
    required this.sceneDescription,
    this.mood = SceneMood.majestic,
    this.chapter = 1,
    this.layoutType = StoryPageLayout.legacy,
    this.imageAspectRatio,
  });

  factory StoryPage.fromJson(Map<String, dynamic> json) {
    return StoryPage(
      imagePath: json['imagePath'] as String,
      title: json['title'] as String? ?? '',
      text: json['text'] as String,
      sceneDescription: json['sceneDescription'] as String? ?? '',
      mood: SceneMood.values.firstWhere(
        (m) => m.name == json['mood'],
        orElse: () => SceneMood.majestic,
      ),
      chapter: json['chapter'] as int? ?? 1,
      layoutType: StoryPageLayout.values.firstWhere(
        (layout) => layout.name == json['layoutType'],
        orElse: () => StoryPageLayout.legacy,
      ),
      imageAspectRatio: (json['imageAspectRatio'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'imagePath': imagePath,
      'title': title,
      'text': text,
      'sceneDescription': sceneDescription,
      'mood': mood.name,
      'chapter': chapter,
      'layoutType': layoutType.name,
      if (imageAspectRatio != null) 'imageAspectRatio': imageAspectRatio,
    };
  }
}
