class Quiz {
  final String id;
  final String storyId;
  final String question;
  final List<String> options;
  final int correctOptionIndex;

  const Quiz({
    required this.id,
    required this.storyId,
    required this.question,
    required this.options,
    required this.correctOptionIndex,
  });

  bool isCorrect(int selectedIndex) => selectedIndex == correctOptionIndex;

  factory Quiz.fromJson(Map<String, dynamic> json) {
    return Quiz(
      id: json['id'] as String,
      storyId: json['storyId'] as String,
      question: json['question'] as String,
      options: List<String>.from(json['options'] as List),
      correctOptionIndex: json['correctOptionIndex'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'storyId': storyId,
      'question': question,
      'options': options,
      'correctOptionIndex': correctOptionIndex,
    };
  }
}
