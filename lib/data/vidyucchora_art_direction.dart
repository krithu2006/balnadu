// Scene directions and generation prompts for the corrected source.
const vidyucchoraVisualRules =
    "Polished child-friendly children’s illustration / comic for ages 6–12; warm historical Indian Jain setting, clear readable composition, expressive unobstructed faces. Consistent characters across all pages: Vidyucchora and Yamadanda begin aged 10–12 and grow into adults; preserve adult facial identity through king, daytime anjana disguise, healthy night form and later muni. Before renunciation Vidyucchora is clothed, with royal ornaments only as appropriate; after renunciation every ascetic is a Jain Digambara muni, traditionally naked, respectfully nonsexual and child-appropriate: shorn hairless head, lean healthy body, calm expression, no robes, crown or jewellery. Use upper-body framing or natural foreground stone/foliage to conceal pelvic anatomy without obscuring faces or changing kayotsarga standing posture. This also applies to Shivagupta, Gunadhara and renouncing fathers. No Buddhist iconography, ushnisha, cranial bump, topknot, modern objects, fantasy costumes, graphic illness, blood or violence. Varangayi’s insects are the source’s supernatural trial, not a fantasy redesign. No lettering, speech bubbles, watermark or logo in generated art; the app supplies localized text.";
const vidyucchoraScenes = <List<String>>[
  [
    "Venatata palace; young Prince Vidyucchora with Jitashatru and Vijayamati, warm family faces.",
    "Gurukula courtyard; Vidyucchora and Yamadanda aged 10–12 study with Siddhartha, attentive faces.",
  ],
  [
    "Garden; older friends discuss Yamadanda becoming a protector, confident faces.",
    "Same garden; the friends exchange their reckless challenge, playful overconfidence, no sinister mood.",
  ],
  [
    "Venatata court; adult Vidyucchora receives royal duties; Yamadanda receives protector duties.",
    "Yamadanda travels away, uneasy; arrival at Mithila to serve Vamaratha.",
  ],
  [
    "Venatata; clothed adult king leaves trusted ministers in charge and departs alone in simple black clothes.",
    "Moonlit Mithila outskirts; Vidyucchora reaches an abandoned stone temple, secretive expression.",
  ],
  [
    "Abandoned temple at dawn; adult Vidyucchora applies anjana, quietly intent.",
    "Mithila street; same adult in sick-looking beggar disguise, worn clothes, tired face, weakened-looking limbs; no graphic wounds, no ridicule.",
  ],
  [
    "Temple at sunset; adult returns to healthy natural appearance, composed face; no magical spectacle.",
    "Night street; same adult in fine historical clothes, fragrance and flowers, confident face; no disease disguise.",
  ],
  [
    "Mountain cave at night; Vidyucchora stores stolen jewellery and small boxes, secretive face.",
    "He closes cave with heavy boulder, then returns to abandoned temple by dawn; disguise continuity.",
  ],
  [
    "Mithila palace at night; clothed Vidyucchora takes Sarvarujapahara from royal storage, not from a Jina image.",
    "Morning palace; empty necklace chest; distressed Vamaratha instructs attentive Yamadanda.",
  ],
  [
    "Mithila streets and outskirts; Yamadanda searches for six days, concerned.",
    "Seventh day; disguised beggar crosses muddy ditch agilely; Yamadanda observes, suspicious; avoid illness stereotypes.",
  ],
  [
    "Mithila court; Yamadanda presents disguised suspect to surprised Vamaratha.",
    "Yamadanda applies pratyanjana; same adult revealed healthy, court astonished; clear before-and-after sequence.",
  ],
  [
    "Cold Magha night; Vidyucchora faces hardship, seated steady; no violence, instruments of torture or wounds.",
    "Childhood memory inside Sahasrakuta Chaityalaya; child Vidyucchora listens to Digambara Acharya Shivagupta on violence, hunting, passionate lies, harm, theft, misconduct, limitless parigraha, sinful karma and naraka. His clothed upadhyaya worships the smooth-headed Jina. Naraka only abstract darkness and muted red-brown glow; no suffering bodies.",
  ],
  [
    "Same childhood teaching: dana, puja, shila, upavasa, shravaka dharma, tapa and punya; ahimsa, satya, achaurya, samyama and aparigraha. Svarga indicated by gentle serene light, distinct from apavarga/moksha; no fantasy palace or physical ascent.",
    "Return to present Magha night: adult clothed Vidyucchora dominates, calm and resolved. Remembered karmic consequences and mental restraint help him endure thirty-two punishments; subtle abstract dark path and lit Jain temple echo, no torture, wounds or horror.",
  ],
  [
    "Mithila court; Yamadanda endangered and worried; Vidyucchora steps forward without disguise.",
    "Vidyucchora confesses to Vamaratha and asks that Yamadanda be spared, sincere courage.",
  ],
  [
    "Open mountain cave; townspeople identify and recover their belongings, relieved faces.",
    "Vidyucchora respectfully returns Sarvarujapahara to Vamaratha and requests forgiveness for Yamadanda, remorseful and sincere.",
  ],
  [
    "Mithila court; Vamaratha learns Vidyucchora is king of Venatata, respectful; Vidyucchora reflective.",
    "Morning road; Vidyucchora and Yamadanda return together to Venatata, thoughtful friendship.",
  ],
  [
    "Venatata court; Vidyucchora addresses family, ministers and people, joins hands seeking universal forgiveness.",
    "He gives crown and kingdom to eldest son Vidyudanga; Yamadanda receives city protection duties, peaceful faces.",
  ],
  [
    "Sahasrakuta Jain temple; clothed adult Vidyucchora bows before Jina and Acharya Gunadhara; crown and ornaments set aside.",
    "Time passage: adult Vidyucchora as Digambara muni studies Agamas with teacher for twelve years, then leads five hundred disciples; represent group and time clearly.",
  ],
  [
    "Tamralipti approach; Varangayi warns travelling adult munis during her festival, stern face; no invented divine attributes.",
    "Outside western town at moonlit night; adult Vidyucchora Muni stands in kayotsarga, arms relaxed down, no seated pose; large biting insects surround him, calm face, no gore.",
  ],
  [
    "Same night; adult Vidyucchora Muni remains standing motionless amid insects, tranquil without hatred.",
    "First dawn light; same standing meditation recalled in peaceful sky; liberation conveyed symbolically, no bodily ascent, god transformation or heaven scene.",
  ],
  [
    "Symbolic warm path from returned treasure toward a calm dawn, no new plot events; truthful courage and forgiveness.",
    "Special luminous lotus and open sky with space for app-rendered moral; self-restraint and steadiness, Jain historical aesthetics.",
  ],
];
String vidyucchoraStoryPrompt(int index) =>
    '$vidyucchoraVisualRules Landscape 16:9. ${vidyucchoraScenes[index].join(' ')}';
String vidyucchoraComicPrompt(int index) =>
    '$vidyucchoraVisualRules Portrait 2:3, exactly two equal stacked panels. Top: ${vidyucchoraScenes[index][0]} Bottom: ${vidyucchoraScenes[index][1]} Reserve clear background for localized captions; no faces in overlay areas.';
