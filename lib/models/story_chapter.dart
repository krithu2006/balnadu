/// One chapter of a story — a natural stopping point.
///
/// 17 scenes in one continuous scroll is a lot for a six-year-old, so scenes
/// are grouped into chapters and the reader offers a break at each boundary.
/// [title] is already resolved for the current locale, same as [Story.title].
class StoryChapter {
  /// 1-based, and matches [StoryPage.chapter].
  final int number;
  final String title;

  const StoryChapter({required this.number, required this.title});

  factory StoryChapter.fromJson(Map<String, dynamic> json) => StoryChapter(
        number: json['number'] as int,
        title: json['title'] as String,
      );

  Map<String, dynamic> toJson() => {'number': number, 'title': title};
}
