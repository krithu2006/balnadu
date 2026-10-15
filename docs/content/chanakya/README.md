# Balnadu — Chanakya Rishi / ಚಾಣಕ್ಯ ಋಷಿ

**Source of truth:** uploaded `Chanakya final(1).docx` (41 numbered Kannada narrative pages and its concluding moral).

**Deliverables:** story in KN/EN/HI; real comic script in KN/HI/EN with concise captions and character dialogue; separate full image-generation prompts; structured JSON manifest.

## Editorial decisions

1. **Exact structural coverage:** 41 narrative pages remain 41 Story Mode pages. The Comic has exactly 41 two-panel image pages, with each comic page mapping to the same numbered source page for dependable sequence/QA. A distinct moral follows narrative page 41.
2. **Kannada:** inherited from the Word document with only paragraph joining, not rewritten. English and Hindi are readable translations; no outside plot details are treated as source facts.
3. **All story pages illustrated:** the latest request explicitly asks for an illustration on each story page (41 story JPEGs). This means considerable new artwork; skip none in this version.
4. **Comic has much less text:** one short caption per panel plus optional brief speaker dialogue. No speech bubble is required when nobody speaks. Captions should not restate the dialogue.
5. **Images:** prompts only; no JPEGs are created by this package. Layout positions are suggested and must be validated against actual rendered images.
6. **Traditional / sensitive source material:** keep the Kapi murder, imprisonment, infant’s tooth filing, staged political removal, alchemy story, poisoned food, deaths and burning non-graphic and non-instructional for children. These episodes are part of the source, not endorsement.
7. **Important ending:** Chanakya is said to be reborn as a celestial in *Sarvartha Vimana of Sanatkumara Kalpa*, NOT to attain moksha at this moment.
8. **Name distinction:** Chandrabhukta and Bindusagara are the **document’s names**. Do not silently replace with names from alternative historical versions. Kapi/Vishvasena is Subandhu’s father. Chandramati serves as Mahapadma’s chief queen and later Chandrabhukta’s chief queen as the supplied document states.
9. **Facial/clothing designs:** prompt bible supplies creative *art-direction proposals* since the document does not give facial identity, height, skin tone or wardrobe specifics; these are not claims sourced from the Word document.

## Files

- `chanakya_story_kn.md` — source-faithful Kannada Story Mode, including moral.
- `chanakya_story_en.md` — English Story Mode and moral.
- `chanakya_story_hi.md` — Hindi Story Mode and moral.
- `chanakya_comic_kn_hi_en.md` — 41 pages, exactly two panels each, trilingual speech/captions, placement notes.
- `chanakya_image_generation_prompts.md` — 41 individual story and 41 comic self-contained prompts plus thumbnail, banner, cover, hero and moral.
- `chanakya_manifest.json` — structured page and asset alignment for implementation.
- `source_coverage.md` — complete source-page to Story/Comic mapping.

## Terms / People

| Kannada source | English | Hindi | Note |
|---|---|---|---|
| ಚಾಣಕ್ಯ | Chanakya | चाणक्य | statesman, later Digambara Jain monk |
| ಕಾಪಿ / ವಿಶ್ವಸೇನ | Kapi / Vishvasena | कापि / विश्वसेन | father of Subandhu |
| ಸುಬಂಧು | Subandhu | सुबंधु | Kapi’s son, minister and antagonist |
| ಪದ್ಮ | Padma | पद्म | Nanda king, Mahapadma’s father |
| ಸುಂದರಿ | Sundari | सुंदरी | Padma’s chief queen |
| ಮಹಾಪದ್ಮ | Mahapadma | महापद्म | Padma’s son, later king |
| ವಸಂತಕ | Vasantaka | वसंतक | gardener; also source describes a Jain lay follower/astrologer |
| ಶಕಟಾಳ | Shakatala | शकटाल | father of Nandavati and Yashomati |
| ನಂದವತಿ | Nandavati | नंदवती | Subandhu’s wife |
| ಯಶೋಮತಿ | Yashomati | यशोमती | Chanakya’s wife |
| ಸೋಮಶರ್ಮ / ಕಪಿಳೆ | Somasharma / Kapile | सोमशर्म / कपिले | Chanakya’s parents |
| ಕುಮುದ / ಮಂದೆ | Kumuda / Mande | कुमुद / मंदे | ruler and queen of Mahodaka |
| ಚಂದ್ರಭುಕ್ತ | Chandrabhukta | चंद्रभुक्त | raised by Chanakya, then king |
| ಚಂದ್ರಮತಿ | Chandramati | चंद्रमती | chief queen in two successive reigns per document |
| ಬಿಂದುಸಾಗರ | Bindusagara | बिंदुसागर | successor king |
| ಮತಿವರ ಆಚಾರ್ಯ | Acharya Mativara | आचार्य मतिवर | Chanakya’s Jain initiation teacher |
| ಸಿದ್ಧರಸ | Siddharasa | सिद्धरस | traditional account, not science |
| ಸಂಯಮ / ಸಮಭಾವ | Restraint / equanimity | संयम / समभाव | Jain ethical terms |
| ರತ್ನತ್ರಯ | Three Jewels | रत्नत्रय | right faith, knowledge and conduct |
| ಸನತ್ಕುಮಾರ ಕಲ್ಪ | Sanatkumara Kalpa | सनत्कुमार कल्प | source says celestial rebirth |
| ಸರ್ವಾರ್ಥ ವಿಮಾನ | Sarvartha Vimana | सर्वार्थ विमान | place of rebirth per document |

## Image generation workflow

Approve content and terminology first. Generate 41 comic illustrations and 41 Story Mode images with the separate prompt file; verify original art for captions/dialogue safe zones; then update Flutter metadata with a separate Codex task. Avoid editing original existing Chanakya production assets until replacement images are reviewed.
