/// Each scene has a title, its prose, and the top and bottom comic lettering.
typedef PadmavathiScene = (String, String, String, String);
typedef PadmavathiText = ({
  String title,
  String shortTitle,
  String subtitle,
  String cardCaption,
  List<PadmavathiScene> scenes,
});

PadmavathiText padmavathiTextFor(String language) => switch (language) {
  'kn' => _kn,
  'hi' => _hi,
  _ => _en,
};

const _hi = (
  title: 'होम्बुज की पद्मावती माता',
  shortTitle: 'होम्बुज पद्मावती',
  cardCaption: 'एक राजकुमार पवित्र प्रतिमा लेकर मथुरा से होम्बुज जाता है।',
  subtitle:
      'श्रीयलादेवी की प्रार्थना से जिनदत्त राय की यात्रा और उनकी राजधानी की स्थापना तक।',
  scenes: <PadmavathiScene>[
    (
      'श्रीयलादेवी की प्रार्थना',
      'मथुरा के राजा सकारराय और रानी श्रीयलादेवी की तीन बेटियाँ थीं। रानी चाहती थीं कि उनका एक बेटा भी हो। उन्होंने अपनी इच्छा सिद्धांतकीर्ति मुनि को बताई। मुनि ने उन्हें भक्ति से पद्मावती माता की आराधना करने की सलाह दी। रानी रोज़ पूजा करने लगीं। कुछ समय बाद वे गर्भवती हुईं।',
      'मेरी इच्छा है कि मेरा एक बेटा भी हो।',
      'मुनि की सलाह पर माता की पूजा करके श्रीयलादेवी गर्भवती हुईं।',
    ),
    (
      'सारस की उड़ान',
      'एक रात रानी ने सपने में देखा कि एक सारस पक्षियों के झुंड से अलग होकर सरोवर की ओर उड़ गया। अगली सुबह उन्होंने मुनि को सपना बताया। मुनि ने कहा कि उन्हें एक साहसी और बुद्धिमान पुत्र होगा। सोलह वर्ष की आयु में उस पर बड़ा संकट आएगा और उसे मथुरा छोड़कर कहीं और बसना होगा।',
      'सपने में सारस अपने झुंड से अलग हुआ।',
      'मुनि ने कहा कि रानी का पुत्र साहसी और बुद्धिमान होगा। सोलह वर्ष में संकट उसे मथुरा छोड़ने पर मजबूर करेगा।',
    ),
    (
      'एक जन्म और एक वचन',
      'कुछ महीनों बाद श्रीयलादेवी के यहाँ पुत्र का जन्म हुआ। राजा और रानी ने उसका नाम जिनदत्त रखा। एक दिन वन में सकारराय की भेंट शिकारियों के मुखिया की बेटी से हुई। राजा उससे विवाह करना चाहता था। उसने उसके पिता को वचन दिया कि उससे होने वाला पुत्र सिंहासन पाएगा। विवाह के बाद राजा ने उसे अलग महल दिया।',
      'राजा और रानी ने अपने पुत्र का नाम जिनदत्त रखा।',
      'राजा ने दूसरी पत्नी के भावी बेटे को सिंहासन देने का वचन दिया।',
    ),
    (
      'दूसरा महल',
      'दूसरी रानी ने एक पुत्र को जन्म दिया, जिसका नाम मारिदत्त रखा गया। लंबे समय से शाकाहारी रहे सकारराय उसके जन्म के बाद दूसरी रानी के महल में अक्सर जाने लगे। वहाँ रानी उन्हें मांस के व्यंजन परोसती थीं। धीरे-धीरे राजा को वे व्यंजन पसंद आने लगे।',
      'पुत्र का नाम मारिदत्त रखा गया।',
      'राजा को मांस के व्यंजन पसंद आने लगे।',
    ),
    (
      'रसोइए का रहस्य',
      'एक दिन रसोइए को मांस नहीं मिला। राजा के क्रोध से डरकर उसने एक ऐसे व्यक्ति के शरीर से मांस लेकर पकाया जिसकी मृत्यु पहले ही हो चुकी थी। राजा को वह व्यंजन बहुत पसंद आया। रसोइए के सच बता देने पर भी सकारराय ने वही व्यंजन दोबारा परोसने का आदेश दिया।',
      'रसोइए ने एक मृत व्यक्ति के शरीर का मांस पकाया।',
      'रसोइए ने सच बताया। राजा ने फिर वही माँगा।',
    ),
    (
      'गुप्त संकेत',
      'राजा और रसोइए ने एक गुप्त संकेत तय किया। राजा की ओर से नींबू लेकर रसोई में जो भी आता, रसोइए को उसकी जान लेनी थी। जल्द ही मथुरा में बच्चे एक-एक करके लापता होने लगे। उनके परिवार व्याकुल थे और उन्हें पता नहीं था कि बच्चे कहाँ गए।',
      'नींबू लाने वाले की जान लेने का गुप्त संकेत थे।',
      'मथुरा के बच्चे लापता होने लगे।',
    ),
    (
      'राज्याभिषेक पर विवाद',
      'मथुरा में अशांति बढ़ी तो मंत्रियों ने राजा को जिनदत्त का राज्याभिषेक करने की सलाह दी। राजा मान गया। यह सुनकर दूसरी रानी ने उसे मारिदत्त को सिंहासन देने का वचन याद दिलाया। उसने जिनदत्त पर अपने पिता के विरुद्ध विद्रोह की साज़िश रचने का आरोप लगाया।',
      'मंत्रियों ने जिनदत्त को चुना। राजा सहमत हुआ।',
      'सिंहासन का वचन मारिदत्त को दिया था! जिनदत्त आपके विरुद्ध साज़िश कर रहा है।',
    ),
    (
      'नींबुओं की टोकरी',
      'सकारराय ने आरोप पर विश्वास कर जिनदत्त की जान लेने का निश्चय किया। उसने जिनदत्त को नींबू देकर महल की रसोई में पहुँचाने को कहा। जिनदत्त को गुप्त संकेत का पता नहीं था। रास्ते में छोटे भाई मारिदत्त ने कहा कि वह नींबू पहुँचा देगा और उन्हें जिनदत्त से ले लिया।',
      'राजा ने जिनदत्त को नींबू देकर रसोई भेजा।',
      'भैया, मैं इन्हें रसोई में पहुँचा दूँगा।',
    ),
    (
      'साज़िश का शिकार',
      'मारिदत्त को नींबुओं के साथ देखकर रसोइए ने गुप्त संकेत के अनुसार काम किया। भाई के लिए रची गई साज़िश में मारिदत्त की जान चली गई। यह जानकर सकारराय क्रोधित हुआ और सैनिकों को जिनदत्त का पीछा कर उसकी जान लेने का आदेश दिया।',
      'जिनदत्त के लिए रची साज़िश में मारिदत्त मारा गया।',
      'क्रोधित राजा ने जिनदत्त की जान लेने को सैनिक भेजे।',
    ),
    (
      'मथुरा से प्रस्थान',
      'खबर मिलते ही श्रीयलादेवी अपने बेटे को सिद्धांतकीर्ति मुनि के पास ले गईं। मुनि ने जिनदत्त से कहा कि पद्मावती माता की प्रतिमा लेकर तुरंत मथुरा छोड़ दे। जिनदत्त प्रतिमा लेकर घोड़े पर सवार हुआ और दक्षिण की ओर निकल पड़ा।',
      'मुनि ने कहा कि माता की प्रतिमा लेकर तुरंत मथुरा छोड़ दो।',
      'जिनदत्त प्रतिमा लेकर दक्षिण की ओर निकला।',
    ),
    (
      'होम्बुज में सपना',
      'जब सैनिक पास आए तो जिनदत्त ने मुनि की सलाह के अनुसार उन्हें प्रतिमा दिखाई। सैनिकों ने पीछा करना छोड़ दिया। होम्बुज पहुँचकर जिनदत्त लक्की के पेड़ के नीचे आराम करते-करते सो गया। सपने में पद्मावती माता ने कहा कि उसकी प्रतिमा वहीं प्रतिष्ठित करे और होम्बुज को अपनी राजधानी बनाए। उन्होंने बताया कि प्रतिमा के चरण छूते ही लोहा सोना बन जाएगा।',
      'प्रतिमा देखकर सैनिकों ने पीछा रोक दिया।',
      'सपने में माता ने होम्बुज में अपनी प्रतिमा प्रतिष्ठित करने और वहीं राजधानी बनाने को कहा। प्रतिमा के चरण छूने पर लोहा सोना बन जाएगा।',
    ),
    (
      'एक राजधानी और दो मंदिर',
      'सुबह जिनदत्त ने अपने घोड़े की लगाम का लोहे का हिस्सा प्रतिमा के चरणों से छुआया। उसकी आँखों के सामने लोहा सोना बन गया। आगे चलकर उसने होम्बुज को अपनी राजधानी बनाया और पद्मावती माता तथा भगवान पार्श्वनाथ के मंदिर बनवाए।',
      'प्रतिमा के चरण छूते ही लोहा सोना बन गया।',
      'नई राजधानी होम्बुज में माता और भगवान पार्श्वनाथ के मंदिर बने।',
    ),
    (
      'दो मोती',
      'कुछ वर्षों बाद मंदिर के पास के सरोवर में दो मोती मिले। एक चमकदार था और दूसरे पर छोटा-सा दाग था। जिनदत्त राय ने उनसे दो नथ बनवाईं। चमकदार मोती की नथ रानी को दी और दाग वाले मोती की नथ पद्मावती माता को अर्पित की।',
      'दो मोती मिले। केवल एक बेदाग था।',
      'चमकदार मोती रानी को मिला और दाग वाला माता को चढ़ाया गया।',
    ),
    (
      'प्रतिमा की नथ',
      'अगले दिन प्रतिमा की नाक पर चमकदार मोती देखकर जिनदत्त राय चकित रह गया। यह वही नथ थी जो उसने रानी को दी थी। गलती समझ में आते ही उसने हाथ जोड़ लिए और उसकी आँखों में आँसू आ गए। “माँ, मुझसे गलती हुई। मैं आपकी परीक्षा में असफल रहा। मुझे क्षमा करें।”',
      'अगले दिन प्रतिमा पर रानी का चमकदार मोती था।',
      'माँ, मैं आपकी परीक्षा में असफल रहा। मुझे क्षमा करें।',
    ),
    (
      'पद्मावती माता का संदेश',
      'माता ने कहा, “बेटा, समय बदल गया है। लोहे को सोना बनाने वाली यह प्रतिमा मंदिर के पास के कुएँ में चली जाएगी। यहाँ मेरी दूसरी प्रतिमा प्रतिष्ठित करो। मैं यहीं रहूँगी और भक्ति से प्रार्थना करने वालों की इच्छाएँ पूरी करूँगी। लक्की का पेड़ कभी नहीं मुरझाएगा और यह सरोवर कभी नहीं सूखेगा।” जिनदत्त ने माता के कहे अनुसार दूसरी प्रतिमा प्रतिष्ठित की।',
      'माता ने कहा कि लोहा सोना बनाने वाली प्रतिमा मंदिर के कुएँ में जाएगी। लक्की का पेड़ नहीं मुरझाएगा और सरोवर नहीं सूखेगा।',
      'माता के कहने पर जिनदत्त ने दूसरी प्रतिमा प्रतिष्ठित की। माता ने वहीं रहकर भक्ति से प्रार्थना करने वालों की इच्छाएँ पूरी करने का वचन दिया।',
    ),
    (
      'मुत्तिन केरे',
      'जिस सरोवर में दोनों मोती मिले थे, उसका नाम मुत्तिन केरे पड़ा, जिसका अर्थ है मोतियों का सरोवर।\n\nकहानी सिखाती है कि बेलगाम इच्छाएँ हानि पहुँचा सकती हैं। सच्ची भक्ति के लिए विनम्रता और अपनी भूल स्वीकार कर उसे सुधारने का साहस चाहिए।',
      'सरोवर का नाम मुत्तिन केरे पड़ा, यानी मोतियों का सरोवर।',
      'हानिकारक इच्छाओं पर संयम रखो। अपनी भूल स्वीकार कर उसे सुधारो।',
    ),
  ],
);

const _kn = (
  title: 'ಹೊಂಬುಜದ ಪದ್ಮಾವತಿ ಮಾತೆ',
  shortTitle: 'ಹೊಂಬುಜ ಪದ್ಮಾವತಿ',
  cardCaption:
      'ರಾಜಕುಮಾರನೊಬ್ಬ ಪವಿತ್ರ ಮೂರ್ತಿಯನ್ನು ಮಥುರೆಯಿಂದ ಹೊಂಬುಜಕ್ಕೆ ತರುತ್ತಾನೆ.',
  subtitle:
      'ಶ್ರೀಯಲಾದೇವಿಯ ಪ್ರಾರ್ಥನೆಯಿಂದ ಜಿನದತ್ತರಾಯನ ಪ್ರಯಾಣ ಮತ್ತು ರಾಜಧಾನಿಯ ಸ್ಥಾಪನೆಯವರೆಗೆ.',
  scenes: <PadmavathiScene>[
    (
      'ಶ್ರೀಯಲಾದೇವಿಯ ಪ್ರಾರ್ಥನೆ',
      'ಮಥುರೆಯ ರಾಜ ಸಕಾರರಾಯ ಮತ್ತು ರಾಣಿ ಶ್ರೀಯಲಾದೇವಿಗೆ ಮೂವರು ಹೆಣ್ಣುಮಕ್ಕಳಿದ್ದರು. ತಮಗೊಬ್ಬ ಮಗನೂ ಹುಟ್ಟಲಿ ಎಂಬ ಆಸೆ ರಾಣಿಗಿತ್ತು. ಒಂದು ದಿನ ಅವಳು ಸಿದ್ಧಾಂತಕೀರ್ತಿ ಮುನಿಗಳ ಬಳಿಗೆ ಹೋಗಿ ತನ್ನ ಮನದ ಆಸೆಯನ್ನು ಹೇಳಿಕೊಂಡಳು. ಮುನಿಗಳು ಪದ್ಮಾವತಿ ಮಾತೆಯನ್ನು ಭಕ್ತಿಯಿಂದ ಆರಾಧಿಸುವಂತೆ ಸಲಹೆ ನೀಡಿದರು. ಅವರ ಮಾತಿನಂತೆ ಶ್ರೀಯಲಾದೇವಿ ಪ್ರತಿದಿನ ದೇವಿಯನ್ನು ಪೂಜಿಸುತ್ತಾ ಬಂದಳು. ಕೆಲಕಾಲದ ನಂತರ ಅವಳು ಗರ್ಭಿಣಿಯಾದಳು.',
      'ನನಗೂ ಒಬ್ಬ ಮಗ ಹುಟ್ಟಲಿ ಎಂಬ ಆಸೆಯಿದೆ.',
      'ಮುನಿಗಳ ಸಲಹೆಯಂತೆ ಮಾತೆಯನ್ನು ಪೂಜಿಸಿ ಶ್ರೀಯಲಾದೇವಿ ಗರ್ಭಿಣಿಯಾದಳು.',
    ),
    (
      'ಕೊಕ್ಕರೆಯ ಹಾರಾಟ',
      'ಒಂದು ರಾತ್ರಿ ರಾಣಿಗೆ ವಿಚಿತ್ರ ಕನಸು ಬಿತ್ತು. ಹಕ್ಕಿಗಳ ಗುಂಪಿನಿಂದ ಒಂದು ಕೊಕ್ಕರೆ ಬೇರ್ಪಟ್ಟು ಕೆರೆಯ ಕಡೆಗೆ ಹೋಯಿತು. ಮರುದಿನ ಅವಳು ಆ ಕನಸನ್ನು ಮುನಿಗಳಿಗೆ ಹೇಳಿದಳು. ಧೈರ್ಯವೂ ಬುದ್ಧಿವಂತಿಕೆಯೂ ಇರುವ ಮಗ ಹುಟ್ಟುವನು. ಆದರೆ ಅವನಿಗೆ ಹದಿನಾರು ವರ್ಷ ತುಂಬಿದಾಗ ದೊಡ್ಡ ಸಂಕಟ ಎದುರಾಗುತ್ತದೆ. ಆಗ ಅವನು ಮಥುರೆಯನ್ನು ಬಿಟ್ಟು ಬೇರೆ ಊರಿನಲ್ಲಿ ನೆಲೆಸಬೇಕಾಗುತ್ತದೆ ಎಂದು ಮುನಿಗಳು ಹೇಳಿದರು.',
      'ಕನಸಿನಲ್ಲಿ ಕೊಕ್ಕರೆ ತನ್ನ ಗುಂಪನ್ನು ಬಿಟ್ಟು ಹೋಯಿತು.',
      'ರಾಣಿಯ ಮಗ ಧೀರನೂ ಜಾಣನೂ ಆಗುವನು. ಹದಿನಾರರಲ್ಲಿ ಸಂಕಟದಿಂದ ಮಥುರೆ ಬಿಡುವನು ಎಂದು ಮುನಿಗಳು ಹೇಳಿದರು.',
    ),
    (
      'ಒಂದು ಜನನ, ಒಂದು ವಾಗ್ದಾನ',
      'ಕೆಲವು ತಿಂಗಳ ಬಳಿಕ ಶ್ರೀಯಲಾದೇವಿಗೆ ಗಂಡುಮಗು ಹುಟ್ಟಿತು. ರಾಜ ಮತ್ತು ರಾಣಿ ಮಗುವಿಗೆ ಜಿನದತ್ತ ಎಂದು ಹೆಸರಿಟ್ಟರು. ಒಮ್ಮೆ ಸಕಾರರಾಯನು ಕಾಡಿಗೆ ಹೋದಾಗ ಬೇಟೆಗಾರರ ನಾಯಕನ ಮಗಳನ್ನು ಭೇಟಿಯಾದನು. ಅವಳನ್ನು ಮದುವೆಯಾಗಲು ಬಯಸಿದ ರಾಜ, ಅವಳಿಗೆ ಹುಟ್ಟುವ ಮಗನಿಗೆ ಪಟ್ಟ ಕಟ್ಟುವುದಾಗಿ ಅವಳ ತಂದೆಗೆ ಮಾತು ಕೊಟ್ಟನು. ಮದುವೆಯ ನಂತರ ಅವಳಿಗೆ ಪ್ರತ್ಯೇಕ ಅರಮನೆಯ ವ್ಯವಸ್ಥೆ ಮಾಡಿದನು.',
      'ರಾಜ ಮತ್ತು ರಾಣಿ ಮಗನಿಗೆ ಜಿನದತ್ತ ಎಂದು ಹೆಸರಿಟ್ಟರು.',
      'ಎರಡನೇ ಹೆಂಡತಿಗೆ ಹುಟ್ಟುವ ಮಗನಿಗೆ ಪಟ್ಟವೆಂದು ರಾಜ ಮಾತು ಕೊಟ್ಟನು.',
    ),
    (
      'ಎರಡನೇ ಅರಮನೆ',
      'ಮುಂದೆ ಆ ರಾಣಿಗೆ ಮಾರಿದತ್ತ ಎಂಬ ಮಗ ಹುಟ್ಟಿದನು. ಸಕಾರರಾಯನು ಬಹುಕಾಲ ಸಸ್ಯಾಹಾರಿಯಾಗಿದ್ದನು. ಮಾರಿದತ್ತ ಹುಟ್ಟಿದ ಮೇಲೆ ಅವನು ಎರಡನೇ ರಾಣಿಯ ಅರಮನೆಗೆ ಆಗಾಗ ಹೋಗತೊಡಗಿದನು. ಅಲ್ಲಿಗೆ ಬಂದಾಗ ರಾಣಿ ತನ್ನ ಅಡುಗೆಮನೆಯಲ್ಲಿ ತಯಾರಾಗುತ್ತಿದ್ದ ಮಾಂಸದ ತಿನಿಸುಗಳನ್ನು ಅವನಿಗೆ ಬಡಿಸುತ್ತಿದ್ದಳು. ದಿನ ಕಳೆದಂತೆ ರಾಜನಿಗೆ ಆ ತಿನಿಸುಗಳು ಮೆಚ್ಚಿಕೆಯಾದವು.',
      'ಅವನಿಗೆ ಮಾರಿದತ್ತ ಎಂದು ಹೆಸರಿಟ್ಟರು.',
      'ರಾಜನಿಗೆ ಮಾಂಸದ ತಿನಿಸುಗಳು ಮೆಚ್ಚಿಕೆಯಾದವು.',
    ),
    (
      'ಅಡುಗೆಯವನ ರಹಸ್ಯ',
      'ಒಂದು ದಿನ ಅಡುಗೆಯವನಿಗೆ ಮಾಂಸ ಸಿಗಲಿಲ್ಲ. ಊಟಕ್ಕೆ ಮಾಂಸ ಬಡಿಸದಿದ್ದರೆ ರಾಜ ಕೋಪಗೊಳ್ಳುತ್ತಾನೆ ಎಂದು ಹೆದರಿದ ಅವನು, ಸತ್ತ ಒಬ್ಬ ಮನುಷ್ಯನ ದೇಹದಿಂದ ಮಾಂಸ ತಂದು ಅಡುಗೆ ಮಾಡಿದನು. ರಾಜನಿಗೆ ಆ ತಿನಿಸು ಬಹಳ ಇಷ್ಟವಾಯಿತು. ಅದು ಮನುಷ್ಯನ ಮಾಂಸವೆಂದು ಅಡುಗೆಯವನು ಹೇಳಿದ ಮೇಲೂ, ಅದೇ ತಿನಿಸನ್ನು ಮತ್ತೆ ಬಡಿಸುವಂತೆ ರಾಜ ಹೇಳಿದನು.',
      'ಅಡುಗೆಯವನು ಸತ್ತವರ ದೇಹದ ಮಾಂಸ ಬಳಸಿದನು.',
      'ಅಡುಗೆಯವನು ಸತ್ಯ ಹೇಳಿದನು. ರಾಜ ಮತ್ತೆ ಅದನ್ನೇ ಕೇಳಿದನು.',
    ),
    (
      'ಗುಪ್ತ ಸಂಕೇತ',
      'ಅದಕ್ಕಾಗಿ ರಾಜ ಮತ್ತು ಅಡುಗೆಯವನು ಒಂದು ಗುಪ್ತ ಸಂಕೇತವನ್ನು ಮಾಡಿಕೊಂಡರು. ರಾಜನ ಕಡೆಯಿಂದ ನಿಂಬೆಹಣ್ಣು ಹಿಡಿದು ಅಡುಗೆಮನೆಗೆ ಬಂದವನನ್ನು ಅಡುಗೆಯವನು ಕೊಲ್ಲಬೇಕಿತ್ತು. ಕೆಲವೇ ದಿನಗಳಲ್ಲಿ ಮಥುರೆಯಲ್ಲಿ ಮಕ್ಕಳು ಒಬ್ಬೊಬ್ಬರಾಗಿ ಕಾಣೆಯಾಗತೊಡಗಿದರು. ತಮ್ಮ ಮಕ್ಕಳು ಎಲ್ಲಿಗೆ ಹೋದರೆಂದು ತಿಳಿಯದೆ ಮನೆಯವರು ಕಂಗಾಲಾದರು.',
      'ನಿಂಬೆಹಣ್ಣು ತಂದವರನ್ನು ಕೊಲ್ಲುವುದು ಗುಪ್ತ ಸಂಕೇತ.',
      'ಮಥುರೆಯಲ್ಲಿ ಮಕ್ಕಳು ಕಾಣೆಯಾಗತೊಡಗಿದರು.',
    ),
    (
      'ಪಟ್ಟಾಭಿಷೇಕದ ವಿವಾದ',
      'ರಾಜ್ಯದಲ್ಲಿ ಅಶಾಂತಿ ಹೆಚ್ಚಾದಾಗ ಮಂತ್ರಿಗಳು ಜಿನದತ್ತನಿಗೆ ಪಟ್ಟಾಭಿಷೇಕ ಮಾಡುವಂತೆ ಸಲಹೆ ನೀಡಿದರು. ಸಕಾರರಾಯ ಅದಕ್ಕೆ ಒಪ್ಪಿದನು. ಸುದ್ದಿ ಕೇಳಿದ ಎರಡನೇ ರಾಣಿ, ಮಾರಿದತ್ತನಿಗೆ ಪಟ್ಟ ಕೊಡುವುದಾಗಿ ನೀಡಿದ್ದ ಮಾತನ್ನು ರಾಜನಿಗೆ ನೆನಪಿಸಿದಳು. ಜಿನದತ್ತನು ತಂದೆಯ ವಿರುದ್ಧ ದಂಗೆ ಎಬ್ಬಿಸಲು ಸಂಚು ಮಾಡುತ್ತಿದ್ದಾನೆ ಎಂದೂ ಆರೋಪಿಸಿದಳು.',
      'ಮಂತ್ರಿಗಳು ಜಿನದತ್ತನನ್ನು ಸೂಚಿಸಿದರು. ರಾಜ ಒಪ್ಪಿದನು.',
      'ಮಾರಿದತ್ತನಿಗೆ ಪಟ್ಟ ಕೊಡುವೆನೆಂದಿದ್ದಿರಿ! ಜಿನದತ್ತ ನಿಮ್ಮ ವಿರುದ್ಧ ಸಂಚು ಮಾಡುತ್ತಿದ್ದಾನೆ.',
    ),
    (
      'ನಿಂಬೆಹಣ್ಣಿನ ಬುಟ್ಟಿ',
      'ರಾಣಿಯ ಮಾತನ್ನು ನಂಬಿದ ಸಕಾರರಾಯನು ಜಿನದತ್ತನನ್ನು ಕೊಲ್ಲಲು ನಿರ್ಧರಿಸಿದನು. ಮಗನನ್ನು ಕರೆದು ಅವನ ಕೈಗೆ ನಿಂಬೆಹಣ್ಣುಗಳನ್ನು ಕೊಟ್ಟನು. ಅವುಗಳನ್ನು ಅರಮನೆಯ ಅಡುಗೆಮನೆಗೆ ತಲುಪಿಸುವಂತೆ ಹೇಳಿದನು. ಆ ನಿಂಬೆಹಣ್ಣುಗಳು ಗುಪ್ತ ಸಂಕೇತವೆಂಬುದು ಜಿನದತ್ತನಿಗೆ ತಿಳಿದಿರಲಿಲ್ಲ. ಅಡುಗೆಮನೆಗೆ ಹೋಗುವ ದಾರಿಯಲ್ಲಿ ಜಿನದತ್ತನಿಗೆ ತಮ್ಮ ಮಾರಿದತ್ತ ಎದುರಾದನು. ತಾನೇ ಅವುಗಳನ್ನು ತಲುಪಿಸುವುದಾಗಿ ಹೇಳಿ ಅಣ್ಣನ ಕೈಯಿಂದ ನಿಂಬೆಹಣ್ಣುಗಳನ್ನು ತೆಗೆದುಕೊಂಡನು.',
      'ಜಿನದತ್ತನ ಕೈಗೆ ನಿಂಬೆಹಣ್ಣು ಕೊಟ್ಟು ರಾಜ ಅಡುಗೆಮನೆಗೆ ಕಳುಹಿಸಿದನು.',
      'ಅಣ್ಣಾ, ನಾನೇ ಅಡುಗೆಮನೆಗೆ ತಲುಪಿಸುತ್ತೇನೆ.',
    ),
    (
      'ಸಂಚಿಗೆ ಬಲಿಯಾದ ತಮ್ಮ',
      'ನಿಂಬೆಹಣ್ಣು ಹಿಡಿದು ಬಂದ ಮಾರಿದತ್ತನನ್ನು ಕಂಡ ಅಡುಗೆಯವನು ಗುಪ್ತ ಸಂಕೇತದಂತೆ ನಡೆದುಕೊಂಡನು. ಜಿನದತ್ತನಿಗಾಗಿ ರೂಪಿಸಿದ್ದ ಸಂಚಿಗೆ ಮಾರಿದತ್ತನೇ ಬಲಿಯಾದನು. ನಡೆದದ್ದನ್ನು ತಿಳಿದ ಸಕಾರರಾಯನು ಕೋಪಗೊಂಡು, ಜಿನದತ್ತನನ್ನು ಬೆನ್ನಟ್ಟಿ ಕೊಲ್ಲುವಂತೆ ಸೈನಿಕರಿಗೆ ಆದೇಶಿಸಿದನು.',
      'ಜಿನದತ್ತನಿಗೆ ರೂಪಿಸಿದ ಸಂಚಿಗೆ ಮಾರಿದತ್ತ ಬಲಿಯಾದನು.',
      'ಸಿಟ್ಟಾದ ರಾಜ ಜಿನದತ್ತನನ್ನು ಕೊಲ್ಲಲು ಸೈನಿಕರನ್ನು ಕಳುಹಿಸಿದನು.',
    ),
    (
      'ಮಥುರೆಯಿಂದ ನಿರ್ಗಮನ',
      'ಸುದ್ದಿ ತಿಳಿದ ಕೂಡಲೇ ಶ್ರೀಯಲಾದೇವಿ ಮಗನನ್ನು ಸಿದ್ಧಾಂತಕೀರ್ತಿ ಮುನಿಗಳ ಬಳಿಗೆ ಕರೆದುಕೊಂಡು ಹೋದಳು. ಪದ್ಮಾವತಿ ಮಾತೆಯ ಮೂರ್ತಿಯನ್ನು ಜೊತೆಯಲ್ಲಿ ತೆಗೆದುಕೊಂಡು ತಕ್ಷಣ ಮಥುರೆಯನ್ನು ತೊರೆಯುವಂತೆ ಮುನಿಗಳು ಜಿನದತ್ತನಿಗೆ ಸಲಹೆ ನೀಡಿದರು. ಜಿನದತ್ತನು ಮೂರ್ತಿಯನ್ನು ತೆಗೆದುಕೊಂಡು ಕುದುರೆಯೇರಿ ದಕ್ಷಿಣದತ್ತ ಹೊರಟನು.',
      'ಮಾತೆಯ ಮೂರ್ತಿಯನ್ನು ತೆಗೆದುಕೊಂಡು ತಕ್ಷಣ ಮಥುರೆ ಬಿಡಲು ಮುನಿಗಳು ಹೇಳಿದರು.',
      'ಜಿನದತ್ತನು ಮೂರ್ತಿಯೊಂದಿಗೆ ದಕ್ಷಿಣಕ್ಕೆ ಹೊರಟನು.',
    ),
    (
      'ಹೊಂಬುಜದಲ್ಲಿ ಕಂಡ ಕನಸು',
      'ಸೈನಿಕರು ಹತ್ತಿರ ಬಂದಾಗ ಮುನಿಗಳು ಹೇಳಿದಂತೆ ಪದ್ಮಾವತಿ ಮಾತೆಯ ಮೂರ್ತಿಯನ್ನು ಅವರಿಗೆ ತೋರಿಸಿದನು. ಸೈನಿಕರ ಬೆನ್ನಟ್ಟುವಿಕೆ ಅಲ್ಲಿಗೇ ನಿಂತಿತು. ಜಿನದತ್ತನು ತನ್ನ ಪ್ರಯಾಣವನ್ನು ಮುಂದುವರಿಸಿದನು. ದಾರಿಯಲ್ಲಿ ಹೊಂಬುಜಕ್ಕೆ ಬಂದ ಜಿನದತ್ತನು ಒಂದು ಲಕ್ಕಿ ಮರದ ಕೆಳಗೆ ವಿಶ್ರಾಂತಿಗೆ ಕುಳಿತನು. ಪ್ರಯಾಣದ ಆಯಾಸದಿಂದ ಅಲ್ಲಿಯೇ ನಿದ್ರೆಗೆ ಜಾರಿದನು. ಆ ರಾತ್ರಿ ಪದ್ಮಾವತಿ ಮಾತೆ ಅವನ ಕನಸಿನಲ್ಲಿ ಕಾಣಿಸಿಕೊಂಡಳು. ತನ್ನ ಮೂರ್ತಿಯನ್ನು ಅಲ್ಲಿಯೇ ಪ್ರತಿಷ್ಠಾಪಿಸಿ, ಹೊಂಬುಜವನ್ನೇ ರಾಜಧಾನಿಯನ್ನಾಗಿ ಮಾಡಿಕೊಳ್ಳುವಂತೆ ಹೇಳಿದಳು. ಮೂರ್ತಿಯ ಪಾದಕ್ಕೆ ಕಬ್ಬಿಣ ಮುಟ್ಟಿಸಿದರೆ ಅದು ಚಿನ್ನವಾಗುವುದೆಂದೂ ತಿಳಿಸಿದಳು.',
      'ಮೂರ್ತಿ ತೋರಿಸಿದಾಗ ಸೈನಿಕರು ನಿಂತರು.',
      'ಕನಸಿನಲ್ಲಿ ಮಾತೆ ತನ್ನ ಮೂರ್ತಿಯನ್ನು ಹೊಂಬುಜದಲ್ಲಿ ಪ್ರತಿಷ್ಠಾಪಿಸಿ ಅಲ್ಲೇ ರಾಜಧಾನಿ ಸ್ಥಾಪಿಸು ಎಂದಳು. ಮೂರ್ತಿಯ ಪಾದ ಮುಟ್ಟಿದ ಕಬ್ಬಿಣ ಚಿನ್ನವಾಗುತ್ತದೆ ಎಂದಳು.',
    ),
    (
      'ರಾಜಧಾನಿ ಮತ್ತು ಎರಡು ದೇವಾಲಯಗಳು',
      'ಬೆಳಗಾದಾಗ ಜಿನದತ್ತನು ತನ್ನ ಕುದುರೆಯ ಕಡಿವಾಣದ ಕಬ್ಬಿಣದ ಭಾಗವನ್ನು ಮೂರ್ತಿಯ ಪಾದಕ್ಕೆ ಮುಟ್ಟಿಸಿದನು. ಅವನ ಕಣ್ಣೆದುರೇ ಕಬ್ಬಿಣ ಚಿನ್ನವಾಯಿತು. ಮುಂದೆ ಜಿನದತ್ತನು ಹೊಂಬುಜದಲ್ಲೇ ತನ್ನ ರಾಜಧಾನಿಯನ್ನು ಸ್ಥಾಪಿಸಿದನು. ಪದ್ಮಾವತಿ ಮಾತೆಗೂ ಪಾರ್ಶ್ವನಾಥ ಸ್ವಾಮಿಗೂ ದೇವಾಲಯಗಳನ್ನು ಕಟ್ಟಿಸಿದನು.',
      'ಮೂರ್ತಿಯ ಪಾದ ಮುಟ್ಟಿದ ಕಬ್ಬಿಣ ಚಿನ್ನವಾಯಿತು.',
      'ಹೊಂಬುಜ ರಾಜಧಾನಿಯಾಯಿತು. ಮಾತೆಗೂ ಪಾರ್ಶ್ವನಾಥರಿಗೂ ದೇವಾಲಯಗಳು ಕಟ್ಟಲ್ಪಟ್ಟವು.',
    ),
    (
      'ಎರಡು ಮುತ್ತುಗಳು',
      'ಕೆಲವು ವರ್ಷಗಳ ನಂತರ ದೇವಾಲಯದ ಬಳಿಯ ಕೆರೆಯಲ್ಲಿ ಎರಡು ಮುತ್ತುಗಳು ಸಿಕ್ಕವು. ಒಂದು ಮುತ್ತು ಹೊಳೆಯುತ್ತಿತ್ತು. ಇನ್ನೊಂದರಲ್ಲಿ ಸಣ್ಣ ಕಲೆ ಇತ್ತು. ಜಿನದತ್ತರಾಯ ಅವುಗಳಿಂದ ಎರಡು ಮೂಗುತಿಗಳನ್ನು ಮಾಡಿಸಿದನು. ಹೊಳೆಯುವ ಮುತ್ತಿನ ಮೂಗುತಿಯನ್ನು ರಾಣಿಗೆ ಕೊಟ್ಟನು. ಕಲೆ ಇದ್ದ ಮುತ್ತಿನ ಮೂಗುತಿಯನ್ನು ಪದ್ಮಾವತಿ ಮಾತೆಗೆ ಅರ್ಪಿಸಿದನು.',
      'ಎರಡು ಮುತ್ತುಗಳು ಸಿಕ್ಕವು. ಒಂದರಲ್ಲಿ ಮಾತ್ರ ಕಲೆ ಇರಲಿಲ್ಲ.',
      'ಹೊಳೆಯುವ ಮುತ್ತು ರಾಣಿಗೆ, ಕಲೆ ಇದ್ದ ಮುತ್ತು ಮಾತೆಗೆ ಅರ್ಪಿಸಲಾಯಿತು.',
    ),
    (
      'ಮೂರ್ತಿಯ ಮೂಗುತಿ',
      'ಮರುದಿನ ದೇವಾಲಯಕ್ಕೆ ಬಂದ ಜಿನದತ್ತರಾಯ ದೇವಿಯ ಮುಖವನ್ನು ನೋಡಿ ಬೆರಗಾದನು. ರಾಣಿಗೆ ಕೊಟ್ಟಿದ್ದ ಹೊಳೆಯುವ ಮುತ್ತಿನ ಮೂಗುತಿಯೇ ದೇವಿಯ ಮೂಗಿನಲ್ಲಿತ್ತು. ಆಗ ಅವನಿಗೆ ತನ್ನ ತಪ್ಪಿನ ಅರಿವಾಯಿತು. ದೇವಿಯ ಮುಂದೆ ಕೈಮುಗಿದು ಕಣ್ಣೀರಿಡುತ್ತಾ ಬೇಡಿಕೊಂಡನು.\n\n“ತಾಯೇ, ನಾನು ತಪ್ಪು ಮಾಡಿದ್ದೇನೆ. ನೀನು ಇಟ್ಟ ಪರೀಕ್ಷೆಯಲ್ಲಿ ಸೋತಿದ್ದೇನೆ. ನನ್ನನ್ನು ಕ್ಷಮಿಸು.”',
      'ಮರುದಿನ ರಾಣಿಯ ಹೊಳೆಯುವ ಮುತ್ತು ಮೂರ್ತಿಯ ಮೇಲಿತ್ತು.',
      'ತಾಯೇ, ನಿನ್ನ ಪರೀಕ್ಷೆಯಲ್ಲಿ ಸೋತಿದ್ದೇನೆ. ನನ್ನನ್ನು ಕ್ಷಮಿಸು.',
    ),
    (
      'ಪದ್ಮಾವತಿ ಮಾತೆಯ ಸಂದೇಶ',
      'ಆಗ ಪದ್ಮಾವತಿ ಮಾತೆಯ ಧ್ವನಿ ಕೇಳಿಸಿತು.\n\n“ಮಗೂ, ಕಾಲ ಬದಲಾಗಿದೆ. ಕಬ್ಬಿಣವನ್ನು ಚಿನ್ನವಾಗಿಸುವ ಈ ಮೂರ್ತಿ ದೇವಾಲಯದ ಪಕ್ಕದ ಬಾವಿಗೆ ಸೇರುತ್ತದೆ. ನೀನು ಇಲ್ಲಿ ನನ್ನ ಇನ್ನೊಂದು ಮೂರ್ತಿಯನ್ನು ಪ್ರತಿಷ್ಠಾಪಿಸು. ನನ್ನನ್ನು ಭಕ್ತಿಯಿಂದ ಬೇಡುವವರ ಇಷ್ಟಾರ್ಥಗಳನ್ನು ನೆರವೇರಿಸುತ್ತಾ ಇಲ್ಲಿಯೇ ನೆಲೆಸುವೆ. ಈ ಲಕ್ಕಿ ಮರ ಒಣಗುವುದಿಲ್ಲ. ಈ ಕೆರೆ ಬತ್ತುವುದಿಲ್ಲ.”\n\nದೇವಿಯ ಮಾತಿನಂತೆ ಜಿನದತ್ತರಾಯನು ಮತ್ತೊಂದು ಮೂರ್ತಿಯನ್ನು ಪ್ರತಿಷ್ಠಾಪಿಸಿದನು.',
      'ಕಬ್ಬಿಣವನ್ನು ಚಿನ್ನವಾಗಿಸುವ ಮೂರ್ತಿ ದೇವಾಲಯದ ಬಾವಿಗೆ ಸೇರುತ್ತದೆ ಎಂದು ಮಾತೆ ಹೇಳಿದಳು. ಲಕ್ಕಿ ಮರ ಒಣಗುವುದಿಲ್ಲ, ಕೆರೆ ಬತ್ತುವುದಿಲ್ಲ.',
      'ಮಾತೆಯ ಮಾತಿನಂತೆ ಜಿನದತ್ತ ಇನ್ನೊಂದು ಮೂರ್ತಿಯನ್ನು ಪ್ರತಿಷ್ಠಾಪಿಸಿದನು. ಅಲ್ಲೇ ನೆಲೆಸಿ ಭಕ್ತಿಯಿಂದ ಬೇಡುವವರ ಇಷ್ಟಾರ್ಥಗಳನ್ನು ನೆರವೇರಿಸುವೆ ಎಂದಳು.',
    ),
    (
      'ಮುತ್ತಿನ ಕೆರೆ',
      'ಆ ಎರಡು ಮುತ್ತುಗಳು ಸಿಕ್ಕ ಕೆರೆಗೆ ಮುತ್ತಿನ ಕೆರೆ ಎಂಬ ಹೆಸರು ಬಂತು.\n\nಮಿತಿಮೀರಿದ ಆಸೆ ಹಾನಿಗೆ ಕಾರಣವಾಗಬಹುದು ಎಂದು ಈ ಕಥೆ ಕಲಿಸುತ್ತದೆ. ನಿಜವಾದ ಭಕ್ತಿಗೆ ವಿನಯವೂ ನಮ್ಮ ತಪ್ಪುಗಳನ್ನು ಒಪ್ಪಿಕೊಂಡು ತಿದ್ದಿಕೊಳ್ಳುವ ಧೈರ್ಯವೂ ಬೇಕು.',
      'ಮುತ್ತುಗಳು ಸಿಕ್ಕ ಕೆರೆಗೆ ಮುತ್ತಿನ ಕೆರೆ ಎಂಬ ಹೆಸರು ಬಂತು.',
      'ಹಾನಿಕರ ಆಸೆಗಳನ್ನು ಮಿತಿಯಲ್ಲಿಡಿ. ತಪ್ಪುಗಳನ್ನು ಒಪ್ಪಿ ತಿದ್ದಿಕೊಳ್ಳಿ.',
    ),
  ],
);

const _en = (
  title: 'Padmavathi Mathe of Hombucha',
  shortTitle: 'Hombucha Padmavathi',
  cardCaption: 'A prince carries a sacred idol from Mathura to Hombuja.',
  subtitle:
      'From Shriyaladevi’s prayer to Jinadatta Raya’s journey and the founding of his capital.',
  scenes: <PadmavathiScene>[
    (
      'Shriyaladevi’s prayer',
      'King Sakararaya and Queen Shriyaladevi of Mathura had three daughters. The queen longed for a son as well. She shared her wish with Siddhantakirti Muni, who advised her to worship Padmavathi Mathe with devotion. She prayed daily and, in time, became pregnant.',
      'I wish for a son as well.',
      'At the Muni’s advice, Shriyaladevi prayed to Mathe and conceived.',
    ),
    (
      'The crane’s flight',
      'One night the queen dreamed that a crane broke away from a flock of birds and flew toward a lake. The next morning she told the Muni. He foretold that she would have a brave and wise son. At sixteen, however, the boy would face great danger and have to leave Mathura to settle elsewhere.',
      'In a dream, a crane left its flock.',
      'The Muni foretold a brave, wise son who would flee Mathura at sixteen.',
    ),
    (
      'A birth and a promise',
      'A few months later Shriyaladevi gave birth to a boy, and the royal couple named him Jinadatta. On a visit to the forest, Sakararaya met the daughter of a hunters’ leader and wished to marry her. He promised her father that a son born to her would inherit the throne. After the wedding he gave her a palace of her own.',
      'The king and queen named their son Jinadatta.',
      'The king promised the throne to his second wife’s future son.',
    ),
    (
      'The second palace',
      'The second queen gave birth to a son named Maridatta. Sakararaya, who had long been vegetarian, began visiting her palace often after the boy’s birth. She served him meat dishes there, and he gradually grew fond of them.',
      'Her son was named Maridatta.',
      'The king grew fond of meat.',
    ),
    (
      'The cook’s secret',
      'One day the cook could find no meat. Afraid of angering the king, he prepared a dish using flesh from a person who had already died. The king liked the meal. Even after the cook admitted what he had done, Sakararaya ordered him to serve the same dish again.',
      'The cook used flesh from someone already dead.',
      'The cook confessed. The king demanded more.',
    ),
    (
      'The secret signal',
      'The king and cook agreed on a signal. The cook was to kill whoever came to the kitchen carrying lemons from the king. Soon, children in Mathura began to disappear one by one. Their families were frantic and had no idea where the children had gone.',
      'Lemons told the cook to kill their bearer.',
      'Children began to disappear from Mathura.',
    ),
    (
      'The disputed coronation',
      'As unrest grew in Mathura, the ministers advised the king to crown Jinadatta, and he agreed. Hearing the news, the second queen reminded him of his promise to Maridatta. She accused Jinadatta of plotting a rebellion against his father.',
      'The ministers chose Jinadatta. The king agreed.',
      'You promised Maridatta the throne! Jinadatta plots against you.',
    ),
    (
      'The basket of lemons',
      'Sakararaya believed the accusation and decided to have Jinadatta killed. He handed him lemons to take to the palace kitchen. Jinadatta knew nothing of the signal. On the way, his younger brother Maridatta offered to deliver them and took the lemons from him.',
      'The king sent Jinadatta to the kitchen with lemons.',
      'I’ll take them to the kitchen, brother.',
    ),
    (
      'The plot turns',
      'When Maridatta arrived with the lemons, the cook acted on the secret signal. Maridatta lost his life in the plot meant for his brother. When Sakararaya learned what had happened, he angrily ordered his soldiers to pursue and kill Jinadatta.',
      'Maridatta died in the plot meant for Jinadatta.',
      'The furious king sent soldiers to kill Jinadatta.',
    ),
    (
      'Leaving Mathura',
      'When Shriyaladevi heard the news, she took her son to Siddhantakirti Muni. The Muni told Jinadatta to take the idol of Padmavathi Mathe and leave Mathura at once. Jinadatta took the idol, mounted his horse and rode south.',
      'The Muni told Jinadatta to leave Mathura at once with Mathe’s idol.',
      'Jinadatta rode south with the idol.',
    ),
    (
      'The dream at Hombuja',
      'When the soldiers drew near, Jinadatta showed them the idol as the Muni had instructed. They stopped pursuing him. At Hombuja he rested under a Lakki tree and fell asleep. Padmavathi Mathe appeared in a dream and told him to install her idol there and make Hombuja his capital. She said that iron would turn to gold when it touched the idol’s feet.',
      'The soldiers halted when he showed them the idol.',
      'In the dream, Mathe told him to install her idol at Hombuja and make it his capital. Iron touching the idol’s feet would turn to gold.',
    ),
    (
      'A capital and two temples',
      'At dawn Jinadatta touched the iron bit of his horse’s bridle to the idol’s feet. Before his eyes the iron turned to gold. He went on to establish his capital at Hombuja and build temples to Padmavathi Mathe and Lord Parshvanatha.',
      'At the idol’s feet, iron turned to gold.',
      'His new capital, Hombuja, had temples for Mathe and Parshvanatha.',
    ),
    (
      'Two pearls',
      'Years later, two pearls were found in the pond beside the temple. One gleamed and the other bore a small blemish. Jinadatta Raya had two nose ornaments made. He gave the shining pearl to his queen and offered the blemished one to Padmavathi Mathe.',
      'Two pearls were found. Only one was flawless.',
      'The queen got the bright pearl. Mathe received the blemished one.',
    ),
    (
      'The pearl on the idol',
      'The next day, Jinadatta Raya was astonished to see the shining pearl on the idol. It was the very ornament he had given the queen. Realizing his mistake, he folded his hands and wept. “Mother, I was wrong. I failed your test. Please forgive me.”',
      'The next day, the idol wore the queen’s bright pearl.',
      'Mother, I failed your test. Please forgive me.',
    ),
    (
      'Padmavathi Mathe’s message',
      'The goddess told him, “My child, times have changed. This idol that turns iron to gold will go into the well beside the temple. Install another idol of me here. I will remain here and fulfil the wishes of those who pray with devotion. The Lakki tree will never wither, and the pond will never dry up.” Jinadatta installed another idol as she asked.',
      'Mathe said the gold-making idol would enter the temple well. The Lakki tree would never wither and the pond would never dry up.',
      'As Mathe instructed, Jinadatta installed another idol. She promised to stay and fulfil the wishes of those who pray with devotion.',
    ),
    (
      'Muttina Kere',
      'The pond where the two pearls were found came to be called Muttina Kere, the Pearl Pond.\n\nThe story teaches that unchecked desires can lead to harm. Sincere devotion calls for humility and the courage to admit and correct our mistakes.',
      'The pond was named Muttina Kere, the Pearl Pond.',
      'Rein in harmful desires. Admit your mistakes and make amends.',
    ),
  ],
);
