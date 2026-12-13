import 'package:flutter/material.dart';

const storySearchAliases = <String, List<String>>{
  'maharakshasa_vidyadhara': [
    'maharakshasa',
    'maharakshaka',
    'vidyadhara',
    'vidhyadara',
    'mudita',
    'sanatkumara',
    'ಮಹಾರಾಕ್ಷಸ',
    'महाराक्षस',
  ],
  'danthikumara': [
    'danthikumara',
    'dantikumara',
    'dantakumara',
    'sudharma',
    'darunavila',
    'shrenika',
    'ದಂತಿಕುಮಾರ',
    'दंतिकुमार',
  ],
  'bhaktamara_stotra': ['bhaktamara', 'bhakthamara', 'manatunga', 'ujjayini'],
  'namokara_mantra_mahime': [
    'namokara',
    'namokar',
    'navkar',
    'namokara mantra mahime',
  ],
};

/// A filterable tag. [id] is the canonical (locale-independent) value stored
/// on [Story.characters]/[Story.virtues]/[Story.festivals]; [labelKey] is
/// what gets shown, resolved with `.tr` at render time.
class SearchTag {
  final String id;
  final String labelKey;
  final IconData? icon;

  const SearchTag({required this.id, required this.labelKey, this.icon});
}

const List<SearchTag> virtueTags = [
  SearchTag(
    id: 'Anumodana',
    labelKey: 'virtue_anumodana',
    icon: Icons.volunteer_activism_rounded,
  ),
  SearchTag(
    id: 'Repentance',
    labelKey: 'virtue_repentance',
    icon: Icons.self_improvement_rounded,
  ),
  SearchTag(
    id: 'SelfRestraint',
    labelKey: 'virtue_self_restraint',
    icon: Icons.self_improvement_rounded,
  ),
  SearchTag(
    id: 'KeepingWord',
    labelKey: 'virtue_keeping_word',
    icon: Icons.handshake_rounded,
  ),
  SearchTag(
    id: 'SpiritualTransformation',
    labelKey: 'virtue_spiritual_transformation',
    icon: Icons.spa_rounded,
  ),
  SearchTag(
    id: 'Ahimsa',
    labelKey: 'virtue_ahimsa',
    icon: Icons.volunteer_activism_rounded,
  ),
  SearchTag(
    id: 'Humility',
    labelKey: 'virtue_humility',
    icon: Icons.self_improvement_rounded,
  ),
  SearchTag(
    id: 'Vairagya',
    labelKey: 'virtue_vairagya',
    icon: Icons.air_rounded,
  ),
  SearchTag(
    id: 'InnerPeace',
    labelKey: 'virtue_inner_peace',
    icon: Icons.spa_rounded,
  ),
  SearchTag(
    id: 'Tapas',
    labelKey: 'virtue_tapas',
    icon: Icons.self_improvement_rounded,
  ),
  SearchTag(
    id: 'Forgiveness',
    labelKey: 'virtue_forgiveness',
    icon: Icons.handshake_rounded,
  ),
  SearchTag(id: 'Peace', labelKey: 'virtue_peace', icon: Icons.spa_rounded),
  SearchTag(
    id: 'Truth',
    labelKey: 'virtue_truth',
    icon: Icons.lightbulb_rounded,
  ),
  SearchTag(
    id: 'Aparigraha',
    labelKey: 'virtue_nonattachment',
    icon: Icons.air_rounded,
  ),
  SearchTag(
    id: 'EgoConquest',
    labelKey: 'virtue_egoconquest',
    icon: Icons.psychology_rounded,
  ),
  SearchTag(
    id: 'Compassion',
    labelKey: 'virtue_compassion',
    icon: Icons.favorite_rounded,
  ),
  SearchTag(
    id: 'Detachment',
    labelKey: 'virtue_detachment',
    icon: Icons.air_rounded,
  ),
  SearchTag(
    id: 'Equanimity',
    labelKey: 'virtue_equanimity',
    icon: Icons.balance_rounded,
  ),
  SearchTag(
    id: 'Patience',
    labelKey: 'virtue_patience',
    icon: Icons.hourglass_bottom_rounded,
  ),
  SearchTag(
    id: 'Ratnatraya',
    labelKey: 'virtue_ratnatraya',
    icon: Icons.auto_awesome_rounded,
  ),
  SearchTag(
    id: 'BhedaVijnana',
    labelKey: 'virtue_bheda_vijnana',
    icon: Icons.self_improvement_rounded,
  ),
];

const List<SearchTag> characterTags = [
  SearchTag(id: 'Maharakshasa', labelKey: 'char_maharakshasa'),
  SearchTag(id: 'Mudita', labelKey: 'char_mudita'),
  SearchTag(id: 'Sanatkumara', labelKey: 'char_sanatkumara'),
  SearchTag(id: 'Danthikumara', labelKey: 'char_danthikumara'),
  SearchTag(id: 'Sudharma', labelKey: 'char_sudharma'),
  SearchTag(id: 'Darunavila', labelKey: 'char_darunavila'),
  SearchTag(id: 'Shrenika', labelKey: 'char_shrenika'),
  SearchTag(id: 'Manatunga', labelKey: 'char_bhakta_0'),
  SearchTag(id: 'Raja Bhoja', labelKey: 'char_bhakta_1'),
  SearchTag(id: 'Kalidasa', labelKey: 'char_bhakta_2'),
  SearchTag(id: 'Dhananjaya', labelKey: 'char_bhakta_3'),
  SearchTag(id: 'Chakreshwari Mathe', labelKey: 'char_bhakta_4'),
  SearchTag(id: 'Mahakali', labelKey: 'char_bhakta_5'),
  SearchTag(id: 'Vidyucchora', labelKey: 'char_vidyucchora'),
  SearchTag(id: 'Yamadanda', labelKey: 'char_yamadanda'),
  SearchTag(id: 'Vamaratha', labelKey: 'char_vamaratha'),
  SearchTag(id: 'Shivagupta', labelKey: 'char_shivagupta'),
  SearchTag(id: 'Gunadhara', labelKey: 'char_gunadhara'),
  SearchTag(id: 'Vidyudanga', labelKey: 'char_vidyudanga'),
  SearchTag(id: 'Varangayi', labelKey: 'char_varangayi'),
  SearchTag(id: 'Chanakya', labelKey: 'char_chanakya'),
  SearchTag(id: 'Chandrabhukta', labelKey: 'char_chandrabhukta'),
  SearchTag(id: 'Bindusagara', labelKey: 'char_bindusagara'),
  SearchTag(id: 'Kapi', labelKey: 'char_kapi'),
  SearchTag(id: 'Padma', labelKey: 'char_padma'),
  SearchTag(id: 'Mahapadma', labelKey: 'char_mahapadma'),
  SearchTag(id: 'AcharyaMativara', labelKey: 'char_mativara'),
  SearchTag(id: 'Chandramati', labelKey: 'char_chandramati'),
  SearchTag(id: 'Yashomati', labelKey: 'char_yashomati'),

  SearchTag(id: 'ChandraguptaMaurya', labelKey: 'char_chandragupta_maurya'),
  SearchTag(id: 'Nanda', labelKey: 'char_nanda'),
  SearchTag(id: 'Bindusara', labelKey: 'char_bindusara'),
  SearchTag(id: 'Subandhu', labelKey: 'char_subandhu'),
  SearchTag(id: 'Bahubali', labelKey: 'char_bahubali'),
  SearchTag(id: 'Bharata', labelKey: 'char_bharata'),
  SearchTag(id: 'Rishabhanatha', labelKey: 'char_rishabhanatha'),
  SearchTag(id: 'Rishabhadeva', labelKey: 'char_rishabhadeva'),
  SearchTag(id: 'Brahmi', labelKey: 'char_brahmi'),
  SearchTag(id: 'Sundari', labelKey: 'char_sundari'),
  SearchTag(id: 'Neelanjana', labelKey: 'char_neelanjana'),
  SearchTag(id: 'Chavundaraya', labelKey: 'char_chavundaraya'),
  SearchTag(id: 'Kalaladevi', labelKey: 'char_kalaladevi'),
  SearchTag(id: 'Gullakayajji', labelKey: 'char_gullakayajji'),
  SearchTag(id: 'Padmavati', labelKey: 'char_padmavati'),
  SearchTag(id: 'ParshvaKumar', labelKey: 'char_parshva_kumar'),
  SearchTag(id: 'Ashvasen', labelKey: 'char_ashvasen'),
  SearchTag(id: 'Vamadevi', labelKey: 'char_vamadevi'),
  SearchTag(id: 'Prabhavati', labelKey: 'char_prabhavati'),
  SearchTag(id: 'Kamath', labelKey: 'char_kamath'),
  SearchTag(id: 'Meghamali', labelKey: 'char_meghamali'),
  SearchTag(id: 'Dharanendra', labelKey: 'char_dharanendra'),
];

const List<SearchTag> festivalTags = [
  SearchTag(
    id: 'Mahamastakabhisheka',
    labelKey: 'festival_mahamastakabhisheka',
  ),
  SearchTag(id: 'Paryushan', labelKey: 'festival_paryushan'),
  SearchTag(id: 'MahavirJayanti', labelKey: 'festival_mahavir_jayanti'),
  SearchTag(id: 'Diwali', labelKey: 'festival_diwali'),
];
