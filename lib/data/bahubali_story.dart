import 'package:get/get.dart';

import '../models/story_page.dart';

const String bahubaliProseArtFolder = 'assets/images/stories/bahubali';
const Set<int> bahubaliIllustratedPages = {4, 14, 15, 18, 20, 22};

const Map<String, String> bahubaliEnglish = {
  'bahubali_p1_title': 'Page 1',
  'bahubali_p1_text':
      'Long ago, Rishabhadeva was the king of Ayodhya. He is also known as Adinatha. In Jain tradition, he is the first Tirthankara of this time cycle. He taught people many arts and skills that helped them live well.',
  'bahubali_p2_title': 'Page 2',
  'bahubali_p2_text':
      'Rishabhadeva had many children. Bharata and Bahubali were among his important sons, while Brahmi and Sundari were his daughters. Bharata grew into a brave and capable ruler. Bahubali was a tall, strong, and handsome prince.',
  'bahubali_p3_title': 'Page 3',
  'bahubali_p3_text':
      'One day, a grand dance performance was held in Rishabhadeva\'s royal court. Soudharma Indra had arranged the special performance. A beautiful dancer named Neelanjana danced gracefully. Everyone watched her with joy.',
  'bahubali_p4_title': 'Page 4',
  'bahubali_p4_text':
      'In the middle of the dance, Neelanjana\'s lifespan came to an end, and she disappeared in an instant. So that the performance would not stop, Soudharma Indra created another dancer who looked just like her. Most people in the court did not notice that anything had changed.',
  'bahubali_p5_title': 'Page 5',
  'bahubali_p5_text':
      'But Rishabhadeva understood what had happened. The truth touched his heart: "Youth, beauty, wealth, and power do not last forever." He realized that everything in life changes one day. A deep feeling of detachment arose within him.',
  'bahubali_p6_title': 'Page 6',
  'bahubali_p6_text':
      'Rishabhadeva decided to give up royal life. He divided his kingdom among his sons. Bharata received the kingdom of Ayodhya, while Bahubali received the kingdom of Podanapura. Rishabhadeva then became a monk and followed the path of spiritual practice.',
  'bahubali_p7_title': 'Page 7',
  'bahubali_p7_text':
      'As time passed, Bharata became a very powerful king. One day, the divine Chakraratna appeared in his armoury. It was understood as a sign that he was destined to become a Chakravarti. Bharata began his journey of conquest.',
  'bahubali_p8_title': 'Page 8',
  'bahubali_p8_text':
      'Bharata conquered many kingdoms and returned to Ayodhya. But before entering the city, the Chakraratna suddenly stopped. His ministers said, "Your victory is not complete yet." Some of Bharata\'s brothers had still not accepted his rule.',
  'bahubali_p9_title': 'Page 9',
  'bahubali_p9_text':
      'Bharata sent a message to his brothers. Many of them decided that giving up everything was better than fighting their own brother for a kingdom. They left their kingdoms and followed Rishabhadeva\'s spiritual path. But Bahubali would not bow down simply because he was forced to do so.',
  'bahubali_p10_title': 'Page 10',
  'bahubali_p10_text':
      'Bharata\'s and Bahubali\'s armies stood facing each other, ready for battle. The elders worried that thousands of lives could be put in danger. They wondered, "Why should so many people suffer because of a problem between two brothers?" So they suggested that the brothers settle the matter through contests instead of war.',
  'bahubali_p11_title': 'Page 11',
  'bahubali_p11_text':
      'The first contest was a staring contest. Bharata and Bahubali stood looking directly into each other\'s eyes. Bahubali was taller and stood firmly. In the end, Bahubali won.',
  'bahubali_p12_title': 'Page 12',
  'bahubali_p12_text':
      'Next came the water contest. The two brothers stood in water and splashed water at each other. Bahubali\'s greater height gave him an advantage. Bahubali won this contest too.',
  'bahubali_p13_title': 'Page 13',
  'bahubali_p13_text':
      'The final contest was wrestling. Both brothers used all their strength. At last, Bahubali lifted Bharata completely off the ground. Everyone watched anxiously, wondering what would happen next.',
  'bahubali_p14_title': 'Page 14',
  'bahubali_p14_text':
      'At that moment, a question arose in Bahubali\'s mind: "What am I doing?" He realized that he was about to hurt his own elder brother for the sake of a kingdom and power. He remembered that his father had given up an enormous empire. Bahubali gently lowered Bharata back to the ground.',
  'bahubali_p15_title': 'Page 15',
  'bahubali_p15_text':
      'Bharata became very angry after his defeat. He sent the Chakraratna toward Bahubali. But the chakra did not harm Bahubali at all. It circled around him and returned.',
  'bahubali_p16_title': 'Page 16',
  'bahubali_p16_text':
      'This event changed Bharata\'s heart. He understood how far anger and pride had carried him. He went to Bahubali and asked for forgiveness. The conflict between the two brothers finally ended.',
  'bahubali_p17_title': 'Page 17',
  'bahubali_p17_text':
      'But another great change had taken place within Bahubali. He no longer wanted a kingdom or power. He decided to give up his wealth and royal position and devote himself to spiritual practice. The great warrior Bahubali now became a peaceful seeker.',
  'bahubali_p18_title': 'Page 18',
  'bahubali_p18_text':
      'Bahubali stood completely still in Kayotsarga meditation. Days and months passed, but he did not leave his meditation. Vines grew around his legs. Anthills formed near his feet.',
  'bahubali_p19_title': 'Page 19',
  'bahubali_p19_text':
      'Although Bahubali had given up so much, a small trace of pride still remained in his mind. He hesitated to bow to his younger brothers, who had taken initiation before him. He was older in age, but they had entered the spiritual path earlier. This subtle pride became an obstacle in his spiritual journey.',
  'bahubali_p20_title': 'Page 20',
  'bahubali_p20_text':
      'Rishabhadeva understood this and sent Brahmi and Sundari to Bahubali. Looking lovingly at their brother, they said, "Brother, come down from the elephant." Bahubali was surprised. "But I am not sitting on any elephant!" he thought.',
  'bahubali_p21_title': 'Page 21',
  'bahubali_p21_text':
      'After a while, Bahubali understood the true meaning of their words. The "elephant" they spoke of was a symbol of his pride. Even after giving up his kingdom, the feeling "I am greater" was still hidden within him. The moment he understood this, his pride melted away.',
  'bahubali_p22_title': 'Page 22',
  'bahubali_p22_text':
      'Bahubali was now ready to bow humbly to everyone. He no longer thought of himself as greater than anyone else. The final bond in his mind fell away. Bahubali attained Kevala Jnana.',
  'bahubali_p23_title': 'Page 23',
  'bahubali_p23_text':
      'Much later, a change also came into Bharata\'s life. One day, a ring slipped from his finger. Looking at his hand without its ornament, he realized that even the beauty of the body does not last forever. He deeply understood the impermanence of life.',
  'bahubali_p24_title': 'Page 24',
  'bahubali_p24_text':
      'Bharata, who had once wished to conquer the whole world, now wanted to discover the truth within himself. He too gave up worldly life and followed the path of spiritual practice. In the end, Bharata attained Moksha.\n\nTrue greatness lies in conquering oneself and living with humility.',
};

const Map<String, String> bahubaliHindi = {
  'bahubali_p1_title': 'पृष्ठ 1',
  'bahubali_p1_text':
      'बहुत समय पहले अयोध्या में ऋषभदेव राजा थे। उन्हें आदिनाथ के नाम से भी जाना जाता है। जैन परंपरा में वे इस कालचक्र के प्रथम तीर्थंकर हैं। उन्होंने लोगों को अच्छे जीवन के लिए अनेक कलाएँ और कौशल सिखाए।',
  'bahubali_p2_title': 'पृष्ठ 2',
  'bahubali_p2_text':
      'ऋषभदेव की अनेक संतानें थीं। उनके पुत्रों में भरत और बाहुबली प्रमुख थे, जबकि ब्राह्मी और सुंदरी उनकी पुत्रियाँ थीं। भरत एक साहसी और योग्य राजा बने। बाहुबली लंबे, शक्तिशाली और सुंदर राजकुमार थे।',
  'bahubali_p3_title': 'पृष्ठ 3',
  'bahubali_p3_text':
      'एक दिन ऋषभदेव के राजदरबार में भव्य नृत्य का आयोजन हुआ। इस विशेष कार्यक्रम की व्यवस्था सौधर्म इंद्र ने की थी। नीलांजना नाम की एक सुंदर नर्तकी मनमोहक नृत्य कर रही थी। सभी लोग आनंद से उसका नृत्य देख रहे थे।',
  'bahubali_p4_title': 'पृष्ठ 4',
  'bahubali_p4_text':
      'नृत्य के बीच ही नीलांजना की आयु पूरी हो गई और वह एक ही क्षण में वहाँ से अदृश्य हो गई। कार्यक्रम रुक न जाए, इसलिए सौधर्म इंद्र ने उसी जैसी दिखने वाली दूसरी नर्तकी को प्रकट किया। दरबार में बैठे अधिकतर लोगों को इस बदलाव का पता ही नहीं चला।',
  'bahubali_p5_title': 'पृष्ठ 5',
  'bahubali_p5_text':
      'लेकिन ऋषभदेव समझ गए कि क्या हुआ था। यह सत्य उनके मन को छू गया: "यौवन, सुंदरता, धन और सत्ता—कुछ भी हमेशा नहीं रहता।" उन्हें समझ आया कि जीवन में सब कुछ एक दिन बदल जाता है। उनके मन में गहरा वैराग्य जाग उठा।',
  'bahubali_p6_title': 'पृष्ठ 6',
  'bahubali_p6_text':
      'ऋषभदेव ने राजसी जीवन त्यागने का निर्णय लिया। उन्होंने अपना राज्य अपने पुत्रों में बाँट दिया। भरत को अयोध्या का राज्य मिला और बाहुबली को पोदनपुर का राज्य मिला। इसके बाद ऋषभदेव मुनि बने और आत्मसाधना के मार्ग पर चल पड़े।',
  'bahubali_p7_title': 'पृष्ठ 7',
  'bahubali_p7_text':
      'समय बीतने के साथ भरत बहुत शक्तिशाली राजा बने। एक दिन उनके शस्त्रागार में दिव्य चक्ररत्न प्रकट हुआ। इसे उनके चक्रवर्ती बनने का संकेत माना गया। भरत ने अपनी विजय यात्रा शुरू की।',
  'bahubali_p8_title': 'पृष्ठ 8',
  'bahubali_p8_text':
      'भरत ने कई राज्यों पर विजय प्राप्त की और अयोध्या लौट आए। लेकिन नगर में प्रवेश करने से पहले चक्ररत्न अचानक रुक गया। उनके मंत्रियों ने कहा, "आपकी विजय अभी पूरी नहीं हुई है।" भरत के कुछ भाइयों ने अभी तक उनकी अधीनता स्वीकार नहीं की थी।',
  'bahubali_p9_title': 'पृष्ठ 9',
  'bahubali_p9_text':
      'भरत ने अपने भाइयों को संदेश भेजा। उनमें से कई ने सोचा कि राज्य के लिए अपने ही भाई से लड़ने से अच्छा सब कुछ त्याग देना है। उन्होंने अपने राज्य छोड़ दिए और ऋषभदेव के आध्यात्मिक मार्ग पर चल पड़े। लेकिन बाहुबली ने बलपूर्वक झुकना स्वीकार नहीं किया।',
  'bahubali_p10_title': 'पृष्ठ 10',
  'bahubali_p10_text':
      'भरत और बाहुबली की सेनाएँ युद्ध के लिए आमने-सामने खड़ी थीं। बुज़ुर्गों को चिंता हुई कि हजारों लोगों का जीवन खतरे में पड़ सकता है। उन्होंने सोचा, "दो भाइयों के बीच के विवाद के लिए इतने लोगों को क्यों कष्ट उठाना चाहिए?" इसलिए उन्होंने युद्ध की जगह दोनों भाइयों के बीच प्रतियोगिताएँ कराने का सुझाव दिया।',
  'bahubali_p11_title': 'पृष्ठ 11',
  'bahubali_p11_text':
      'पहली प्रतियोगिता दृष्टियुद्ध थी। भरत और बाहुबली एक-दूसरे की आँखों में देखते हुए खड़े रहे। बाहुबली अधिक लंबे थे और दृढ़ता से खड़े रहे। अंत में बाहुबली जीत गए।',
  'bahubali_p12_title': 'पृष्ठ 12',
  'bahubali_p12_text':
      'इसके बाद जलयुद्ध हुआ। दोनों भाई पानी में खड़े होकर एक-दूसरे पर पानी उछालने लगे। बाहुबली की अधिक ऊँचाई से उन्हें लाभ मिला। इस प्रतियोगिता में भी बाहुबली जीत गए।',
  'bahubali_p13_title': 'पृष्ठ 13',
  'bahubali_p13_text':
      'अंतिम प्रतियोगिता मल्लयुद्ध थी। दोनों भाइयों ने अपनी पूरी शक्ति से मुकाबला किया। अंत में बाहुबली ने भरत को जमीन से ऊपर उठा लिया। सभी लोग चिंता से देख रहे थे कि आगे क्या होगा।',
  'bahubali_p14_title': 'पृष्ठ 14',
  'bahubali_p14_text':
      'उसी क्षण बाहुबली के मन में एक प्रश्न उठा: "मैं क्या कर रहा हूँ?" उन्हें समझ आया कि राज्य और सत्ता के लिए वे अपने ही बड़े भाई को चोट पहुँचाने वाले थे। उन्हें याद आया कि उनके पिता ने इतना विशाल साम्राज्य स्वयं त्याग दिया था। बाहुबली ने धीरे से भरत को वापस जमीन पर उतार दिया।',
  'bahubali_p15_title': 'पृष्ठ 15',
  'bahubali_p15_text':
      'अपनी हार से भरत बहुत क्रोधित हो गए। उन्होंने चक्ररत्न को बाहुबली की ओर भेजा। लेकिन चक्र ने बाहुबली को कोई नुकसान नहीं पहुँचाया। वह उनके चारों ओर घूमकर वापस लौट आया।',
  'bahubali_p16_title': 'पृष्ठ 16',
  'bahubali_p16_text':
      'इस घटना ने भरत का मन बदल दिया। उन्हें समझ आया कि क्रोध और अहंकार उन्हें कितनी दूर ले आए थे। वे बाहुबली के पास गए और क्षमा माँगी। दोनों भाइयों के बीच का विवाद समाप्त हो गया।',
  'bahubali_p17_title': 'पृष्ठ 17',
  'bahubali_p17_text':
      'लेकिन बाहुबली के मन में भी एक बड़ा परिवर्तन हो चुका था। अब उन्हें न राज्य चाहिए था, न सत्ता। उन्होंने अपना धन और राजपद त्यागकर आत्मसाधना करने का निश्चय किया। जो बाहुबली कभी महान योद्धा थे, अब शांत साधक बन गए।',
  'bahubali_p18_title': 'पृष्ठ 18',
  'bahubali_p18_text':
      'बाहुबली कायोत्सर्ग ध्यान में बिल्कुल स्थिर खड़े रहे। दिन और महीने बीतते गए, लेकिन उन्होंने अपना ध्यान नहीं छोड़ा। उनके पैरों के चारों ओर लताएँ उग आईं। उनके चरणों के पास मिट्टी के टीले भी बन गए।',
  'bahubali_p19_title': 'पृष्ठ 19',
  'bahubali_p19_text':
      'बाहुबली ने बहुत कुछ त्याग दिया था, फिर भी उनके मन में अहंकार की एक छोटी-सी भावना बाकी थी। वे अपने उन छोटे भाइयों को प्रणाम करने में झिझक रहे थे जिन्होंने उनसे पहले दीक्षा ली थी। उम्र में बाहुबली बड़े थे, लेकिन साधना के मार्ग पर उनके भाई उनसे पहले चले थे। यही सूक्ष्म अहंकार उनकी आत्मसाधना में बाधा बन गया।',
  'bahubali_p20_title': 'पृष्ठ 20',
  'bahubali_p20_text':
      'ऋषभदेव ने यह समझ लिया और ब्राह्मी तथा सुंदरी को बाहुबली के पास भेजा। उन्होंने अपने भाई को प्रेम से देखकर कहा, "भैया, हाथी से नीचे उतरिए।" बाहुबली आश्चर्यचकित हो गए। उन्होंने सोचा, "मैं तो किसी हाथी पर बैठा ही नहीं हूँ!"',
  'bahubali_p21_title': 'पृष्ठ 21',
  'bahubali_p21_text':
      'कुछ समय बाद बाहुबली को उनकी बात का सही अर्थ समझ आया। जिस "हाथी" की बात वे कर रही थीं, वह उनके अहंकार का प्रतीक था। राज्य त्यागने के बाद भी उनके भीतर "मैं बड़ा हूँ" की भावना बची हुई थी। यह समझते ही उनका अहंकार मिट गया।',
  'bahubali_p22_title': 'पृष्ठ 22',
  'bahubali_p22_text':
      'अब बाहुबली विनम्रता से सभी को प्रणाम करने के लिए तैयार थे। वे स्वयं को किसी से बड़ा नहीं मानते थे। उनके मन का अंतिम बंधन भी दूर हो गया। बाहुबली को केवलज्ञान प्राप्त हुआ।',
  'bahubali_p23_title': 'पृष्ठ 23',
  'bahubali_p23_text':
      'बहुत समय बाद भरत के जीवन में भी एक परिवर्तन आया। एक दिन उनकी उँगली से अंगूठी उतर गई। बिना आभूषण वाले अपने हाथ को देखकर उन्हें समझ आया कि शरीर की सुंदरता भी हमेशा नहीं रहती। उन्होंने जीवन की अनित्यता को गहराई से समझा।',
  'bahubali_p24_title': 'पृष्ठ 24',
  'bahubali_p24_text':
      'जो भरत कभी पूरी दुनिया को जीतना चाहते थे, अब वे अपने भीतर के सत्य को जानना चाहते थे। उन्होंने भी सांसारिक जीवन त्याग दिया और आत्मसाधना के मार्ग पर चल पड़े। अंत में भरत ने मोक्ष प्राप्त किया।\n\nसच्ची महानता स्वयं पर विजय पाने और विनम्रता से जीने में है।',
};

const Map<String, String> bahubaliKannada = {
  'bahubali_p1_title': 'ಪುಟ 1',
  'bahubali_p1_text':
      'ಬಹಳ ಹಿಂದಿನ ಕಾಲದಲ್ಲಿ ಅಯೋಧ್ಯೆಯಲ್ಲಿ ಋಷಭದೇವರು ರಾಜರಾಗಿದ್ದರು. ಅವರನ್ನು ಆದಿನಾಥ ಎಂದೂ ಕರೆಯುತ್ತಾರೆ. ಜೈನ ಪರಂಪರೆಯಲ್ಲಿ ಅವರು ಈ ಕಾಲಚಕ್ರದ ಮೊದಲ ತೀರ್ಥಂಕರರು. ಅವರು ಜನರಿಗೆ ಉತ್ತಮವಾಗಿ ಬದುಕಲು ಬೇಕಾದ ಅನೇಕ ಕಲೆಗಳು ಮತ್ತು ಕೌಶಲ್ಯಗಳನ್ನು ಕಲಿಸಿದರು.',
  'bahubali_p2_title': 'ಪುಟ 2',
  'bahubali_p2_text':
      'ಋಷಭದೇವರಿಗೆ ಅನೇಕ ಮಕ್ಕಳು ಇದ್ದರು. ಅವರ ಪುತ್ರರಲ್ಲಿ ಭರತ ಮತ್ತು ಬಾಹುಬಲಿ ಪ್ರಮುಖರು; ಬ್ರಾಹ್ಮಿ ಮತ್ತು ಸುಂದರಿ ಅವರ ಪುತ್ರಿಯರು. ಭರತನು ಧೈರ್ಯಶಾಲಿ ಮತ್ತು ಸಮರ್ಥ ರಾಜನಾಗಿದ್ದನು. ಬಾಹುಬಲಿ ಎತ್ತರವಾದ, ಬಲಿಷ್ಠ ಮತ್ತು ಸುಂದರ ಯುವರಾಜನಾಗಿದ್ದನು.',
  'bahubali_p3_title': 'ಪುಟ 3',
  'bahubali_p3_text':
      'ಒಂದು ದಿನ ಋಷಭದೇವರ ರಾಜಸಭೆಯಲ್ಲಿ ಭವ್ಯವಾದ ನೃತ್ಯ ನಡೆಯುತ್ತಿತ್ತು. ಸೌಧರ್ಮ ಇಂದ್ರನು ಈ ವಿಶೇಷ ಪ್ರದರ್ಶನವನ್ನು ಏರ್ಪಡಿಸಿದ್ದನು. ನೀಲಾಂಜನಾ ಎಂಬ ಸುಂದರ ನರ್ತಕಿ ಮನಮೋಹಕವಾಗಿ ನೃತ್ಯ ಮಾಡುತ್ತಿದ್ದಳು. ಎಲ್ಲರೂ ಅವಳ ನೃತ್ಯವನ್ನು ಸಂತೋಷದಿಂದ ನೋಡುತ್ತಿದ್ದರು.',
  'bahubali_p4_title': 'ಪುಟ 4',
  'bahubali_p4_text':
      'ನೃತ್ಯದ ಮಧ್ಯದಲ್ಲೇ ನೀಲಾಂಜನಾಳ ಆಯುಷ್ಯ ಮುಗಿಯಿತು. ಅವಳು ಕ್ಷಣದಲ್ಲೇ ಅಲ್ಲಿಂದ ಅಂತರ್ಧಾನವಾದಳು. ಪ್ರದರ್ಶನ ನಿಲ್ಲಬಾರದೆಂದು ಸೌಧರ್ಮ ಇಂದ್ರನು ಅವಳಂತೆಯೇ ಕಾಣುವ ಮತ್ತೊಬ್ಬ ನರ್ತಕಿಯನ್ನು ಸೃಷ್ಟಿಸಿದನು. ಸಭೆಯಲ್ಲಿದ್ದ ಬಹುತೇಕ ಜನರಿಗೆ ಈ ಬದಲಾವಣೆ ಗೊತ್ತಾಗಲಿಲ್ಲ.',
  'bahubali_p5_title': 'ಪುಟ 5',
  'bahubali_p5_text':
      'ಆದರೆ ಋಷಭದೇವರು ನಡೆದದ್ದನ್ನು ಅರಿತುಕೊಂಡರು. "ಯೌವನ, ಸೌಂದರ್ಯ, ಸಂಪತ್ತು ಮತ್ತು ಅಧಿಕಾರ ಯಾವುದೂ ಶಾಶ್ವತವಲ್ಲ" ಎಂಬ ಸತ್ಯ ಅವರ ಮನಸ್ಸಿಗೆ ತಟ್ಟಿತು. ಬದುಕಿನಲ್ಲಿ ಎಲ್ಲವೂ ಒಂದು ದಿನ ಬದಲಾಗುತ್ತದೆ ಎಂಬ ಅರಿವು ಮೂಡಿತು. ಅವರ ಮನಸ್ಸಿನಲ್ಲಿ ಗಾಢವಾದ ವೈರಾಗ್ಯ ಹುಟ್ಟಿತು.',
  'bahubali_p6_title': 'ಪುಟ 6',
  'bahubali_p6_text':
      'ಋಷಭದೇವರು ರಾಜಜೀವನವನ್ನು ತ್ಯಜಿಸಲು ನಿರ್ಧರಿಸಿದರು. ತಮ್ಮ ರಾಜ್ಯವನ್ನು ಪುತ್ರರಿಗೆ ಹಂಚಿಕೊಟ್ಟರು. ಭರತನಿಗೆ ಅಯೋಧ್ಯೆಯ ರಾಜ್ಯ ದೊರೆಯಿತು; ಬಾಹುಬಲಿಗೆ ಪೋದನಪುರದ ರಾಜ್ಯ ದೊರೆಯಿತು. ನಂತರ ಋಷಭದೇವರು ಮುನಿಯಾಗಿ ಆತ್ಮಸಾಧನೆಯ ಮಾರ್ಗವನ್ನು ಹಿಡಿದರು.',
  'bahubali_p7_title': 'ಪುಟ 7',
  'bahubali_p7_text':
      'ಕಾಲ ಕಳೆದಂತೆ ಭರತನು ಬಹಳ ಶಕ್ತಿಶಾಲಿ ರಾಜನಾದನು. ಒಂದು ದಿನ ಅವನ ಶಸ್ತ್ರಾಗಾರದಲ್ಲಿ ದೈವಿಕವಾದ ಚಕ್ರರತ್ನ ಕಾಣಿಸಿಕೊಂಡಿತು. ಅದು ಅವನು ಚಕ್ರವರ್ತಿಯಾಗುವ ಸೂಚನೆ ಎಂದು ತಿಳಿಯಲಾಯಿತು. ಭರತನು ತನ್ನ ವಿಜಯಯಾತ್ರೆಯನ್ನು ಆರಂಭಿಸಿದನು.',
  'bahubali_p8_title': 'ಪುಟ 8',
  'bahubali_p8_text':
      'ಭರತನು ಅನೇಕ ರಾಜ್ಯಗಳನ್ನು ಜಯಿಸಿ ಅಯೋಧ್ಯೆಗೆ ಹಿಂದಿರುಗಿದನು. ಆದರೆ ಚಕ್ರರತ್ನವು ನಗರದೊಳಗೆ ಪ್ರವೇಶಿಸುವ ಮೊದಲು ನಿಂತುಹೋಯಿತು. ಅವನ ಮಂತ್ರಿಗಳು, "ನಿಮ್ಮ ವಿಜಯ ಇನ್ನೂ ಪೂರ್ಣವಾಗಿಲ್ಲ" ಎಂದು ಹೇಳಿದರು. ಭರತನ ಕೆಲವು ಸಹೋದರರು ಇನ್ನೂ ಅವನ ಅಧಿಪತ್ಯವನ್ನು ಒಪ್ಪಿಕೊಂಡಿರಲಿಲ್ಲ.',
  'bahubali_p9_title': 'ಪುಟ 9',
  'bahubali_p9_text':
      'ಭರತನು ತನ್ನ ಸಹೋದರರಿಗೆ ಸಂದೇಶ ಕಳುಹಿಸಿದನು. ಹಲವರು ರಾಜ್ಯಕ್ಕಾಗಿ ತಮ್ಮ ಸಹೋದರನೊಂದಿಗೆ ಹೋರಾಡುವುದಕ್ಕಿಂತ ಎಲ್ಲವನ್ನೂ ತ್ಯಜಿಸುವುದೇ ಉತ್ತಮ ಎಂದು ನಿರ್ಧರಿಸಿದರು. ಅವರು ತಮ್ಮ ರಾಜ್ಯಗಳನ್ನು ಬಿಟ್ಟು ಋಷಭದೇವರ ಆಧ್ಯಾತ್ಮಿಕ ಮಾರ್ಗವನ್ನು ಹಿಡಿದರು. ಆದರೆ ಬಾಹುಬಲಿ ಮಾತ್ರ ಬಲವಂತವಾಗಿ ತಲೆಬಾಗಲು ಒಪ್ಪಲಿಲ್ಲ.',
  'bahubali_p10_title': 'ಪುಟ 10',
  'bahubali_p10_text':
      'ಭರತ ಮತ್ತು ಬಾಹುಬಲಿಯ ಸೇನೆಗಳು ಯುದ್ಧಕ್ಕೆ ಸಿದ್ಧವಾಗಿ ಎದುರು ನಿಂತವು. ಸಾವಿರಾರು ಜನರ ಜೀವಕ್ಕೆ ಅಪಾಯ ಉಂಟಾಗಬಹುದೆಂದು ಹಿರಿಯರು ಚಿಂತಿಸಿದರು. "ಇಬ್ಬರು ಸಹೋದರರ ನಡುವಿನ ಸಮಸ್ಯೆಗೆ ಅನೇಕ ಜನರು ಯಾಕೆ ಬಲಿಯಾಗಬೇಕು?" ಎಂದು ಅವರು ಯೋಚಿಸಿದರು. ಆದ್ದರಿಂದ ಯುದ್ಧದ ಬದಲು ಸಹೋದರರೇ ಸ್ಪರ್ಧೆಗಳ ಮೂಲಕ ತೀರ್ಮಾನಿಸಲಿ ಎಂದು ಸಲಹೆ ನೀಡಿದರು.',
  'bahubali_p11_title': 'ಪುಟ 11',
  'bahubali_p11_text':
      'ಮೊದಲನೆಯದು ದೃಷ್ಟಿಯುದ್ಧ. ಭರತ ಮತ್ತು ಬಾಹುಬಲಿ ಒಬ್ಬರ ಕಣ್ಣನ್ನು ಮತ್ತೊಬ್ಬರು ನೋಡುತ್ತಾ ನಿಂತರು. ಬಾಹುಬಲಿ ಹೆಚ್ಚು ಎತ್ತರವಾಗಿದ್ದನು ಮತ್ತು ದೃಢವಾಗಿ ನಿಂತಿದ್ದನು. ಕೊನೆಯಲ್ಲಿ ಬಾಹುಬಲಿಯೇ ಗೆದ್ದನು.',
  'bahubali_p12_title': 'ಪುಟ 12',
  'bahubali_p12_text':
      'ನಂತರ ಜಲಯುದ್ಧ ನಡೆಯಿತು. ಇಬ್ಬರೂ ನೀರಿನಲ್ಲಿ ನಿಂತು ಒಬ್ಬರ ಮೇಲೆ ಮತ್ತೊಬ್ಬರು ನೀರನ್ನು ಎರಚಿದರು. ಬಾಹುಬಲಿ ಎತ್ತರವಾಗಿದ್ದರಿಂದ ಅವನಿಗೆ ಅನುಕೂಲವಾಯಿತು. ಈ ಸ್ಪರ್ಧೆಯಲ್ಲಿಯೂ ಬಾಹುಬಲಿಯೇ ಜಯಿಸಿದನು.',
  'bahubali_p13_title': 'ಪುಟ 13',
  'bahubali_p13_text':
      'ಕೊನೆಯದು ಮಲ್ಲಯುದ್ಧವಾಗಿತ್ತು. ಇಬ್ಬರು ಸಹೋದರರೂ ತಮ್ಮ ಸಂಪೂರ್ಣ ಶಕ್ತಿಯಿಂದ ಸೆಣಸಾಡಿದರು. ಕೊನೆಗೆ ಬಾಹುಬಲಿ ಭರತನನ್ನು ನೆಲದಿಂದ ಮೇಲಕ್ಕೆ ಎತ್ತಿದನು. ಎಲ್ಲರೂ ಮುಂದೇನಾಗಬಹುದು ಎಂದು ಆತಂಕದಿಂದ ನೋಡುತ್ತಿದ್ದರು.',
  'bahubali_p14_title': 'ಪುಟ 14',
  'bahubali_p14_text':
      'ಆ ಕ್ಷಣದಲ್ಲಿ ಬಾಹುಬಲಿಯ ಮನಸ್ಸಿನಲ್ಲಿ ಒಂದು ಪ್ರಶ್ನೆ ಮೂಡಿತು: "ನಾನು ಏನು ಮಾಡುತ್ತಿದ್ದೇನೆ?" ರಾಜ್ಯ ಮತ್ತು ಅಧಿಕಾರಕ್ಕಾಗಿ ತನ್ನದೇ ಅಣ್ಣನಿಗೆ ನೋವು ಕೊಡಲು ಹೊರಟಿದ್ದೇನೆ ಎಂಬುದು ಅವನಿಗೆ ಅರಿವಾಯಿತು. ತನ್ನ ತಂದೆ ಇಂತಹ ಮಹಾ ಸಾಮ್ರಾಜ್ಯವನ್ನೇ ತ್ಯಜಿಸಿದ್ದನ್ನು ಅವನು ನೆನಪಿಸಿಕೊಂಡನು. ಬಾಹುಬಲಿ ನಿಧಾನವಾಗಿ ಭರತನನ್ನು ನೆಲಕ್ಕೆ ಇಳಿಸಿದನು.',
  'bahubali_p15_title': 'ಪುಟ 15',
  'bahubali_p15_text':
      'ಸೋಲಿನಿಂದ ಭರತನಿಗೆ ತುಂಬಾ ಕೋಪವಾಯಿತು. ಅವನು ತನ್ನ ಚಕ್ರರತ್ನವನ್ನು ಬಾಹುಬಲಿಯ ಕಡೆಗೆ ಕಳುಹಿಸಿದನು. ಆದರೆ ಚಕ್ರವು ಬಾಹುಬಲಿಗೆ ಯಾವುದೇ ಹಾನಿ ಮಾಡಲಿಲ್ಲ. ಅದು ಅವನ ಸುತ್ತ ತಿರುಗಿ ಹಿಂದಿರುಗಿತು.',
  'bahubali_p16_title': 'ಪುಟ 16',
  'bahubali_p16_text':
      'ಈ ಘಟನೆ ಭರತನ ಮನಸ್ಸನ್ನೇ ಬದಲಿಸಿತು. ಕೋಪ ಮತ್ತು ಅಹಂಕಾರ ತನ್ನನ್ನು ಎಷ್ಟು ದೂರ ಕರೆದೊಯ್ದಿವೆ ಎಂಬುದು ಅವನಿಗೆ ಅರ್ಥವಾಯಿತು. ಅವನು ಬಾಹುಬಲಿಯ ಬಳಿಗೆ ಹೋಗಿ ಕ್ಷಮೆ ಕೇಳಿದನು. ಇಬ್ಬರು ಸಹೋದರರ ನಡುವಿನ ವೈಮನಸ್ಸು ಕೊನೆಗೊಂಡಿತು.',
  'bahubali_p17_title': 'ಪುಟ 17',
  'bahubali_p17_text':
      'ಆದರೆ ಬಾಹುಬಲಿಯ ಮನಸ್ಸಿನಲ್ಲಿ ಇನ್ನೊಂದು ದೊಡ್ಡ ಬದಲಾವಣೆ ಆಗಿತ್ತು. ಅವನಿಗೆ ಈಗ ರಾಜ್ಯವೂ ಬೇಡ, ಅಧಿಕಾರವೂ ಬೇಡವೆನಿಸಿತು. ತನ್ನ ಸಂಪತ್ತು ಮತ್ತು ರಾಜಪದವಿಯನ್ನು ತ್ಯಜಿಸಿ ಆತ್ಮಸಾಧನೆ ಮಾಡಲು ನಿರ್ಧರಿಸಿದನು. ಒಮ್ಮೆ ಮಹಾಯೋಧನಾಗಿದ್ದ ಬಾಹುಬಲಿ ಈಗ ಶಾಂತ ಸಾಧಕನಾದನು.',
  'bahubali_p18_title': 'ಪುಟ 18',
  'bahubali_p18_text':
      'ಬಾಹುಬಲಿ ಕಾಯೋತ್ಸರ್ಗ ಧ್ಯಾನದಲ್ಲಿ ಅಚಲವಾಗಿ ನಿಂತನು. ದಿನಗಳು ಮತ್ತು ತಿಂಗಳುಗಳು ಕಳೆದರೂ ಅವನು ತನ್ನ ಧ್ಯಾನವನ್ನು ಬಿಡಲಿಲ್ಲ. ಅವನ ಕಾಲುಗಳ ಸುತ್ತ ಬಳ್ಳಿಗಳು ಬೆಳೆದವು. ಪಾದಗಳ ಹತ್ತಿರ ಹುತ್ತಗಳೂ ನಿರ್ಮಾಣವಾದವು.',
  'bahubali_p19_title': 'ಪುಟ 19',
  'bahubali_p19_text':
      'ಬಾಹುಬಲಿ ಬಹಳವನ್ನು ತ್ಯಜಿಸಿದ್ದರೂ, ಅವನ ಮನಸ್ಸಿನಲ್ಲಿ ಒಂದು ಸಣ್ಣ ಅಹಂಕಾರ ಇನ್ನೂ ಉಳಿದಿತ್ತು. ತನ್ನಿಗಿಂತ ಮೊದಲು ದೀಕ್ಷೆ ಪಡೆದ ಕಿರಿಯ ಸಹೋದರರಿಗೆ ನಮಸ್ಕರಿಸಬೇಕೆಂಬ ವಿಚಾರ ಅವನ ಮನಸ್ಸನ್ನು ತಡೆಯುತ್ತಿತ್ತು. ವಯಸ್ಸಿನಲ್ಲಿ ತಾನು ಹಿರಿಯನಾದರೂ, ಸಾಧನೆಯ ಮಾರ್ಗದಲ್ಲಿ ಅವರು ಮೊದಲು ಬಂದಿದ್ದರು. ಈ ಸೂಕ್ಷ್ಮ ಅಹಂಕಾರವೇ ಅವನ ಆತ್ಮಸಾಧನೆಗೆ ಅಡ್ಡಿಯಾಗಿತ್ತು.',
  'bahubali_p20_title': 'ಪುಟ 20',
  'bahubali_p20_text':
      'ಋಷಭದೇವರು ಇದನ್ನು ಅರಿತು ಬ್ರಾಹ್ಮಿ ಮತ್ತು ಸುಂದರಿಯನ್ನು ಬಾಹುಬಲಿಯ ಬಳಿಗೆ ಕಳುಹಿಸಿದರು. ಅವರು ಅಣ್ಣನನ್ನು ನೋಡಿ ಪ್ರೀತಿಯಿಂದ, "ಅಣ್ಣಾ, ಆನೆಯ ಮೇಲಿನಿಂದ ಕೆಳಗಿಳಿ" ಎಂದು ಹೇಳಿದರು. ಬಾಹುಬಲಿ ಆಶ್ಚರ್ಯಪಟ್ಟನು. "ನಾನು ಯಾವ ಆನೆಯ ಮೇಲೂ ಇಲ್ಲವಲ್ಲ!" ಎಂದು ಅವನು ಯೋಚಿಸಿದನು.',
  'bahubali_p21_title': 'ಪುಟ 21',
  'bahubali_p21_text':
      'ಸ್ವಲ್ಪ ಹೊತ್ತಿನ ನಂತರ ಆ ಮಾತಿನ ನಿಜವಾದ ಅರ್ಥ ಅವನಿಗೆ ತಿಳಿಯಿತು. ಅವರು ಹೇಳಿದ "ಆನೆ" ಅವನ ಅಹಂಕಾರದ ಸಂಕೇತವಾಗಿತ್ತು. ರಾಜ್ಯವನ್ನು ಬಿಟ್ಟಿದ್ದರೂ "ನಾನು ದೊಡ್ಡವನು" ಎಂಬ ಭಾವನೆ ಇನ್ನೂ ಉಳಿದಿತ್ತು. ಅದನ್ನು ಅರಿತ ಕ್ಷಣದಲ್ಲೇ ಬಾಹುಬಲಿಯ ಅಹಂಕಾರ ಕರಗಿಹೋಯಿತು.',
  'bahubali_p22_title': 'ಪುಟ 22',
  'bahubali_p22_text':
      'ಬಾಹುಬಲಿ ಎಲ್ಲರಿಗೂ ವಿನಯದಿಂದ ನಮಸ್ಕರಿಸಲು ಸಿದ್ಧನಾದನು. ತನ್ನನ್ನು ಯಾರಿಗಿಂತಲೂ ದೊಡ್ಡವನು ಎಂದು ಅವನು ಭಾವಿಸಲಿಲ್ಲ. ಮನಸ್ಸಿನ ಕೊನೆಯ ಬಂಧನವೂ ದೂರವಾಯಿತು. ಬಾಹುಬಲಿಗೆ ಕೇವಲಜ್ಞಾನ ದೊರೆಯಿತು.',
  'bahubali_p23_title': 'ಪುಟ 23',
  'bahubali_p23_text':
      'ಬಹಳ ಕಾಲದ ನಂತರ ಭರತನ ಜೀವನದಲ್ಲಿಯೂ ಒಂದು ಬದಲಾವಣೆ ಬಂತು. ಒಂದು ದಿನ ಅವನ ಬೆರಳಿನ ಉಂಗುರ ಜಾರಿಬಿತ್ತು. ಆಭರಣವಿಲ್ಲದ ತನ್ನ ಕೈಯನ್ನು ನೋಡಿದಾಗ ದೇಹದ ಸೌಂದರ್ಯವೂ ಶಾಶ್ವತವಲ್ಲ ಎಂಬುದು ಅವನಿಗೆ ತಿಳಿಯಿತು. ಅವನು ಜೀವನದ ಅನಿತ್ಯತೆಯನ್ನು ಆಳವಾಗಿ ಅರಿತುಕೊಂಡನು.',
  'bahubali_p24_title': 'ಪುಟ 24',
  'bahubali_p24_text':
      'ಒಮ್ಮೆ ಇಡೀ ಜಗತ್ತನ್ನು ಗೆಲ್ಲಬೇಕೆಂದಿದ್ದ ಭರತನು ಈಗ ತನ್ನೊಳಗಿನ ಸತ್ಯವನ್ನು ಅರಿಯಲು ಬಯಸಿದನು. ಅವನು ಕೂಡ ಲೋಕಜೀವನವನ್ನು ತ್ಯಜಿಸಿ ಆತ್ಮಸಾಧನೆಯ ಮಾರ್ಗವನ್ನು ಹಿಡಿದನು. ಭರತನು ಕೊನೆಗೆ ಮೋಕ್ಷವನ್ನು ಸಾಧಿಸಿದನು.\n\nನಿಜವಾದ ಮಹತ್ವವು ತನ್ನನ್ನೇ ಜಯಿಸುವುದರಲ್ಲಿ ಮತ್ತು ವಿನಯದಿಂದ ಬದುಕುವುದರಲ್ಲಿ ಇದೆ.',
};

Map<String, String> bahubaliTextFor(String code) => switch (code) {
  'hi' => bahubaliHindi,
  'kn' => bahubaliKannada,
  _ => bahubaliEnglish,
};

String _bahubaliLocalized(String key) {
  final strings = bahubaliTextFor(Get.locale?.languageCode ?? 'en');
  return strings[key] ?? bahubaliEnglish[key] ?? key;
}

/// Emotional shape of each scene, read off the prose rather than guessed, so
/// the reader's per-page wash and motif track what is actually happening:
/// the court and the conquest are majestic, the contests are tense, the
/// meditation is still, and every turn where Bahubali sees through his own
/// pride is an epiphany.
const Map<int, SceneMood> _bahubaliMoods = {
  1: SceneMood.majestic, // Rishabhadeva, first Tirthankara of Ayodhya
  2: SceneMood.majestic, // the royal children introduced
  3: SceneMood.joyful, // Neelanjana's dance delights the court
  4: SceneMood.tense, // her lifespan ends mid-dance
  5: SceneMood.epiphany, // Rishabhadeva sees impermanence
  6: SceneMood.stillness, // he divides the kingdom and takes the monk's path
  7: SceneMood.majestic, // the Chakraratna appears; conquest begins
  8: SceneMood.tense, // the chakra halts — the victory is incomplete
  9: SceneMood.tense, // Bahubali refuses to bow under force
  10: SceneMood.tense, // two armies face each other
  11: SceneMood.tense, // the staring contest
  12: SceneMood.playful, // the water contest
  13: SceneMood.tense, // the wrestling; Bharata lifted off the ground
  14: SceneMood.epiphany, // "What am I doing?" — Bharata set down gently
  15: SceneMood.tense, // the Chakraratna hurled, circling and returning
  16: SceneMood.stillness, // Bharata asks forgiveness; the conflict ends
  17: SceneMood.stillness, // the warrior becomes a seeker
  18: SceneMood.stillness, // Kayotsarga, vines and anthills
  19: SceneMood.tense, // the last trace of pride blocks the way
  20: SceneMood.playful, // "Brother, come down from the elephant"
  21: SceneMood.epiphany, // the meaning lands; pride melts
  22: SceneMood.epiphany, // he bows to all and attains Kevala Jnana
  23: SceneMood.epiphany, // the slipped ring teaches Bharata impermanence
  24: SceneMood.joyful, // Bharata attains Moksha; the moral closes the story
};

StoryPage _bahubaliPage(int number) {
  final illustrated = bahubaliIllustratedPages.contains(number);
  return StoryPage(
    imagePath: illustrated
        ? '$bahubaliProseArtFolder/page_${number.toString().padLeft(2, '0')}.jpg'
        : '',
    title: _bahubaliLocalized('bahubali_p${number}_title'),
    text: _bahubaliLocalized('bahubali_p${number}_text'),
    sceneDescription: _bahubaliLocalized('bahubali_p${number}_title'),
    mood: _bahubaliMoods[number] ?? SceneMood.majestic,
    layoutType: illustrated
        ? StoryPageLayout.illustrated
        : StoryPageLayout.textOnly,
  );
}

/// The complete Bahubali prose story, resolved for the active app language.
List<StoryPage> bahubaliProsePages() => [
  for (final number in const [
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
    11,
    12,
    13,
    14,
    15,
    16,
    17,
    18,
    19,
    20,
    21,
    22,
    23,
    24,
  ])
    _bahubaliPage(number),
];
