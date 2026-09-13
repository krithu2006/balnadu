import 'package:get/get.dart';

import '../models/story_page.dart';

const String shravanabelagolaProseArtFolder =
    'assets/images/stories/shravanabelagola';
const Set<int> shravanabelagolaIllustratedPages = {4, 5, 7, 9, 12, 13};

const Map<String, String> shravanabelagolaEnglish = {
  'shravanabelagola_p1_title': 'Page 1',
  'shravanabelagola_p1_text':
      'The story of Bahubali continued to be told with devotion for generations. Many years later, the story takes us to tenth-century Karnataka. At that time, kings of the Western Ganga dynasty ruled important parts of the region. During the reign of King Rachamalla IV, there lived a powerful general and minister named Chavundaraya.',
  'shravanabelagola_p2_title': 'Page 2',
  'shravanabelagola_p2_text':
      'Chavundaraya was a devoted follower of Jain Dharma. He also received guidance from Acharya Nemichandra Siddhanta Chakravarti. Chavundaraya\'s mother, Kalaladevi, had deep devotion toward Bahubali. Her great wish was to have darshan of Bahubali.',
  'shravanabelagola_p3_title': 'Page 3',
  'shravanabelagola_p3_text':
      'To fulfil his mother\'s wish, Chavundaraya set out on a journey. Their journey finally brought them to Shravanabelagola. Two great hills, Chandragiri and Vindhyagiri, rose there. The place was already sacred in Jain tradition.',
  'shravanabelagola_p4_title': 'Page 4',
  'shravanabelagola_p4_text':
      'One night, Chavundaraya had a special dream. In the dream, Yakshini Padmavati Devi appeared before him. He received a sign that a great image of Bahubali would emerge at Shravanabelagola itself. Chavundaraya\'s attention turned toward the huge rock of Vindhyagiri.',
  'shravanabelagola_p5_title': 'Page 5',
  'shravanabelagola_p5_text':
      'With his teachers\' blessings, Chavundaraya climbed Chandragiri. From there, he shot a golden arrow toward Vindhyagiri. The arrow struck the great rock. Chavundaraya felt as though the magnificent form of Bahubali was hidden within the stone.',
  'shravanabelagola_p6_title': 'Page 6',
  'shravanabelagola_p6_text':
      'Skilled sculptors began carving the enormous rock. Slowly, Bahubali\'s peaceful face, broad shoulders, and tall form appeared. Vines were carved around his legs. They reminded people of Bahubali\'s long meditation.',
  'shravanabelagola_p7_title': 'Page 7',
  'shravanabelagola_p7_text':
      'The image had no crown and no jewellery. It was not a statue made to show the glory of a king. It showed the peaceful Bahubali who had given up everything and conquered his own pride. Around 981 CE, this great monolithic statue was completed.',
  'shravanabelagola_p8_title': 'Page 8',
  'shravanabelagola_p8_text':
      'This statue of Gommateshwara Bahubali stands about 57 feet tall. The peaceful figure on Vindhyagiri drew everyone\'s attention. Chavundaraya and Kalaladevi were filled with joy. Bahubali\'s story now seemed to live in stone.',
  'shravanabelagola_p9_title': 'Page 9',
  'shravanabelagola_p9_text':
      'After the statue was completed, Chavundaraya arranged a grand abhisheka. Large vessels filled with milk were brought to the hill. Milk was poured over Bahubali\'s head from high above. But it did not reach the feet of the statue.',
  'shravanabelagola_p10_title': 'Page 10',
  'shravanabelagola_p10_text':
      'More milk was brought. Again and again they performed the abhisheka, but the result remained the same. No matter how much milk they poured, it did not flow down to the feet. Chavundaraya did not know what to do.',
  'shravanabelagola_p11_title': 'Page 11',
  'shravanabelagola_p11_text':
      'Then an elderly woman named Gullakayajji arrived. She had no large vessels—only a small container with a little milk. With humility and true devotion, she offered the milk to Bahubali. Everyone watched in wonder.',
  'shravanabelagola_p12_title': 'Page 12',
  'shravanabelagola_p12_text':
      'The little milk poured by Gullakayajji began to flow down from Bahubali\'s head. It travelled over the statue and finally reached the feet. Everyone there watched the sight in amazement. Chavundaraya slowly began to understand its meaning.',
  'shravanabelagola_p13_title': 'Page 13',
  'shravanabelagola_p13_text':
      'Chavundaraya realized that pride had begun to grow in his heart because of his great achievement. Gullakayajji had brought very little milk, but her devotion was pure. He learned that the value of an offering does not lie in how much is given, but in the humility and devotion behind it. Chavundaraya bowed humbly before Bahubali.',
  'shravanabelagola_p14_title': 'Page 14',
  'shravanabelagola_p14_text':
      'Even today, Gommateshwara Bahubali stands peacefully on Vindhyagiri at Shravanabelagola. The vines around his legs remind us of his long meditation. His simple form without ornaments carries the message of renunciation. His calm face tells of the great victory of conquering one\'s own mind.',
  'shravanabelagola_p15_title': 'Page 15',
  'shravanabelagola_p15_text':
      'The tradition of Mahamastakabhisheka continues at Shravanabelagola even today. This great festival is usually celebrated about once every twelve years. Devotees perform abhisheka to Gommateshwara with different sacred substances. New generations are reminded again of Bahubali\'s message from long ago.',
  'shravanabelagola_p16_title': 'Page 16',
  'shravanabelagola_p16_text':
      'The story of Gullakayajji\'s milk teaches us an important lesson. The greatness of an offering is not in its size, but in the humility and pure devotion behind it. Chavundaraya\'s realization and Gullakayajji\'s humility still live on through the Gommateshwara statue at Shravanabelagola.\n\nTrue greatness lies in living with humility.',
};

const Map<String, String> shravanabelagolaHindi = {
  'shravanabelagola_p1_title': 'पृष्ठ 1',
  'shravanabelagola_p1_text':
      'बाहुबली की कथा पीढ़ियों तक श्रद्धा से सुनाई जाती रही। बहुत समय बाद यह कथा हमें दसवीं शताब्दी के कर्नाटक में ले जाती है। उस समय पश्चिमी गंग वंश के राजा इस क्षेत्र के महत्वपूर्ण भागों पर शासन करते थे। राजा राचमल्ल चतुर्थ के समय चामुंडराय नाम के एक शक्तिशाली सेनापति और मंत्री थे।',
  'shravanabelagola_p2_title': 'पृष्ठ 2',
  'shravanabelagola_p2_text':
      'चामुंडराय जैन धर्म के श्रद्धालु थे। उन्हें आचार्य नेमिचंद्र सिद्धांत चक्रवर्ती का मार्गदर्शन भी प्राप्त था। चामुंडराय की माता काललादेवी की बाहुबली के प्रति गहरी भक्ति थी। बाहुबली के दर्शन करना उनकी बड़ी इच्छा थी।',
  'shravanabelagola_p3_title': 'पृष्ठ 3',
  'shravanabelagola_p3_text':
      'अपनी माता की इच्छा पूरी करने के लिए चामुंडराय यात्रा पर निकले। उनकी यात्रा अंततः श्रवणबेलगोला पहुँची। वहाँ चंद्रगिरि और विंध्यगिरि नाम की दो बड़ी पहाड़ियाँ थीं। यह स्थान पहले से ही जैन परंपरा में पवित्र माना जाता था।',
  'shravanabelagola_p4_title': 'पृष्ठ 4',
  'shravanabelagola_p4_text':
      'एक रात चामुंडराय ने एक विशेष स्वप्न देखा। उस स्वप्न में यक्षिणी पद्मावती देवी उनके सामने प्रकट हुईं। उन्हें संकेत मिला कि बाहुबली की महान प्रतिमा श्रवणबेलगोला में ही प्रकट होगी। चामुंडराय का ध्यान विंध्यगिरि की विशाल चट्टान की ओर गया।',
  'shravanabelagola_p5_title': 'पृष्ठ 5',
  'shravanabelagola_p5_text':
      'अपने गुरुओं का आशीर्वाद लेकर चामुंडराय चंद्रगिरि पर चढ़े। वहाँ से उन्होंने विंध्यगिरि की ओर एक स्वर्ण बाण छोड़ा। बाण विशाल चट्टान से जा टकराया। चामुंडराय को ऐसा लगा मानो उस पत्थर के भीतर बाहुबली का महान रूप छिपा हुआ हो।',
  'shravanabelagola_p6_title': 'पृष्ठ 6',
  'shravanabelagola_p6_text':
      'कुशल शिल्पियों ने विशाल चट्टान को तराशना शुरू किया। धीरे-धीरे बाहुबली का शांत चेहरा, चौड़े कंधे और ऊँचा शरीर आकार लेने लगा। उनके पैरों के चारों ओर लताएँ उकेरी गईं। वे बाहुबली के लंबे ध्यान की याद दिलाती थीं।',
  'shravanabelagola_p7_title': 'पृष्ठ 7',
  'shravanabelagola_p7_text':
      'प्रतिमा पर न मुकुट था, न कोई आभूषण। वह किसी राजा की शान दिखाने वाली प्रतिमा नहीं थी। वह उस शांत बाहुबली का रूप थी जिन्होंने सब कुछ त्यागकर अपने अहंकार पर विजय पाई थी। लगभग 981 ईस्वी में यह महान एकाश्म प्रतिमा पूरी हुई।',
  'shravanabelagola_p8_title': 'पृष्ठ 8',
  'shravanabelagola_p8_text':
      'गोम्मटेश्वर बाहुबली की यह प्रतिमा लगभग 57 फीट ऊँची है। विंध्यगिरि पर खड़ी शांत प्रतिमा ने सभी को आकर्षित किया। चामुंडराय और काललादेवी की खुशी का ठिकाना नहीं था। अब बाहुबली की कथा मानो पत्थर में जीवित हो उठी थी।',
  'shravanabelagola_p9_title': 'पृष्ठ 9',
  'shravanabelagola_p9_text':
      'प्रतिमा पूरी होने के बाद चामुंडराय ने भव्य अभिषेक का आयोजन किया। दूध से भरे बड़े-बड़े पात्र पहाड़ी पर लाए गए। ऊँचाई से बाहुबली के सिर पर दूध चढ़ाया गया। लेकिन दूध प्रतिमा के चरणों तक नहीं पहुँचा।',
  'shravanabelagola_p10_title': 'पृष्ठ 10',
  'shravanabelagola_p10_text':
      'और अधिक दूध लाया गया। बार-बार अभिषेक किया गया, लेकिन परिणाम वही रहा। कितना भी दूध चढ़ाया गया, वह चरणों तक नहीं पहुँचा। चामुंडराय समझ नहीं पा रहे थे कि अब क्या करें।',
  'shravanabelagola_p11_title': 'पृष्ठ 11',
  'shravanabelagola_p11_text':
      'तभी गुल्लकायज्जी नाम की एक वृद्ध महिला वहाँ आईं। उनके पास बड़े पात्र नहीं थे; केवल थोड़ा-सा दूध भरा एक छोटा पात्र था। उन्होंने विनम्रता और सच्ची भक्ति से वह दूध बाहुबली को अर्पित किया। सभी लोग आश्चर्य से देखते रहे।',
  'shravanabelagola_p12_title': 'पृष्ठ 12',
  'shravanabelagola_p12_text':
      'गुल्लकायज्जी द्वारा चढ़ाया गया थोड़ा-सा दूध बाहुबली के सिर से नीचे बहने लगा। वह प्रतिमा के शरीर से होता हुआ आखिर चरणों तक पहुँच गया। वहाँ उपस्थित सभी लोग आश्चर्य से यह दृश्य देखते रहे। चामुंडराय भी धीरे-धीरे इसका अर्थ समझने लगे।',
  'shravanabelagola_p13_title': 'पृष्ठ 13',
  'shravanabelagola_p13_text':
      'चामुंडराय को समझ आया कि अपने महान कार्य पर उनके मन में अहंकार बढ़ने लगा था। गुल्लकायज्जी बहुत थोड़ा दूध लाई थीं, लेकिन उनकी भक्ति शुद्ध थी। उन्होंने सीखा कि किसी अर्पण का मूल्य उसकी मात्रा में नहीं, बल्कि उसके पीछे की विनम्रता और भक्ति में होता है। चामुंडराय ने विनम्र होकर बाहुबली के सामने प्रणाम किया।',
  'shravanabelagola_p14_title': 'पृष्ठ 14',
  'shravanabelagola_p14_text':
      'आज भी श्रवणबेलगोला के विंध्यगिरि पर गोम्मटेश्वर बाहुबली शांत भाव से खड़े हैं। उनके पैरों के चारों ओर बनी लताएँ उनके लंबे ध्यान की याद दिलाती हैं। आभूषणों से रहित उनका सरल रूप त्याग का संदेश देता है। उनका शांत चेहरा अपने मन पर विजय पाने की महान जीत की कहानी कहता है।',
  'shravanabelagola_p15_title': 'पृष्ठ 15',
  'shravanabelagola_p15_text':
      'श्रवणबेलगोला में महामस्तकाभिषेक की परंपरा आज भी जारी है। यह महान उत्सव सामान्यतः लगभग बारह वर्षों में एक बार मनाया जाता है। भक्त विभिन्न पवित्र द्रव्यों से गोम्मटेश्वर का अभिषेक करते हैं। नई पीढ़ियाँ फिर से बाहुबली के प्राचीन संदेश को याद करती हैं।',
  'shravanabelagola_p16_title': 'पृष्ठ 16',
  'shravanabelagola_p16_text':
      'गुल्लकायज्जी के दूध की कथा हमें एक बड़ा पाठ सिखाती है। किसी अर्पण की महानता उसकी मात्रा में नहीं, बल्कि उसके पीछे की विनम्रता और शुद्ध भक्ति में होती है। चामुंडराय की समझ और गुल्लकायज्जी की विनम्रता आज भी श्रवणबेलगोला की गोम्मटेश्वर प्रतिमा में जीवित हैं।\n\nसच्ची महानता विनम्रता से जीने में है।',
};

const Map<String, String> shravanabelagolaKannada = {
  'shravanabelagola_p1_title': 'ಪುಟ 1',
  'shravanabelagola_p1_text':
      'ಬಾಹುಬಲಿಯ ಕಥೆ ತಲೆಮಾರುಗಳಿಂದ ಭಕ್ತಿಯಿಂದ ಹೇಳಲ್ಪಡುತ್ತಾ ಬಂದಿತು. ಅನೇಕ ಕಾಲದ ನಂತರ, ಕಥೆ ಹತ್ತನೆಯ ಶತಮಾನದ ಕರ್ನಾಟಕಕ್ಕೆ ಬರುತ್ತದೆ. ಆ ಸಮಯದಲ್ಲಿ ಪಶ್ಚಿಮ ಗಂಗ ವಂಶದ ರಾಜರು ಈ ಪ್ರದೇಶದ ಪ್ರಮುಖ ಭಾಗಗಳನ್ನು ಆಳುತ್ತಿದ್ದರು. ರಾಜ ರಾಚಮಲ್ಲ ನಾಲ್ಕನೆಯವರ ಕಾಲದಲ್ಲಿ ಚಾವುಂಡರಾಯ ಎಂಬ ಶಕ್ತಿಶಾಲಿ ಸೇನಾನಾಯಕ ಮತ್ತು ಮಂತ್ರಿ ಇದ್ದನು.',
  'shravanabelagola_p2_title': 'ಪುಟ 2',
  'shravanabelagola_p2_text':
      'ಚಾವುಂಡರಾಯನು ಜೈನ ಧರ್ಮದ ಭಕ್ತನಾಗಿದ್ದನು. ಅವನಿಗೆ ಆಚಾರ್ಯ ನೇಮಿಚಂದ್ರ ಸಿದ್ಧಾಂತ ಚಕ್ರವರ್ತಿಯವರ ಮಾರ್ಗದರ್ಶನವೂ ಇತ್ತು. ಚಾವುಂಡರಾಯನ ತಾಯಿ ಕಾಲಲಾದೇವಿಗೆ ಬಾಹುಬಲಿಯ ಮೇಲೆ ಅಪಾರ ಭಕ್ತಿ ಇತ್ತು. ಬಾಹುಬಲಿಯ ದರ್ಶನ ಮಾಡಬೇಕು ಎಂಬುದು ಅವಳ ದೊಡ್ಡ ಆಸೆಯಾಗಿತ್ತು.',
  'shravanabelagola_p3_title': 'ಪುಟ 3',
  'shravanabelagola_p3_text':
      'ತಾಯಿಯ ಬಯಕೆಯನ್ನು ನೆರವೇರಿಸಲು ಚಾವುಂಡರಾಯನು ಪ್ರಯಾಣಕ್ಕೆ ಹೊರಟನು. ಅವರ ಪ್ರಯಾಣ ಕೊನೆಗೆ ಶ್ರವಣಬೆಳಗೊಳಕ್ಕೆ ತಲುಪಿತು. ಅಲ್ಲಿ ಚಂದ್ರಗಿರಿ ಮತ್ತು ವಿಂಧ್ಯಗಿರಿ ಎಂಬ ಎರಡು ದೊಡ್ಡ ಬೆಟ್ಟಗಳಿದ್ದವು. ಈ ಪ್ರದೇಶ ಈಗಾಗಲೇ ಜೈನ ಪರಂಪರೆಯ ಪವಿತ್ರ ಸ್ಥಳವಾಗಿತ್ತು.',
  'shravanabelagola_p4_title': 'ಪುಟ 4',
  'shravanabelagola_p4_text':
      'ಒಂದು ರಾತ್ರಿ ಚಾವುಂಡರಾಯನಿಗೆ ವಿಶೇಷವಾದ ಕನಸು ಬಂತು. ಆ ಕನಸಿನಲ್ಲಿ ಯಕ್ಷಿಣಿ ಪದ್ಮಾವತಿ ದೇವಿ ಕಾಣಿಸಿಕೊಂಡಳು. ಬಾಹುಬಲಿಯ ಮಹಾ ಮೂರ್ತಿ ಶ್ರವಣಬೆಳಗೊಳದಲ್ಲಿಯೇ ಹೊರಹೊಮ್ಮಲಿದೆ ಎಂಬ ಸೂಚನೆ ಅವನಿಗೆ ದೊರೆಯಿತು. ಚಾವುಂಡರಾಯನ ಗಮನ ವಿಂಧ್ಯಗಿರಿಯ ದೊಡ್ಡ ಬಂಡೆಯ ಕಡೆಗೆ ಹರಿಯಿತು.',
  'shravanabelagola_p5_title': 'ಪುಟ 5',
  'shravanabelagola_p5_text':
      'ಗುರುಗಳ ಆಶೀರ್ವಾದ ಪಡೆದು ಚಾವುಂಡರಾಯನು ಚಂದ್ರಗಿರಿಗೆ ಏರಿದನು. ಅಲ್ಲಿಂದ ವಿಂಧ್ಯಗಿರಿಯ ಕಡೆಗೆ ಚಿನ್ನದ ಬಾಣವನ್ನು ಬಿಟ್ಟನು. ಬಾಣವು ದೊಡ್ಡ ಬಂಡೆಯನ್ನು ತಾಕಿತು. ಆ ಬಂಡೆಯೊಳಗೆ ಬಾಹುಬಲಿಯ ಮಹಾರೂಪವೇ ಅಡಗಿರುವಂತೆ ಚಾವುಂಡರಾಯನಿಗೆ ಭಾಸವಾಯಿತು.',
  'shravanabelagola_p6_title': 'ಪುಟ 6',
  'shravanabelagola_p6_text':
      'ನಿಪುಣ ಶಿಲ್ಪಿಗಳು ದೊಡ್ಡ ಬಂಡೆಯನ್ನು ಕೆತ್ತಲು ಆರಂಭಿಸಿದರು. ನಿಧಾನವಾಗಿ ಬಾಹುಬಲಿಯ ಶಾಂತ ಮುಖ, ಅಗಲವಾದ ಭುಜಗಳು ಮತ್ತು ಎತ್ತರವಾದ ದೇಹದ ರೂಪ ಹೊರಹೊಮ್ಮಿತು. ಕಾಲುಗಳ ಸುತ್ತ ಬಳ್ಳಿಗಳನ್ನು ಕೆತ್ತಲಾಯಿತು. ಅವು ಬಾಹುಬಲಿಯ ದೀರ್ಘ ಧ್ಯಾನವನ್ನು ನೆನಪಿಸುವಂತಿದ್ದವು.',
  'shravanabelagola_p7_title': 'ಪುಟ 7',
  'shravanabelagola_p7_text':
      'ಮೂರ್ತಿಗೆ ಕಿರೀಟವೂ ಇರಲಿಲ್ಲ, ಆಭರಣಗಳೂ ಇರಲಿಲ್ಲ. ಅದು ರಾಜನ ವೈಭವವನ್ನು ತೋರಿಸುವ ಮೂರ್ತಿಯಲ್ಲ. ಎಲ್ಲವನ್ನೂ ತ್ಯಜಿಸಿ ತನ್ನ ಅಹಂಕಾರವನ್ನೇ ಜಯಿಸಿದ ಬಾಹುಬಲಿಯ ಶಾಂತ ರೂಪವಾಗಿತ್ತು. ಸುಮಾರು ಕ್ರಿ.ಶ. 981ರಲ್ಲಿ ಈ ಮಹಾ ಏಕಶಿಲಾ ಮೂರ್ತಿ ಪೂರ್ಣಗೊಂಡಿತು.',
  'shravanabelagola_p8_title': 'ಪುಟ 8',
  'shravanabelagola_p8_text':
      'ಗೊಮ್ಮಟೇಶ್ವರ ಬಾಹುಬಲಿಯ ಈ ಮೂರ್ತಿ ಸುಮಾರು 57 ಅಡಿ ಎತ್ತರವಾಗಿದೆ. ವಿಂಧ್ಯಗಿರಿಯ ಮೇಲೆ ನಿಂತಿರುವ ಆ ಶಾಂತ ಮೂರ್ತಿ ಎಲ್ಲರನ್ನು ಆಕರ್ಷಿಸಿತು. ಚಾವುಂಡರಾಯ ಮತ್ತು ಕಾಲಲಾದೇವಿಯ ಸಂತೋಷಕ್ಕೆ ಮಿತಿಯೇ ಇರಲಿಲ್ಲ. ಬಾಹುಬಲಿಯ ಕಥೆ ಈಗ ಕಲ್ಲಿನಲ್ಲೇ ಜೀವಂತವಾಗಿತ್ತು.',
  'shravanabelagola_p9_title': 'ಪುಟ 9',
  'shravanabelagola_p9_text':
      'ಮೂರ್ತಿ ಪೂರ್ಣಗೊಂಡ ನಂತರ ಚಾವುಂಡರಾಯನು ಭವ್ಯ ಅಭಿಷೇಕವನ್ನು ಏರ್ಪಡಿಸಿದನು. ದೊಡ್ಡ ದೊಡ್ಡ ಪಾತ್ರೆಗಳಲ್ಲಿ ಹಾಲನ್ನು ತರಿಸಲಾಯಿತು. ಎತ್ತರದಿಂದ ಬಾಹುಬಲಿಯ ತಲೆಯ ಮೇಲೆ ಹಾಲನ್ನು ಸುರಿಸಲಾಯಿತು. ಆದರೆ ಹಾಲು ಮೂರ್ತಿಯ ಪಾದಗಳವರೆಗೆ ತಲುಪಲಿಲ್ಲ.',
  'shravanabelagola_p10_title': 'ಪುಟ 10',
  'shravanabelagola_p10_text':
      'ಇನ್ನಷ್ಟು ಹಾಲನ್ನು ತರಿಸಲಾಯಿತು. ಮತ್ತೆ ಮತ್ತೆ ಅಭಿಷೇಕ ಮಾಡಿದರೂ ಫಲ ಒಂದೇ ಆಗಿತ್ತು. ಎಷ್ಟು ಹಾಲು ಸುರಿಸಿದರೂ ಅದು ಪಾದಗಳವರೆಗೆ ಹರಿಯಲಿಲ್ಲ. ಚಾವುಂಡರಾಯನಿಗೆ ಏನು ಮಾಡಬೇಕೆಂದು ತಿಳಿಯದೆ ಹೋಯಿತು.',
  'shravanabelagola_p11_title': 'ಪುಟ 11',
  'shravanabelagola_p11_text':
      'ಆಗ ಗುಲ್ಲಕಾಯಜ್ಜಿ ಎಂಬ ವೃದ್ಧೆ ಅಲ್ಲಿಗೆ ಬಂದಳು. ಅವಳ ಬಳಿ ದೊಡ್ಡ ಪಾತ್ರೆಗಳಿರಲಿಲ್ಲ; ಸ್ವಲ್ಪ ಹಾಲಿರುವ ಸಣ್ಣ ಪಾತ್ರೆ ಮಾತ್ರ ಇತ್ತು. ಅವಳು ವಿನಯ ಮತ್ತು ನಿಜವಾದ ಭಕ್ತಿಯಿಂದ ಬಾಹುಬಲಿಗೆ ಹಾಲನ್ನು ಅರ್ಪಿಸಿದಳು. ಎಲ್ಲರೂ ಆಶ್ಚರ್ಯದಿಂದ ನೋಡುತ್ತಿದ್ದರು.',
  'shravanabelagola_p12_title': 'ಪುಟ 12',
  'shravanabelagola_p12_text':
      'ಗುಲ್ಲಕಾಯಜ್ಜಿ ಸುರಿಸಿದ ಸ್ವಲ್ಪ ಹಾಲು ಬಾಹುಬಲಿಯ ತಲೆಯಿಂದ ಕೆಳಗೆ ಹರಿಯತೊಡಗಿತು. ಅದು ದೇಹದ ಮೇಲೆ ಹರಿದು ಕೊನೆಗೆ ಪಾದಗಳವರೆಗೆ ತಲುಪಿತು. ಅಲ್ಲಿದ್ದವರು ಈ ದೃಶ್ಯವನ್ನು ನೋಡಿ ಆಶ್ಚರ್ಯಪಟ್ಟರು. ಚಾವುಂಡರಾಯನಿಗೂ ಈ ಘಟನೆಯ ಅರ್ಥ ನಿಧಾನವಾಗಿ ತಿಳಿಯಿತು.',
  'shravanabelagola_p13_title': 'ಪುಟ 13',
  'shravanabelagola_p13_text':
      'ತನ್ನ ಮಹಾ ಕಾರ್ಯದ ಬಗ್ಗೆ ಮನಸ್ಸಿನಲ್ಲಿ ಅಹಂಕಾರ ಬೆಳೆದಿತ್ತು ಎಂಬುದನ್ನು ಚಾವುಂಡರಾಯನು ಅರಿತುಕೊಂಡನು. ಗುಲ್ಲಕಾಯಜ್ಜಿ ಬಹಳ ಕಡಿಮೆ ಹಾಲನ್ನು ತಂದಿದ್ದರೂ, ಅವಳ ಭಕ್ತಿ ಶುದ್ಧವಾಗಿತ್ತು. ನಿಜವಾದ ಅರ್ಪಣೆಯ ಮೌಲ್ಯ ಅದರ ಪ್ರಮಾಣದಲ್ಲಲ್ಲ, ಅದರ ಹಿಂದಿರುವ ವಿನಯ ಮತ್ತು ಭಕ್ತಿಯಲ್ಲಿ ಇದೆ ಎಂಬ ಪಾಠ ಅವನಿಗೆ ದೊರೆಯಿತು. ಚಾವುಂಡರಾಯನು ಬಾಹುಬಲಿಯ ಮುಂದೆ ವಿನಯದಿಂದ ನಮಸ್ಕರಿಸಿದನು.',
  'shravanabelagola_p14_title': 'ಪುಟ 14',
  'shravanabelagola_p14_text':
      'ಇಂದಿಗೂ ಶ್ರವಣಬೆಳಗೊಳದ ವಿಂಧ್ಯಗಿರಿಯ ಮೇಲೆ ಗೊಮ್ಮಟೇಶ್ವರ ಬಾಹುಬಲಿ ಶಾಂತವಾಗಿ ನಿಂತಿದ್ದಾರೆ. ಅವರ ಕಾಲುಗಳ ಸುತ್ತಲಿನ ಬಳ್ಳಿಗಳು ದೀರ್ಘ ಧ್ಯಾನವನ್ನು ನೆನಪಿಸುತ್ತವೆ. ಆಭರಣವಿಲ್ಲದ ಸರಳ ರೂಪವು ತ್ಯಾಗದ ಸಂದೇಶವನ್ನು ನೀಡುತ್ತದೆ. ಶಾಂತ ಮುಖವು ತನ್ನ ಮನಸ್ಸನ್ನೇ ಜಯಿಸಿದ ಮಹಾವಿಜಯವನ್ನು ಹೇಳುತ್ತದೆ.',
  'shravanabelagola_p15_title': 'ಪುಟ 15',
  'shravanabelagola_p15_text':
      'ಶ್ರವಣಬೆಳಗೊಳದಲ್ಲಿ ಮಹಾಮಸ್ತಕಾಭಿಷೇಕದ ಸಂಪ್ರದಾಯ ಇಂದಿಗೂ ಮುಂದುವರಿದಿದೆ. ಸಾಮಾನ್ಯವಾಗಿ ಸುಮಾರು ಹನ್ನೆರಡು ವರ್ಷಕ್ಕೊಮ್ಮೆ ಈ ಮಹೋತ್ಸವವನ್ನು ಆಚರಿಸಲಾಗುತ್ತದೆ. ಭಕ್ತರು ವಿವಿಧ ಪವಿತ್ರ ದ್ರವ್ಯಗಳಿಂದ ಗೊಮ್ಮಟೇಶ್ವರರಿಗೆ ಅಭಿಷೇಕ ಮಾಡುತ್ತಾರೆ. ಸಾವಿರಾರು ವರ್ಷಗಳ ಹಿಂದಿನ ಬಾಹುಬಲಿಯ ಸಂದೇಶವನ್ನು ಹೊಸ ತಲೆಮಾರುಗಳು ಮತ್ತೆ ನೆನಪಿಸಿಕೊಳ್ಳುತ್ತವೆ.',
  'shravanabelagola_p16_title': 'ಪುಟ 16',
  'shravanabelagola_p16_text':
      'ಗುಲ್ಲಕಾಯಜ್ಜಿಯ ಹಾಲಿನ ಕಥೆ ನಮಗೆ ಒಂದು ದೊಡ್ಡ ಪಾಠವನ್ನು ಕಲಿಸುತ್ತದೆ. ಅರ್ಪಣೆಯ ದೊಡ್ಡತನ ಅದರ ಪ್ರಮಾಣದಲ್ಲಿ ಇಲ್ಲ, ಅದರ ಹಿಂದಿರುವ ವಿನಯ ಮತ್ತು ಶುದ್ಧ ಭಕ್ತಿಯಲ್ಲಿ ಇದೆ. ಚಾವುಂಡರಾಯನ ಅರಿವು ಮತ್ತು ಗುಲ್ಲಕಾಯಜ್ಜಿಯ ವಿನಯ ಇಂದಿಗೂ ಶ್ರವಣಬೆಳಗೊಳದ ಗೊಮ್ಮಟೇಶ್ವರ ಮೂರ್ತಿಯಲ್ಲಿ ಜೀವಂತವಾಗಿ ಉಳಿದಿವೆ.\n\nನಿಜವಾದ ಮಹತ್ವವು ವಿನಯದಿಂದ ಬದುಕುವುದರಲ್ಲಿ ಇದೆ.',
};

Map<String, String> shravanabelagolaTextFor(String code) => switch (code) {
  'hi' => shravanabelagolaHindi,
  'kn' => shravanabelagolaKannada,
  _ => shravanabelagolaEnglish,
};

String _shravanabelagolaLocalized(String key) {
  final strings = shravanabelagolaTextFor(Get.locale?.languageCode ?? 'en');
  return strings[key] ?? shravanabelagolaEnglish[key] ?? key;
}

/// Emotional shape of each scene, read off the prose. The hill, the arrow
/// and the carving are majestic; the stalled abhisheka is tense; and
/// Gullakayajji's small pot is the quiet turn the whole story rests on.
const Map<int, SceneMood> _shravanabelagolaMoods = {
  1: SceneMood.majestic, // tenth-century Karnataka; Chavundaraya the general
  2: SceneMood.stillness, // Kalaladevi's devotion and her one wish
  3: SceneMood.majestic, // Chandragiri and Vindhyagiri rise into view
  4: SceneMood.epiphany, // Padmavati Devi appears in the dream
  5: SceneMood.majestic, // the golden arrow strikes the great rock
  6: SceneMood.majestic, // sculptors free the form from the stone
  7: SceneMood.majestic, // no crown, no jewellery — the statue completed
  8: SceneMood.joyful, // fifty-seven feet of peace; mother and son overjoyed
  9: SceneMood.majestic, // the grand abhisheka begins
  10: SceneMood.tense, // however much milk is poured, it will not reach
  11: SceneMood.stillness, // Gullakayajji arrives with a small pot
  12: SceneMood.joyful, // the little milk flows all the way to the feet
  13: SceneMood.epiphany, // Chavundaraya recognises his own pride and bows
  14: SceneMood.stillness, // Gommateshwara standing quietly to this day
  15: SceneMood.joyful, // the Mahamastakabhisheka festival
  16: SceneMood.epiphany, // the lesson of the small offering
};

StoryPage _shravanabelagolaPage(int number) {
  final illustrated = shravanabelagolaIllustratedPages.contains(number);
  return StoryPage(
    imagePath: illustrated
        ? '$shravanabelagolaProseArtFolder/page_${number.toString().padLeft(2, '0')}.png'
        : '',
    title: _shravanabelagolaLocalized('shravanabelagola_p${number}_title'),
    text: _shravanabelagolaLocalized('shravanabelagola_p${number}_text'),
    sceneDescription: _shravanabelagolaLocalized(
      'shravanabelagola_p${number}_title',
    ),
    mood: _shravanabelagolaMoods[number] ?? SceneMood.majestic,
    layoutType: illustrated
        ? StoryPageLayout.illustrated
        : StoryPageLayout.textOnly,
  );
}

/// The complete Shravanabelagola prose story, resolved for the active app language.
List<StoryPage> shravanabelagolaProsePages() => [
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
  ])
    _shravanabelagolaPage(number),
];
