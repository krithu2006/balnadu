import 'story_page.dart';

class Story {
  final String id;
  final String title;
  final String description;
  final String coverImagePath;
  final List<StoryPage> pages;
  final String language;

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
    required this.description,
    required this.coverImagePath,
    required this.pages,
    this.language = 'en',
    this.characters = const [],
    this.virtues = const [],
    this.festivals = const [],
    this.location = '',
  });

  factory Story.fromJson(Map<String, dynamic> json) {
    return Story(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      coverImagePath: json['coverImagePath'] as String,
      pages: (json['pages'] as List)
          .map((p) => StoryPage.fromJson(p as Map<String, dynamic>))
          .toList(),
      language: json['language'] as String? ?? 'en',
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
      'description': description,
      'coverImagePath': coverImagePath,
      'pages': pages.map((p) => p.toJson()).toList(),
      'language': language,
      'characters': characters,
      'virtues': virtues,
      'festivals': festivals,
      'location': location,
    };
  }
}
