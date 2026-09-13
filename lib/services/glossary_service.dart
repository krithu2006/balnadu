import 'package:get/get.dart';

import '../models/glossary_term.dart';

/// A term's spellings and child-friendly definitions across all locales.
class _GlossaryEntry {
  final String id;

  /// Extra spellings to match in story text beyond [id] — transliteration
  /// varies a lot (Bahubali texts use "Kayotsarg" and "Kayotsarga"), and the
  /// translated text spells terms in its own script.
  final List<String> aliases;
  final Map<String, String> term; // locale code -> display spelling
  final Map<String, String> pronunciation;
  final Map<String, String> definition;

  const _GlossaryEntry({
    required this.id,
    this.aliases = const [],
    required this.term,
    required this.pronunciation,
    required this.definition,
  });
}

/// Looks up Jain terms and finds them inside story text.
///
/// Deliberately independent of the story content: it matches whatever terms
/// it knows against whatever text it's given, so rewriting the stories needs
/// no changes here.
class GlossaryService extends GetxService {
  static const List<_GlossaryEntry> _entries = [
    _GlossaryEntry(
      id: 'Ahimsa',
      aliases: ['अहिंसा', 'ಅಹಿಂಸೆ'],
      term: {'en': 'Ahimsa', 'hi': 'अहिंसा', 'kn': 'ಅಹಿಂಸೆ'},
      pronunciation: {
        'en': 'uh-HIM-sa',
        'hi': 'अ-हिं-सा',
        'kn': 'ಅ-ಹಿಂ-ಸೆ',
      },
      definition: {
        'en':
            'Ahimsa means never hurting any living thing, not even a tiny insect. '
                'It means being kind with your words and thoughts too.',
        'hi':
            'अहिंसा का मतलब है किसी भी जीव को कभी चोट न पहुँचाना, एक छोटे कीड़े को भी नहीं। '
                'इसका मतलब अपने शब्दों और विचारों में भी दयालु होना है।',
        'kn':
            'ಅಹಿಂಸೆ ಎಂದರೆ ಯಾವುದೇ ಜೀವಿಗೆ ನೋವು ಮಾಡದಿರುವುದು, ಒಂದು ಪುಟ್ಟ ಕೀಟಕ್ಕೂ ಸಹ. '
                'ನಿಮ್ಮ ಮಾತು ಮತ್ತು ಆಲೋಚನೆಗಳಲ್ಲೂ ದಯೆ ತೋರುವುದು.',
      },
    ),
    _GlossaryEntry(
      id: 'Tirthankara',
      aliases: ['Tirthankar', 'तीर्थंकर', 'ತೀರ್ಥಂಕರ'],
      term: {'en': 'Tirthankara', 'hi': 'तीर्थंकर', 'kn': 'ತೀರ್ಥಂಕರ'},
      pronunciation: {
        'en': 'teer-THUN-ka-ra',
        'hi': 'तीर्-थं-कर',
        'kn': 'ತೀರ್-ಥಂ-ಕರ',
      },
      definition: {
        'en':
            'A Tirthankara is a great teacher who found perfect peace and showed '
                'others the way. There were 24 of them, and Mahavira was the last.',
        'hi':
            'तीर्थंकर एक महान गुरु होते हैं जिन्होंने पूर्ण शांति पाई और दूसरों को रास्ता दिखाया। '
                'ऐसे 24 तीर्थंकर हुए, और महावीर अंतिम थे।',
        'kn':
            'ತೀರ್ಥಂಕರ ಎಂದರೆ ಪರಿಪೂರ್ಣ ಶಾಂತಿಯನ್ನು ಕಂಡುಕೊಂಡು ಇತರರಿಗೆ ದಾರಿ ತೋರಿಸಿದ ಮಹಾನ್ ಗುರು. '
                'ಅಂಥವರು 24 ಮಂದಿ ಇದ್ದರು, ಮಹಾವೀರರು ಕೊನೆಯವರು.',
      },
    ),
    _GlossaryEntry(
      id: 'Kayotsarga',
      aliases: ['Kayotsarg', 'कायोत्सर्ग', 'ಕಾಯೋತ್ಸರ್ಗ'],
      term: {'en': 'Kayotsarga', 'hi': 'कायोत्सर्ग', 'kn': 'ಕಾಯೋತ್ಸರ್ಗ'},
      pronunciation: {
        'en': 'ka-YOT-sar-ga',
        'hi': 'का-योत्-सर्ग',
        'kn': 'ಕಾ-ಯೋತ್-ಸರ್ಗ',
      },
      definition: {
        'en':
            'Kayotsarga is standing very still and quiet to calm your mind. '
                'Bahubali stood this way in the forest for a whole year.',
        'hi':
            'कायोत्सर्ग का मतलब है मन को शांत करने के लिए बिल्कुल स्थिर और चुप खड़े रहना। '
                'बाहुबली पूरे एक साल तक वन में ऐसे ही खड़े रहे।',
        'kn':
            'ಕಾಯೋತ್ಸರ್ಗ ಎಂದರೆ ಮನಸ್ಸನ್ನು ಶಾಂತಗೊಳಿಸಲು ಸಂಪೂರ್ಣ ನಿಶ್ಚಲವಾಗಿ ನಿಲ್ಲುವುದು. '
                'ಬಾಹುಬಲಿ ಕಾಡಿನಲ್ಲಿ ಒಂದು ವರ್ಷ ಹೀಗೆಯೇ ನಿಂತಿದ್ದರು.',
      },
    ),
    _GlossaryEntry(
      id: 'Moksha',
      aliases: ['मोक्ष', 'ಮೋಕ್ಷ'],
      term: {'en': 'Moksha', 'hi': 'मोक्ष', 'kn': 'ಮೋಕ್ಷ'},
      pronunciation: {'en': 'MOKE-sha', 'hi': 'मोक्-ष', 'kn': 'ಮೋಕ್-ಷ'},
      definition: {
        'en':
            'Moksha is being completely free and happy forever, with no sadness '
                'or worry left at all. It is the goal of every soul.',
        'hi':
            'मोक्ष का मतलब है हमेशा के लिए पूरी तरह मुक्त और सुखी हो जाना, जहाँ कोई दुख '
                'या चिंता न बचे। यही हर आत्मा का लक्ष्य है।',
        'kn':
            'ಮೋಕ್ಷ ಎಂದರೆ ಶಾಶ್ವತವಾಗಿ ಸಂಪೂರ್ಣ ಮುಕ್ತ ಮತ್ತು ಸಂತೋಷವಾಗಿರುವುದು, ಯಾವುದೇ ದುಃಖ '
                'ಅಥವಾ ಚಿಂತೆ ಉಳಿಯದೆ. ಇದು ಪ್ರತಿ ಆತ್ಮದ ಗುರಿ.',
      },
    ),
    _GlossaryEntry(
      id: 'Digambara',
      aliases: ['Digambar', 'दिगंबर', 'ದಿಗಂಬರ'],
      term: {'en': 'Digambara', 'hi': 'दिगंबर', 'kn': 'ದಿಗಂಬರ'},
      pronunciation: {
        'en': 'dig-AM-ba-ra',
        'hi': 'दि-गं-बर',
        'kn': 'ದಿ-ಗಂ-ಬರ',
      },
      definition: {
        'en':
            'Digambara monks give up everything they own, even clothes, to show '
                'they need nothing. The word means "dressed in sky".',
        'hi':
            'दिगंबर मुनि अपनी सारी चीज़ें, यहाँ तक कि कपड़े भी छोड़ देते हैं ताकि दिखा सकें '
                'कि उन्हें कुछ नहीं चाहिए। इस शब्द का अर्थ है "आकाश ही जिनका वस्त्र"।',
        'kn':
            'ದಿಗಂಬರ ಮುನಿಗಳು ತಮ್ಮ ಎಲ್ಲಾ ವಸ್ತುಗಳನ್ನು, ಬಟ್ಟೆಯನ್ನೂ ಸಹ ತ್ಯಜಿಸುತ್ತಾರೆ, ತಮಗೆ ಏನೂ '
                'ಬೇಡವೆಂದು ತೋರಿಸಲು. ಈ ಪದದ ಅರ್ಥ "ಆಕಾಶವೇ ಉಡುಪು".',
      },
    ),
    _GlossaryEntry(
      id: 'Aparigraha',
      aliases: ['अपरिग्रह', 'ಅಪರಿಗ್ರಹ'],
      term: {'en': 'Aparigraha', 'hi': 'अपरिग्रह', 'kn': 'ಅಪರಿಗ್ರಹ'},
      pronunciation: {
        'en': 'a-pa-ri-GRA-ha',
        'hi': 'अ-प-रि-ग्रह',
        'kn': 'ಅ-ಪ-ರಿ-ಗ್ರಹ',
      },
      definition: {
        'en':
            'Aparigraha means not wanting more and more things. You keep what you '
                'need and happily share the rest.',
        'hi':
            'अपरिग्रह का मतलब है ज़्यादा से ज़्यादा चीज़ों की चाह न रखना। जितना ज़रूरी हो '
                'उतना रखो और बाकी खुशी से बाँट दो।',
        'kn':
            'ಅಪರಿಗ್ರಹ ಎಂದರೆ ಹೆಚ್ಚು ಹೆಚ್ಚು ವಸ್ತುಗಳನ್ನು ಬಯಸದಿರುವುದು. ಬೇಕಾದಷ್ಟನ್ನು ಇಟ್ಟುಕೊಂಡು '
                'ಉಳಿದದ್ದನ್ನು ಸಂತೋಷದಿಂದ ಹಂಚುವುದು.',
      },
    ),
    _GlossaryEntry(
      id: 'Kevala Jnana',
      aliases: ['Kevala Gyana', 'Kevalgyan', 'केवल ज्ञान', 'ಕೇವಲ ಜ್ಞಾನ'],
      term: {'en': 'Kevala Jnana', 'hi': 'केवल ज्ञान', 'kn': 'ಕೇವಲ ಜ್ಞಾನ'},
      pronunciation: {
        'en': 'KAY-va-la GYAA-na',
        'hi': 'के-वल ज्ञान',
        'kn': 'ಕೇ-ವಲ ಜ್ಞಾನ',
      },
      definition: {
        'en':
            'Kevala Jnana is knowing everything perfectly, like a light switching '
                'on inside you. Bahubali found it when he let go of his pride.',
        'hi':
            'केवल ज्ञान का मतलब है सब कुछ पूरी तरह जान लेना, जैसे भीतर एक रोशनी जल उठी हो। '
                'बाहुबली को यह तब मिला जब उन्होंने अपना घमंड छोड़ा।',
        'kn':
            'ಕೇವಲ ಜ್ಞಾನ ಎಂದರೆ ಎಲ್ಲವನ್ನೂ ಪರಿಪೂರ್ಣವಾಗಿ ತಿಳಿಯುವುದು, ಒಳಗೆ ಬೆಳಕು ಹೊತ್ತಿಕೊಂಡಂತೆ. '
                'ಬಾಹುಬಲಿ ಅಹಂಕಾರ ಬಿಟ್ಟಾಗ ಇದನ್ನು ಪಡೆದರು.',
      },
    ),
    _GlossaryEntry(
      id: 'Sallekhana',
      aliases: ['संलेखना', 'ಸಲ್ಲೇಖನ'],
      term: {'en': 'Sallekhana', 'hi': 'संलेखना', 'kn': 'ಸಲ್ಲೇಖನ'},
      pronunciation: {
        'en': 'sal-LAY-kha-na',
        'hi': 'सं-लेख-ना',
        'kn': 'ಸಲ್-ಲೇಖ-ನ',
      },
      definition: {
        'en':
            'Sallekhana is a very old Jain practice where a wise elder, at the very '
                'end of a long life, calmly lets go of food and worries.',
        'hi':
            'संलेखना एक बहुत पुरानी जैन परंपरा है जिसमें कोई बुद्धिमान बुज़ुर्ग, लंबे जीवन के '
                'बिल्कुल अंत में, शांति से भोजन और चिंताएँ छोड़ देते हैं।',
        'kn':
            'ಸಲ್ಲೇಖನ ಎಂಬುದು ಬಹಳ ಹಳೆಯ ಜೈನ ಪದ್ಧತಿ; ದೀರ್ಘ ಜೀವನದ ಕೊನೆಯಲ್ಲಿ ಜ್ಞಾನಿ ಹಿರಿಯರು '
                'ಶಾಂತವಾಗಿ ಆಹಾರ ಮತ್ತು ಚಿಂತೆಗಳನ್ನು ಬಿಡುತ್ತಾರೆ.',
      },
    ),
    _GlossaryEntry(
      id: 'Anekantavada',
      aliases: ['Anekantvad', 'अनेकांतवाद', 'ಅನೇಕಾಂತವಾದ'],
      term: {'en': 'Anekantavada', 'hi': 'अनेकांतवाद', 'kn': 'ಅನೇಕಾಂತವಾದ'},
      pronunciation: {
        'en': 'a-nay-KAAN-ta-vaa-da',
        'hi': 'अ-ने-कां-त-वाद',
        'kn': 'ಅ-ನೇ-ಕಾಂ-ತ-ವಾದ',
      },
      definition: {
        'en':
            'Anekantavada means every story has more than one side. Before you '
                'argue, try seeing it the way the other person sees it.',
        'hi':
            'अनेकांतवाद का मतलब है हर बात के एक से ज़्यादा पहलू होते हैं। बहस करने से पहले '
                'उसे दूसरे की नज़र से देखने की कोशिश करो।',
        'kn':
            'ಅನೇಕಾಂತವಾದ ಎಂದರೆ ಪ್ರತಿ ವಿಷಯಕ್ಕೂ ಒಂದಕ್ಕಿಂತ ಹೆಚ್ಚು ಮುಖಗಳಿವೆ. ವಾದಿಸುವ ಮೊದಲು '
                'ಇನ್ನೊಬ್ಬರ ದೃಷ್ಟಿಯಿಂದ ನೋಡಲು ಪ್ರಯತ್ನಿಸಿ.',
      },
    ),
    _GlossaryEntry(
      id: 'Chakravartin',
      aliases: ['Chakravarti', 'चक्रवर्ती', 'ಚಕ್ರವರ್ತಿ'],
      term: {'en': 'Chakravartin', 'hi': 'चक्रवर्ती', 'kn': 'ಚಕ್ರವರ್ತಿ'},
      pronunciation: {
        'en': 'chuk-ra-VAR-tin',
        'hi': 'चक्-र-वर्-ती',
        'kn': 'ಚಕ್-ರ-ವರ್-ತಿ',
      },
      definition: {
        'en':
            'A Chakravartin is an emperor who rules over all the lands. Bharata '
                'wanted to be one, and that wish started the whole quarrel.',
        'hi':
            'चक्रवर्ती वह सम्राट होता है जो सारी धरती पर राज करता है। भरत यही बनना चाहते थे, '
                'और इसी इच्छा से पूरा झगड़ा शुरू हुआ।',
        'kn':
            'ಚಕ್ರವರ್ತಿ ಎಂದರೆ ಎಲ್ಲಾ ನಾಡುಗಳನ್ನೂ ಆಳುವ ಸಾಮ್ರಾಟ. ಭರತ ಅದನ್ನೇ ಬಯಸಿದರು, '
                'ಅದೇ ಆಸೆಯಿಂದ ಇಡೀ ಜಗಳ ಶುರುವಾಯಿತು.',
      },
    ),
    _GlossaryEntry(
      id: 'Basadi',
      aliases: ['Basti', 'बसदी', 'ಬಸದಿ'],
      term: {'en': 'Basadi', 'hi': 'बसदी', 'kn': 'ಬಸದಿ'},
      pronunciation: {'en': 'BUS-a-dee', 'hi': 'ब-स-दी', 'kn': 'ಬ-ಸ-ದಿ'},
      definition: {
        'en':
            'A Basadi is a Jain temple, especially in Karnataka. It is a quiet '
                'place where people go to think peaceful thoughts.',
        'hi':
            'बसदी एक जैन मंदिर होता है, खासकर कर्नाटक में। यह एक शांत जगह है जहाँ लोग '
                'शांत विचार करने जाते हैं।',
        'kn':
            'ಬಸದಿ ಎಂದರೆ ಜೈನ ದೇವಾಲಯ, ಮುಖ್ಯವಾಗಿ ಕರ್ನಾಟಕದಲ್ಲಿ. ಜನರು ಶಾಂತ ಆಲೋಚನೆಗಳಿಗಾಗಿ '
                'ಹೋಗುವ ಪ್ರಶಾಂತ ಸ್ಥಳ.',
      },
    ),
    _GlossaryEntry(
      id: 'Mahamastakabhisheka',
      aliases: ['Mahamastakabhishek', 'महामस्तकाभिषेक', 'ಮಹಾಮಸ್ತಕಾಭಿಷೇಕ'],
      term: {
        'en': 'Mahamastakabhisheka',
        'hi': 'महामस्तकाभिषेक',
        'kn': 'ಮಹಾಮಸ್ತಕಾಭಿಷೇಕ',
      },
      pronunciation: {
        'en': 'ma-ha-MAS-ta-ka-bhi-SHAY-ka',
        'hi': 'महा-मस्-तका-भि-षेक',
        'kn': 'ಮಹಾ-ಮಸ್-ತಕಾ-ಭಿ-ಷೇಕ',
      },
      definition: {
        'en':
            'Every twelve years, people pour milk and flowers over the giant '
                'Bahubali statue. This big, happy festival is called Mahamastakabhisheka.',
        'hi':
            'हर बारह साल में लोग बाहुबली की विशाल प्रतिमा पर दूध और फूल चढ़ाते हैं। '
                'इस बड़े, आनंदमय उत्सव को महामस्तकाभिषेक कहते हैं।',
        'kn':
            'ಪ್ರತಿ ಹನ್ನೆರಡು ವರ್ಷಕ್ಕೊಮ್ಮೆ ಜನರು ಬಾಹುಬಲಿಯ ಬೃಹತ್ ಪ್ರತಿಮೆಗೆ ಹಾಲು ಮತ್ತು ಹೂವುಗಳನ್ನು '
                'ಸುರಿಯುತ್ತಾರೆ. ಈ ದೊಡ್ಡ ಸಂತಸದ ಹಬ್ಬವೇ ಮಹಾಮಸ್ತಕಾಭಿಷೇಕ.',
      },
    ),
  ];

  String get _locale => Get.locale?.languageCode ?? 'en';

  /// Every term, resolved for the current locale, alphabetical by id.
  List<GlossaryTerm> get allTerms =>
      _entries.map((e) => _resolve(e)).toList()
        ..sort((a, b) => a.id.compareTo(b.id));

  GlossaryTerm? byId(String id) {
    for (final e in _entries) {
      if (e.id == id) return _resolve(e);
    }
    return null;
  }

  GlossaryTerm _resolve(_GlossaryEntry e) {
    String pick(Map<String, String> m) => m[_locale] ?? m['en'] ?? '';
    return GlossaryTerm(
      id: e.id,
      term: pick(e.term),
      pronunciation: pick(e.pronunciation),
      definition: pick(e.definition),
    );
  }

  /// All spellings worth matching, longest first so "Kevala Jnana" wins over
  /// a hypothetical "Kevala", and each mapped back to its canonical id.
  List<({String pattern, String id})> get _matchable {
    final out = <({String pattern, String id})>[];
    for (final e in _entries) {
      out.add((pattern: e.id, id: e.id));
      for (final a in e.aliases) {
        out.add((pattern: a, id: e.id));
      }
    }
    out.sort((a, b) => b.pattern.length.compareTo(a.pattern.length));
    return out;
  }

  /// Devanagari and Kannada code blocks. Used to decide how a term is
  /// allowed to end — see [findMatches].
  static final RegExp _indicScript = RegExp(r'[\u0900-\u097F\u0C80-\u0CFF]');

  /// Finds glossary terms in [text]. Matching is case-insensitive and only
  /// hits whole words, so "Ahimsa" in "Ahimsawala" is not a match. Returns
  /// non-overlapping matches in reading order.
  List<GlossaryMatch> findMatches(String text) {
    final matches = <GlossaryMatch>[];
    final taken = List<bool>.filled(text.length, false);

    for (final candidate in _matchable) {
      // Hindi and Kannada are agglutinative: the prose writes
      // "ತೀರ್ಥಂಕರರು" (honorific) where the glossary lists "ತೀರ್ಥಂಕರ", and
      // Devanagari does the same with case endings. Requiring a non-letter
      // *after* the term means a glossary entry silently stops underlining
      // itself the moment the sentence inflects it — which is most of the
      // time. So Indic spellings may carry a suffix, while Latin ones keep
      // the strict whole-word rule that stops "Ahimsa" matching inside
      // "Ahimsawala".
      //
      // Over-matching is held in check by [_matchable] being longest-first
      // and by the overlap check below, so a longer entry always claims the
      // text before a shorter one can attach itself to a prefix of it.
      final indic = _indicScript.hasMatch(candidate.pattern);
      final trailingGuard = indic ? '' : '(?![\\p{L}\\p{N}])';
      final pattern = RegExp(
        // \b is ASCII-only in Dart, so it can't be used for Devanagari or
        // Kannada. Guard with explicit "not a letter/digit" lookarounds that
        // work across scripts instead.
        '(?<![\\p{L}\\p{N}])${RegExp.escape(candidate.pattern)}$trailingGuard',
        caseSensitive: false,
        unicode: true,
      );
      for (final m in pattern.allMatches(text)) {
        final overlaps =
            List.generate(m.end - m.start, (i) => taken[m.start + i])
                .any((t) => t);
        if (overlaps) continue;
        for (var i = m.start; i < m.end; i++) {
          taken[i] = true;
        }
        matches.add(GlossaryMatch(
          start: m.start,
          end: m.end,
          termId: candidate.id,
          matchedText: text.substring(m.start, m.end),
        ));
      }
    }

    matches.sort((a, b) => a.start.compareTo(b.start));
    return matches;
  }
}

class GlossaryMatch {
  final int start;
  final int end;
  final String termId;
  final String matchedText;

  const GlossaryMatch({
    required this.start,
    required this.end,
    required this.termId,
    required this.matchedText,
  });
}
