import 'phase_09c_quiz_chanakya_vidyucchora.dart';
import 'phase_09c_quiz_classics.dart';
import 'phase_09c_quiz_padmavathi_namokara.dart';
import 'phase_09c_quiz_pilots.dart';
import 'review_quiz_question.dart';

/// Bundled review fixtures for completed stories. Sukumaraswami continues
/// to use its approved separately authored Storybook and Comic sets.
final phase09cQuizContent = <String, List<ReviewQuizQuestion>>{
  'bahubali': bahubaliReview,
  'shravanabelagola': shravanabelagolaReview,
  'parshvanath': parshvanathReview,
  'chanakya_muni': chanakyaReview,
  'vidyucchora': vidyucchoraReview,
  'padmavathi_hombucha': padmavathiReview,
  'namokara_mantra_mahime': namokaraReview,
  'bhaktamara_stotra': bhaktamaraQuestions,
  'danthikumara': danthikumaraQuestions,
  'maharakshasa_vidyadhara': maharakshasaQuestions,
};
