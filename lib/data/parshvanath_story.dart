import '../models/story_page.dart';

const String parshvanathProseArtFolder = 'assets/images/parshvanath';

StoryPage _page({
  required int number,
  required String title,
  required String text,
  required StoryPageLayout layoutType,
}) {
  final filename = 'page_${number.toString().padLeft(2, '0')}.png';
  return StoryPage(
    imagePath: layoutType == StoryPageLayout.illustrated
        ? '$parshvanathProseArtFolder/$filename'
        : '',
    title: title,
    text: text,
    sceneDescription: title,
    layoutType: layoutType,
  );
}

/// The complete Parshvanath prose story. This source intentionally does not
/// reuse comic captions or any part of the retired 16-scene prose dataset.
List<StoryPage> parshvanathProsePages() => [
  _page(
    number: 1,
    title: 'A Prince in the Forest',
    layoutType: StoryPageLayout.textOnly,
    text:
        'One day, Prince Parshvanath was walking through a forest with his brother. As they went along, they saw an ascetic named Kamatha performing a religious fire ritual.\n\nKamatha was preparing to split a large piece of wood for the fire. Parshvanath looked carefully at the log and realized that two snakes were trapped inside it.',
  ),
  _page(
    number: 2,
    title: 'Life Within the Log',
    layoutType: StoryPageLayout.illustrated,
    text:
        'Parshvanath hurried toward Kamatha and gently stopped him. “Please do not cut that log,” he said. “There are two living snakes inside it.”\n\nKamatha did not believe the young prince. Angered by the warning, he replied, “Are you such a great knower that you can see what is hidden inside?” Ignoring Parshvanath’s request, he struck the wood.',
  ),
  _page(
    number: 3,
    title: 'The Two Snakes',
    layoutType: StoryPageLayout.illustrated,
    text:
        'As the log split open, two snakes were revealed inside. They had been badly injured by Kamatha’s blow, and Kamatha was shocked to see that Parshvanath had spoken the truth.\n\nParshvanath immediately went close to the suffering snakes. He did not become angry with Kamatha; instead, his thoughts were filled with compassion for the injured creatures.',
  ),
  _page(
    number: 4,
    title: 'Words of Peace',
    layoutType: StoryPageLayout.illustrated,
    text:
        'Parshvanath peacefully recited the Namokar Mantra before the two snakes. He comforted them so that they would not spend their final moments in fear, anger, or hatred.\n\nListening to his calm and compassionate words, the snakes became peaceful. They left their bodies without anger and attained a fortunate rebirth.',
  ),
  _page(
    number: 5,
    title: 'Anger Becomes Hatred',
    layoutType: StoryPageLayout.textOnly,
    text:
        'Kamatha now understood that he had been wrong. Yet instead of humbly accepting his mistake, his anger toward Parshvanath deepened into hatred.\n\nEven after death, this hostility did not disappear. According to the story, Kamatha was reborn in another form and continued trying to trouble Parshvanath through later births.',
  ),
  _page(
    number: 6,
    title: 'Parshvanath the Ascetic',
    layoutType: StoryPageLayout.illustrated,
    text:
        'In his final human birth, Parshvanath renounced worldly life and devoted himself completely to spiritual practice. He remained steady in deep meditation, freeing his mind from attachment, anger, pride, and fear.\n\nKamatha, still carrying the hatred of earlier lives, saw Parshvanath absorbed in meditation. He decided once again to disturb him.',
  ),
  _page(
    number: 7,
    title: 'The Terrible Storm',
    layoutType: StoryPageLayout.illustrated,
    text:
        'A violent storm gathered around the meditating Parshvanath. Thunder roared, lightning flashed, and heavy rain poured down upon him.\n\nYet Parshvanath did not move from his meditation. Through the noise, rain, and danger, his mind remained peaceful and completely undisturbed.',
  ),
  _page(
    number: 8,
    title: 'Padmavati Remembers',
    layoutType: StoryPageLayout.illustrated,
    text:
        'As the danger grew, a tremor was felt in the realm of the Nagas. Naga Queen Padmavati remembered her connection with the compassionate one who had helped her and her companion in their previous birth as the two snakes.\n\nRealizing that Parshvanath was in danger, she immediately alerted her husband, Naga King Dharanendra. Together, they went to protect the meditating Tirthankara.',
  ),
  _page(
    number: 9,
    title: 'Dharanendra’s Canopy',
    layoutType: StoryPageLayout.illustrated,
    text:
        'Dharanendra reached Parshvanath and rose behind him in his magnificent Naga form. Spreading his many powerful serpent hoods above Parshvanath, he formed a great protective canopy.\n\nThe rain and storm continued, but Parshvanath remained untouched in his meditation. Dharanendra stood faithfully above him, remembering the compassion Parshvanath had once shown him.',
  ),
  _page(
    number: 10,
    title: 'Padmavati’s Umbrella',
    layoutType: StoryPageLayout.illustrated,
    text:
        'Padmavati saw Dharanendra protecting Parshvanath and was filled with devotion and affection. She also wished to protect Dharanendra as he continued his service.\n\nShe raised a silver umbrella above Dharanendra’s serpent canopy. Thus Padmavati and Dharanendra stood together in devotion while Parshvanath remained perfectly calm beneath them.',
  ),
  _page(
    number: 11,
    title: 'Hatred Is Defeated',
    layoutType: StoryPageLayout.textOnly,
    text:
        'No storm could disturb Parshvanath’s inner peace. Kamatha’s anger and hatred were powerless before the Tirthankara’s meditation, compassion, and complete absence of hostility.\n\nAt last, Kamatha understood that hatred could never defeat true spiritual strength. The story says that he accepted his defeat and sought forgiveness from Parshvanath.',
  ),
  _page(
    number: 12,
    title: 'The Omniscient Lord',
    layoutType: StoryPageLayout.illustrated,
    text:
        'Through his spiritual practice, Parshvanath attained Kevala Jnana, the state of perfect and infinite knowledge. As an Arihant and Tirthankara, he taught the path of right faith, right knowledge, right conduct, compassion, and nonviolence.\n\nA divine Samavasarana was established for his teaching, where beings could listen peacefully to the words of the Jina.',
  ),
  _page(
    number: 13,
    title: 'Dharanendra and Padmavati',
    layoutType: StoryPageLayout.textOnly,
    text:
        'According to the tradition described in this story, Dharanendra and Padmavati received a special place in connection with Bhagawan Parshvanath. They became his Yaksha and Yakshi, remembered by devotees as protective deities associated with him.\n\nPadmavati came to be especially loved by devotees who prayed to her with faith during times of difficulty. Dharanendra too remained closely associated with the image and worship of Bhagawan Parshvanath.',
  ),
  _page(
    number: 14,
    title: 'The Protecting Mother',
    layoutType: StoryPageLayout.textOnly,
    text:
        'Over time, Padmavati Devi became worshipped at several Jain sacred places. The source particularly remembers her traditions at Humbucha, Balnadu, Varanga, and other places associated with Padmavati worship.\n\nDevotees remember her as a compassionate guardian who watches over those who approach her with sincere faith.',
  ),
  _page(
    number: 15,
    title: 'The Victory of Ahimsa',
    layoutType: StoryPageLayout.textOnly,
    text:
        'The story of Parshvanath and Kamatha teaches that anger answered with anger only creates more suffering. Parshvanath faced cruelty, danger, and hatred without allowing hatred to enter his own heart.\n\nHis compassion toward even two tiny creatures changed their future, while his peace remained stronger than every attack against him. Ahimsa, forgiveness, and inner calm are the true victories celebrated in this story.',
  ),
];
