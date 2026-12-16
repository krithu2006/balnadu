import 'package:get/get.dart';
import '../models/interactive_quiz.dart';
import 'bahubali_comic_text.dart';
import 'sample_quiz.dart';

/// Approved reader lettering only. Original option indexes remain the IDs.
const _sources = {
  'bahubali_final_q3': ['comic_p5_b_c1', 'comic_p6_t_c1'],
  'bahubali_final_q4': ['comic_p7_m_c1', 'comic_p8_t_c1', 'comic_p9_t_c1'],
  'bahubali_final_q5': ['comic_p8_t_c1', 'comic_p8_m_c1', 'comic_p8_b_c1'],
  'bahubali_final_q6': ['comic_p10_t_c1', 'comic_p10_m_c1'],
  'bahubali_final_q8': ['comic_p13_t_b1_line', 'comic_p13_m_c1'],
  'shravanabelagola_final_q3': ['comic_p17_m_c1', 'comic_p18_m_c1'],
  'shravanabelagola_final_q9': ['comic_p18_m_c1', 'comic_p18_b_c1'],
  'shravanabelagola_final_q5': ['comic_p20_m_c1', 'comic_p21_t_c1'],
  'shravanabelagola_final_q6': ['comic_p21_m_c1', 'comic_p22_t_c1'],
  'shravanabelagola_final_q4': ['comic_p22_m_c1', 'comic_p23_m_c1'],
  'parshvanath_final_q2': ['parsh_c2_t', 'parsh_c2_b'],
  'parshvanath_final_q3': ['parsh_c2_b', 'parsh_c3_t'],
  'parshvanath_final_q4': ['parsh_c3_b'],
  'parshvanath_final_q7': ['parsh_c7_b', 'parsh_c8_t'],
  'parshvanath_final_q8': ['parsh_c8_t', 'parsh_c8_b'],
};

List<InteractiveQuiz> classicQuestions(String storyId, QuizVariant variant) {
  final captions = bahubaliComicTextFor(Get.locale?.languageCode ?? 'en');
  return quizForStory(storyId, variant: variant).map((q) {
    final sources = _sources[q.id] ?? const <String>[];
    final lines = sources.map((key) {
      final text = key.startsWith('parsh_') ? key.tr : captions[key];
      return text == null || text == key ? '' : text.trim();
    }).toList();
    final explanation = lines.contains('') ? '' : lines.join(' ');
    return InteractiveQuiz(
      id: q.id,
      storyId: storyId,
      question: q.question,
      type: QuizQuestionType.singleChoice,
      items: {for (final (i, text) in q.options.indexed) '$i': text},
      correctIds: ['${q.correctOptionIndex}'],
      shuffleItems: true,
      hint: '',
      correctFeedback: explanation,
      incorrectFeedback: explanation,
    );
  }).toList();
}
