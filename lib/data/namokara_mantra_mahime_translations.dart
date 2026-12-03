typedef NamokaraCopy = ({
  String title,
  String shortTitle,
  String subtitle,
  String cardCaption,
  List<(String, String)> story,
  List<(String, String, String)> comic,
});

NamokaraCopy namokaraTextFor(String language) => switch (language) {
  'kn' => _kn,
  'hi' => _hi,
  _ => _en,
};

const NamokaraCopy _en = (
  title: "The Glory of the Namokara Mantra",
  shortTitle: "Navkar Mantra",
  subtitle:
      "Sakalabhushana Kevali tells the story of King Sugriva’s past lives.",
  cardCaption: "A merchant recites the Namokara Mantra to a fallen bull.",
  story: [
    (
      "In the garden",
      "One day Ramachandra and Lakshmana went with King Vibhishana to their garden outside the town for darshan of Sakalabhushana Kevali. They worshipped Kevali Bhagavan and listened to his religious discourse. Then Vibhishana asked Kevali Bhagavan to tell them the story of King Sugriva, who was very dear to Ramachandra. Kevali Bhagavan began to tell the story of Sugriva’s past lives.",
    ),
    (
      "The bulls of Shreshthapura",
      "King Bhatrubhaya ruled the city of Shreshthapura. His queen was Shridatta. A merchant named Padmaruchi lived in the same capital. One day, after going to a Jain temple for darshan of the Jina, he was on his way home when he saw two bulls fighting in the street. One of them was badly injured and fell to the ground before his eyes.",
    ),
    (
      "The bull’s next birth",
      "Realizing that the bull was about to die, Padmaruchi recited the Namokara Mantra into its ear. After the bull died, through the power of the mantra, its soul was reborn as Vrishabhadhwaja, the son of Queen Shridatta. He grew like the moon waxing to fullness, and in time he became king.",
    ),
    (
      "A memory of a past life",
      "One day King Vrishabhadhwaja was riding an elephant through the capital when he came to the place where the bull had died. He immediately fainted. He experienced Jatismarana, the recollection of a past life, and what had happened in his previous birth came back to him. When he regained consciousness, he quietly went home.",
    ),
    (
      "A new Jain temple",
      "To find the person who had recited the Namokara Mantra, the king had a new Jain temple built. On one side he placed a figure of a bull lying on the ground and another figure showing someone reciting the Namokara Mantra into its ear. He stationed an observant attendant beside the figures and ordered him to bring before him anyone who looked at them with astonishment.",
    ),
    (
      "Padmaruchi recognizes the scene",
      "One day the merchant Padmaruchi visited the temple. When he saw the figures, he was startled. The attendant brought him before the king, who asked why the sight of the figures had astonished him.\n\nPadmaruchi said, “Once I recited the Namokara Mantra into the ear of a fallen bull just like that one. Seeing these figures brought that incident back to me. That is why I was astonished.”",
    ),
    (
      "The king honours Padmaruchi",
      "When the king heard this, he told Padmaruchi who he was and revealed that he himself had been that bull. He then honoured Padmaruchi with clothes and ornaments.",
    ),
    (
      "Sugriva and the moral",
      "King Vrishabhadhwaja went on to experience happiness in celestial and human births. In time, he was born as King Sugriva.\n\nMoral of the original story\n\nThrough the power of the Namokara Mantra, even an animal attained an exalted state. Why, then, should we not be able to attain liberation?",
    ),
  ],
  comic: [
    (
      "In the garden",
      "Outside town, Ramachandra, Lakshmana and Vibhishana worshipped Sakalabhushana Kevali and heard his discourse.",
      "Please tell us of Sugriva, who is so dear to Ramachandra.",
    ),
    (
      "The bulls of Shreshthapura",
      "Kevali told of Shreshthapura’s King Bhatrubhaya and Queen Shridatta. Leaving a Jain temple, Padmaruchi saw two bulls fight.",
      "An injured bull fell. Padmaruchi recited the Namokara Mantra into its ear as it lay dying.",
    ),
    (
      "The bull’s next birth",
      "The bull died and was reborn as Shridatta’s son Vrishabhadhwaja, who grew up to rule.",
      "He fainted where the bull died. Jatismarana brought back his past life.",
    ),
    (
      "A new Jain temple",
      "He recovered and went home. To find the person who recited the mantra, he built a Jain temple.",
      "Watch these figures. Bring me anyone who looks at them in astonishment.",
    ),
    (
      "Padmaruchi recognizes the scene",
      "Padmaruchi recognized the figures. The attendant took him to the king, who asked why he was startled.",
      "I once recited the Namokara Mantra into the ear of a fallen bull like that one.",
    ),
    (
      "The king honours Padmaruchi",
      "I was that very bull in my past life.",
      "The king honoured Padmaruchi with clothes and ornaments. Vrishabhadhwaja later knew happiness in celestial and human births.",
    ),
    (
      "Sugriva and the moral",
      "After happy celestial and human lives, Vrishabhadhwaja was born as King Sugriva.",
      "Through the power of the Namokara Mantra, even an animal attained an exalted state. Why, then, should we not attain liberation?",
    ),
  ],
);

const NamokaraCopy _kn = (
  title: "ಣಮೋಕಾರ ಮಂತ್ರದ ಮಹಿಮೆ",
  shortTitle: "ಣಮೋಕಾರ ಮಂತ್ರ",
  subtitle: "ಸಕಲಭೂಷಣ ಕೇವಲಿಯವರು ಹೇಳಿದ ಸುಗ್ರೀವರಾಜನ ಪೂರ್ವಜನ್ಮಗಳ ಕಥೆ.",
  cardCaption:
      "ಪದ್ಮರುಚಿ ಶ್ರೇಷ್ಠಿಯು ಬಿದ್ದ ಎತ್ತಿನ ಕಿವಿಯಲ್ಲಿ ಣಮೋಕಾರ ಮಂತ್ರವನ್ನು ನುಡಿಯುತ್ತಾನೆ.",
  story: [
    (
      "ಉದ್ಯಾನದಲ್ಲಿ",
      "ಒಂದು ದಿನ ರಾಮಚಂದ್ರನೂ ಲಕ್ಷ್ಮಣನೂ ವಿಭೀಷಣರಾಜನಿಂದ ಕೂಡಿಕೊಂಡು ಊರಹೊರಗಿನ ತಮ್ಮ ಉದ್ಯಾನದಲ್ಲಿರುವ ಸಕಲಭೂಷಣ ಕೇವಲಿಯವರ ದರ್ಶನಕ್ಕಾಗಿ ಹೋಗಿದ್ದರು. ಕೇವಲೀಭಗವಾನರನ್ನು ಪೂಜಿಸಿದ ಬಳಿಕ ಅವರಿಂದ ಧರ್ಮೋಪದೇಶವನ್ನು ಕೇಳಿದರು. ಆ ಮೇಲೆ ವಿಭೀಷಣನು ರಾಮಚಂದ್ರನಿಗೆ ಪರಮ ಪ್ರಿಯನಾದ ಸುಗ್ರೀವರಾಜನ ಕಥೆಯನ್ನು ಹೇಳಬೇಕೆಂದು, ಕೇವಲೀ ಭಗವಾನರನ್ನು ಪ್ರಾರ್ಥಿಸಿದನು. ಆಗ ಅವರು ಸುಗ್ರೀವರಾಜನ ಕಥೆಯನ್ನು ಹೇಳತೊಡಗಿದರು.",
    ),
    (
      "ಶ್ರೇಷ್ಠಪುರದ ಎತ್ತುಗಳು",
      "ಶ್ರೇಷ್ಠಪುರ ಎಂಬ ಪಟ್ಟಣದಲ್ಲಿ ಭತ್ರುಭಾಯ ಎಂಬ ರಾಜನು ರಾಜ್ಯವಾಳುತ್ತಿದ್ದನು. ಆತನ ರಾಣಿಯ ಹೆಸರು ಶ್ರೀದತ್ತೆಯು. ಇದೇ ರಾಜಧಾನಿಯಲ್ಲಿ ಪದ್ಮರುಚಿ ಎಂಬ ಶ್ರೇಷ್ಠಿ (ಶೇಠ) ನಿದ್ದನು. ಒಂದು ದಿವಸ ಅವನು ಜಿನಮಂದಿರದಿಂದ ಜಿನೇಶ್ವರನ ದರ್ಶನ ತೆಗೆದುಕೊಂಡು ಮರಳಿ ಮನೆಗೆ ಬರುತ್ತಿದ್ದನು. ಬೀದಿಯಲ್ಲಿ ಎರಡು ಎತ್ತುಗಳು ಕಾದಾಡುವುದನ್ನು ಅವನು ಕಂಡನು. ಒಂದು ಎತ್ತಿಗೆ ಬಹಳ ಗಾಯವಾದದ್ದರಿಂದ ಅದು ನೋಡ ನೋಡುತ್ತಿರುವಲ್ಲಿ ನೆಲಕ್ಕುರುಳಿತು.",
    ),
    (
      "ಎತ್ತಿನ ಮರುಜನ್ಮ",
      "ಇನ್ನು ಈ ಎತ್ತು ಸಾಯುತ್ತದೆಂದು ತಿಳಿದು ಪದ್ಮರುಚಿಯು ಆ ಎತ್ತಿನ ಕಿವಿಯಲ್ಲಿ ‘ಣಮೋಕಾರ’ ಮಂತ್ರವನ್ನು ನುಡಿದನು. ಮುಂದೆ ಸತ್ತ ಎತ್ತಿನ ಜೀವಾತ್ಮನು ಆ ಮಂತ್ರಪ್ರಭಾವದಿಂದ ಶ್ರೀದತ್ತ ರಾಣಿಯ ಹೊಟ್ಟೆಯಲ್ಲಿ ವೃಷಭಧ್ವಜ ಎಂಬ ಹೆಸರುಳ್ಳ ಮಗನಾಗಿ ಹುಟ್ಟಿ ಬಂದನು; ಮುಂದೆ ಅವನು ಹುಣ್ಣಮೆಯ ಚಂದ್ರನಂತೆ ಬೆಳೆದು ರಾಜ್ಯವಾಳತೊಡಗಿದನು.",
    ),
    (
      "ಪೂರ್ವಜನ್ಮದ ನೆನಪು",
      "ಒಂದು ದಿವಸ ವೃಷಭಧ್ವಜರಾಜನು ಆನೆಯ ಮೇಲೆ ಕುಳಿತು ರಾಜಧಾನಿಯಲ್ಲಿ ಅಡ್ಡಾಡುತ್ತಿರುವಾಗ ಮೊದಲು ಎತ್ತು ಸತ್ತ ಸ್ಥಳಕ್ಕೆ ಬಂದನು. ಕೂಡಲೆ ಅವನು ಮೂರ್ಛೆ ಹೋದನು. ಆಗ ಅವನಿಗೆ ಜಾತಿಸ್ಮರಣವಾಯಿತು. ಅದರಿಂದ ಪೂರ್ವಜನ್ಮದ ಸಂಗತಿಯು ಅವನ ಲಕ್ಷ್ಯದಲ್ಲಿ ಬಂತು. ಬಳಿಕ ಮೂರ್ಛೆ ತಿಳಿದೆದ್ದು ಸುಮ್ಮನೆ ಮನೆಗೆ ಹೋದನು.",
    ),
    (
      "ಹೊಸ ಜಿನಮಂದಿರ",
      "‘ಣಮೋಕಾರ’ ಮಂತ್ರವನ್ನು ನುಡಿದವನನ್ನು ಶೋಧಿಸುವುದಕ್ಕಾಗಿ ಒಂದು ಹೊಸ ಜಿನಮಂದಿರವನ್ನು ಕಟ್ಟಿಸಿದನು. ಮತ್ತು ಅದರಲ್ಲಿ ಒಂದು ಬದಿಗೆ ನೆಲಕ್ಕೆ ಬಿದ್ದ ಎತ್ತಿನಮೂರ್ತಿಯನ್ನು ಸಿದ್ಧಪಡಿಸಿದನು. ಹಾಗೂ ಅದರ ಕಿವಿಯಲ್ಲಿ ಒಬ್ಬನು ‘ಣಮೋಕಾರ’ ಮಂತ್ರವನ್ನು ನುಡಿಯುವಂತೆ ತೋರಿಸಿದನು. ಈ ಎರಡು ಮೂರ್ತಿಗಳ ಬಳಿಯಲ್ಲಿ ಒಬ್ಬ ಚತುರನಾದ ಮನುಷ್ಯನನ್ನು ಕೂಡ್ರಿಸಿ, ಈ ಚಿತ್ರಗಳ ಕಡೆಗೆ ಯಾವನು ಆಶ್ಚರ್ಯದಿಂದ ನೋಡುತ್ತಾನೋ ಅವನನ್ನು ನನ್ನ ಬಳಿಗೆ ಕರೆದುಕೊಂಡು ಬರಬೇಕು ಎಂದು ಆಜ್ಞೆ ಮಾಡಿದನು.",
    ),
    (
      "ಪದ್ಮರುಚಿಗೆ ನೆನಪಾದ ಘಟನೆ",
      "ಒಂದು ದಿವಸ ಪದ್ಮರುಚಿಶ್ರೇಷ್ಠಿಯು ಆ ಮಂದಿರಕ್ಕೆ ಹೋಗಿದ್ದನು. ಅವನು ಆ ಚಿತ್ರಗಳನ್ನು ನೋಡಿ, ಬೆದರಿ ಬಿಟ್ಟನು. ಆಗ ಅಲ್ಲಿ ಕಾವಲಿಕೊಂಡಿದ್ದ ಮನುಷ್ಯನು ಪದ್ಮರುಚಿಯನ್ನು ರಾಜನ ಬಳಿಗೆ ಕರತಂದನು. ರಾಜನು ಪದ್ಮರುಚಿಗೆ—ನೀವು ಈ ಚಿತ್ರಗಳನ್ನು ನೋಡಿ, ಆಶ್ಚರ್ಯಪಟ್ಟುದಕ್ಕೆ ಕಾರಣವೇನೆಂದು ಕೇಳಿದನು.\n\nಆಗ ಪದ್ಮರುಚಿಯು—ನಾನು ಹಿಂದಕ್ಕೊಮ್ಮೆ, ಇದೇ ಪ್ರಕಾರ ಬಿದ್ದುಕೊಂಡ ಎತ್ತಿನ ಕಿವಿಯಲ್ಲಿ ಣಮೋಕಾರಮಂತ್ರವನ್ನು ನುಡಿದಿದ್ದೆನು. ಆ ಚಿತ್ರಗಳನ್ನು ನೋಡಿದ ನನಗೆ ಹಿಂದಿನ ಸಂಗತಿಯು ಸ್ಮರಣವಾದ್ದರಿಂದ ನಾನು ಆಶ್ಚರ್ಯಗೊಂಡೆನು.",
    ),
    (
      "ಪದ್ಮರುಚಿಗೆ ಸತ್ಕಾರ",
      "ಈ ಸಂಗತಿಯನ್ನು ಕೇಳಿ, ರಾಜನು ಪದ್ಮರುಚಿಗೆ ತನ್ನ ಪರಿಚಯವನ್ನು ಮಾಡಿಕೊಟ್ಟನು ಮತ್ತು ಆ ಎತ್ತಿನ ಜೀವವು ತಾನೇ ಎಂದು ಹೇಳಿದನು. ಬಳಿಕ ಪದ್ಮರುಚಿಯನ್ನು ವಸ್ತ್ರಾಲಂಕಾರಗಳಿಂದ ಸತ್ಕರಿಸಿದನು.",
    ),
    (
      "ಸುಗ್ರೀವರಾಜ ಮತ್ತು ಕಥೆಯ ನೀತಿ",
      "ಮುಂದೆ ಆ ವೃಷಭಧ್ವಜರಾಜನೇ ದೇವಗತಿಯಲ್ಲಿಯೂ ಮತ್ತು ಮನುಷ್ಯಗತಿಯಲ್ಲಿಯೂ ಸುಖಗಳನ್ನು ಅನುಭವಿಸಿ, ಸುಗ್ರೀವರಾಜನಾಗಿ ಹುಟ್ಟಿದನು.\n\nಮೂಲ ಕಥೆಯ ನೀತಿ\n\nಣಮೋಕಾರಮಂತ್ರದ ಪ್ರಭಾವದಿಂದ ಒಂದು ಪಶುವು ಉಚ್ಚ ಪದವಿಯನ್ನು ಹೊಂದಿತು. ಅಂದಮೇಲೆ ನಾವು ಯಾಕೆ ಮುಕ್ತರಾಗಲಿಕ್ಕಿಲ್ಲ?",
    ),
  ],
  comic: [
    (
      "ಉದ್ಯಾನದಲ್ಲಿ",
      "ಊರಹೊರಗೆ ರಾಮಚಂದ್ರ, ಲಕ್ಷ್ಮಣ ಮತ್ತು ವಿಭೀಷಣರು ಸಕಲಭೂಷಣ ಕೇವಲಿಯವರನ್ನು ಪೂಜಿಸಿ ಧರ್ಮೋಪದೇಶ ಕೇಳಿದರು.",
      "ರಾಮಚಂದ್ರನಿಗೆ ಪರಮ ಪ್ರಿಯನಾದ ಸುಗ್ರೀವರಾಜನ ಕಥೆಯನ್ನು ಹೇಳಿ.",
    ),
    (
      "ಶ್ರೇಷ್ಠಪುರದ ಎತ್ತುಗಳು",
      "ಶ್ರೇಷ್ಠಪುರದ ರಾಜ ಭತ್ರುಭಾಯ, ರಾಣಿ ಶ್ರೀದತ್ತೆ. ಜಿನಮಂದಿರದಿಂದ ಮರಳಿದ ಪದ್ಮರುಚಿಗೆ ಎರಡು ಎತ್ತುಗಳ ಕಾದಾಟ ಕಂಡಿತು.",
      "ಗಾಯಗೊಂಡ ಎತ್ತು ಬಿದ್ದಿತು. ಸಾಯುತ್ತಿದ್ದ ಅದರ ಕಿವಿಯಲ್ಲಿ ಪದ್ಮರುಚಿ ಣಮೋಕಾರ ಮಂತ್ರ ನುಡಿದನು.",
    ),
    (
      "ಎತ್ತಿನ ಮರುಜನ್ಮ",
      "ಎತ್ತು ಸತ್ತು ಶ್ರೀದತ್ತೆಯ ಮಗ ವೃಷಭಧ್ವಜನಾಗಿ ಹುಟ್ಟಿತು. ಅವನು ಬೆಳೆದು ರಾಜನಾದನು.",
      "ಎತ್ತು ಸತ್ತ ಸ್ಥಳದಲ್ಲಿ ರಾಜ ಮೂರ್ಛೆ ಹೋದನು. ಜಾತಿಸ್ಮರಣದಿಂದ ಪೂರ್ವಜನ್ಮ ನೆನಪಾಯಿತು.",
    ),
    (
      "ಹೊಸ ಜಿನಮಂದಿರ",
      "ಎಚ್ಚರಗೊಂಡು ಮನೆಗೆ ಹೋದನು. ಮಂತ್ರ ನುಡಿದವನನ್ನು ಹುಡುಕಲು ಜಿನಮಂದಿರ ಕಟ್ಟಿಸಿದನು.",
      "ಈ ಮೂರ್ತಿಗಳನ್ನು ನೋಡಿ ಆಶ್ಚರ್ಯಪಡುವವರನ್ನು ನನ್ನ ಬಳಿಗೆ ಕರೆದುಕೊಂಡು ಬಾ.",
    ),
    (
      "ಪದ್ಮರುಚಿಗೆ ನೆನಪಾದ ಘಟನೆ",
      "ಪದ್ಮರುಚಿ ಮೂರ್ತಿಗಳನ್ನು ಗುರುತಿಸಿದನು. ಕಾವಲುಗಾರ ರಾಜನ ಬಳಿಗೆ ಕರೆತಂದನು. ರಾಜ ಆಶ್ಚರ್ಯಕ್ಕೆ ಕಾರಣ ಕೇಳಿದನು.",
      "ಒಮ್ಮೆ ಹೀಗೆಯೇ ಬಿದ್ದ ಎತ್ತಿನ ಕಿವಿಯಲ್ಲಿ ಣಮೋಕಾರ ಮಂತ್ರವನ್ನು ನುಡಿದಿದ್ದೆನು.",
    ),
    (
      "ಪದ್ಮರುಚಿಗೆ ಸತ್ಕಾರ",
      "ಹಿಂದಿನ ಜನ್ಮದಲ್ಲಿ ಆ ಎತ್ತು ನಾನೇ.",
      "ರಾಜನು ಪದ್ಮರುಚಿಯನ್ನು ವಸ್ತ್ರಾಲಂಕಾರಗಳಿಂದ ಸತ್ಕರಿಸಿದನು. ವೃಷಭಧ್ವಜನು ದೇವಗತಿಯಲ್ಲಿ ಮತ್ತು ಮನುಷ್ಯಗತಿಯಲ್ಲಿ ಸುಖ ಅನುಭವಿಸಿದನು.",
    ),
    (
      "ಸುಗ್ರೀವರಾಜ ಮತ್ತು ಕಥೆಯ ನೀತಿ",
      "ದೇವ ಮತ್ತು ಮಾನವ ಜನ್ಮಗಳಲ್ಲಿ ಸುಖ ಕಂಡ ವೃಷಭಧ್ವಜನು ಮುಂದೆ ಸುಗ್ರೀವರಾಜನಾಗಿ ಹುಟ್ಟಿದನು.",
      "ಣಮೋಕಾರಮಂತ್ರದ ಪ್ರಭಾವದಿಂದ ಒಂದು ಪಶುವು ಉಚ್ಚ ಪದವಿಯನ್ನು ಹೊಂದಿತು. ಅಂದಮೇಲೆ ನಾವು ಯಾಕೆ ಮುಕ್ತರಾಗಲಿಕ್ಕಿಲ್ಲ?",
    ),
  ],
);

const NamokaraCopy _hi = (
  title: "णमोकार मंत्र की महिमा",
  shortTitle: "णमोकार मंत्र",
  subtitle: "सकलभूषण केवली से सुनिए राजा सुग्रीव के पूर्वजन्मों की कथा।",
  cardCaption: "सेठ पद्मरुचि गिरे हुए बैल के कान में णमोकार मंत्र सुनाते हैं।",
  story: [
    (
      "उद्यान में",
      "एक दिन रामचंद्र और लक्ष्मण राजा विभीषण के साथ नगर के बाहर अपने उद्यान में सकलभूषण केवली के दर्शन करने गए। उन्होंने केवली भगवान की पूजा की और उनसे धर्मोपदेश सुना। फिर विभीषण ने केवली भगवान से विनती की कि वे रामचंद्र के परम प्रिय राजा सुग्रीव की कथा सुनाएँ। तब केवली भगवान ने सुग्रीव के पूर्वजन्मों की कथा कहनी शुरू की।",
    ),
    (
      "श्रेष्ठपुर के बैल",
      "श्रेष्ठपुर नगर में राजा भत्रुभाय राज्य करते थे। उनकी रानी का नाम श्रीदत्ता था। उसी राजधानी में पद्मरुचि नाम के एक सेठ रहते थे। एक दिन वे जिनमंदिर में जिनेश्वर के दर्शन करके घर लौट रहे थे। रास्ते में उन्होंने दो बैलों को लड़ते देखा। उनमें से एक को गहरी चोट लगी और वह उनके देखते-देखते ज़मीन पर गिर पड़ा।",
    ),
    (
      "बैल का अगला जन्म",
      "पद्मरुचि समझ गए कि बैल अब मरने वाला है। उन्होंने उसके कान में णमोकार मंत्र सुनाया। बैल की मृत्यु के बाद मंत्र के प्रभाव से उसकी आत्मा ने रानी श्रीदत्ता के गर्भ से वृषभध्वज नाम के पुत्र के रूप में जन्म लिया। वह बढ़ते हुए चाँद की तरह फलता-फूलता गया और आगे चलकर राज्य करने लगा।",
    ),
    (
      "पूर्वजन्म की स्मृति",
      "एक दिन राजा वृषभध्वज हाथी पर बैठकर राजधानी में घूम रहे थे। वे उस स्थान पर पहुँचे जहाँ बैल की मृत्यु हुई थी। वहाँ पहुँचते ही वे मूर्छित हो गए। तब उन्हें जातिस्मरण हुआ और पूर्वजन्म की घटना याद आ गई। होश आने पर वे चुपचाप घर लौट गए।",
    ),
    (
      "नया जिनमंदिर",
      "णमोकार मंत्र सुनाने वाले व्यक्ति को खोजने के लिए राजा ने एक नया जिनमंदिर बनवाया। मंदिर के एक ओर उन्होंने ज़मीन पर गिरे हुए बैल की एक मूर्ति बनवाई और उसके कान में णमोकार मंत्र सुनाते हुए व्यक्ति की दूसरी मूर्ति रखवाई। उन्होंने दोनों मूर्तियों के पास एक चतुर सेवक को बैठाया और आदेश दिया कि जो कोई उन्हें आश्चर्य से देखे, उसे उनके पास ले आए।",
    ),
    (
      "पद्मरुचि को घटना याद आई",
      "एक दिन सेठ पद्मरुचि उस मंदिर में गए। मूर्तियाँ देखकर वे चौंक गए। वहाँ पहरा दे रहे सेवक ने उन्हें राजा के सामने उपस्थित किया। राजा ने उनसे पूछा कि मूर्तियाँ देखकर उन्हें आश्चर्य क्यों हुआ।\n\nपद्मरुचि ने कहा, “एक बार मैंने भी इसी तरह गिरे हुए एक बैल के कान में णमोकार मंत्र सुनाया था। इन मूर्तियों को देखकर मुझे वह घटना याद आ गई। इसीलिए मैं चकित रह गया।”",
    ),
    (
      "पद्मरुचि का सम्मान",
      "यह सुनकर राजा ने पद्मरुचि को अपना परिचय दिया और बताया कि पूर्वजन्म में वे स्वयं वही बैल थे। फिर उन्होंने वस्त्र और आभूषण देकर पद्मरुचि का सम्मान किया।",
    ),
    (
      "सुग्रीव और कथा की सीख",
      "आगे चलकर राजा वृषभध्वज ने देवगति और मनुष्यगति में सुख भोगे। फिर उन्होंने राजा सुग्रीव के रूप में जन्म लिया।\n\nमूल कथा की सीख\n\nणमोकार मंत्र के प्रभाव से एक पशु ने भी उच्च पद प्राप्त किया। फिर हम मुक्ति क्यों नहीं प्राप्त कर सकते?",
    ),
  ],
  comic: [
    (
      "उद्यान में",
      "नगर के बाहर रामचंद्र, लक्ष्मण और विभीषण ने सकलभूषण केवली की पूजा की और उनका उपदेश सुना।",
      "रामचंद्र के परम प्रिय सुग्रीव की कथा सुनाइए।",
    ),
    (
      "श्रेष्ठपुर के बैल",
      "केवली ने श्रेष्ठपुर के राजा भत्रुभाय और रानी श्रीदत्ता की कथा कही। जिनमंदिर से लौटते पद्मरुचि ने दो बैलों को लड़ते देखा।",
      "एक घायल बैल गिर पड़ा। पद्मरुचि ने मरते हुए बैल के कान में णमोकार मंत्र सुनाया।",
    ),
    (
      "बैल का अगला जन्म",
      "बैल मरा और श्रीदत्ता के पुत्र वृषभध्वज के रूप में जन्मा। बड़ा होकर वह राजा बना।",
      "जहाँ बैल मरा था, वहाँ राजा मूर्छित हुए। जातिस्मरण से उन्हें पूर्वजन्म याद आया।",
    ),
    (
      "नया जिनमंदिर",
      "होश आने पर वे घर लौटे। मंत्र सुनाने वाले को खोजने के लिए उन्होंने जिनमंदिर बनवाया।",
      "इन मूर्तियों को देखकर जो चकित हो, उसे मेरे पास लाना।",
    ),
    (
      "पद्मरुचि को घटना याद आई",
      "पद्मरुचि ने दृश्य पहचान लिया। सेवक उन्हें राजा के पास लाया। राजा ने उनके आश्चर्य का कारण पूछा।",
      "एक बार मैंने ऐसे ही गिरे बैल के कान में णमोकार मंत्र सुनाया था।",
    ),
    (
      "पद्मरुचि का सम्मान",
      "पिछले जन्म में मैं ही वह बैल था।",
      "राजा ने पद्मरुचि को वस्त्र और आभूषण दिए। आगे वृषभध्वज ने देवगति और मनुष्यगति में सुख भोगे।",
    ),
    (
      "सुग्रीव और कथा की सीख",
      "वृषभध्वज देव और मनुष्य जन्मों में सुख भोगकर राजा सुग्रीव के रूप में जन्मे।",
      "णमोकार मंत्र के प्रभाव से एक पशु ने भी उच्च पद प्राप्त किया। फिर हम मुक्ति क्यों नहीं प्राप्त कर सकते?",
    ),
  ],
);
