"""Import the approved package without rewriting its three-language content.

Run with --stage to prepare reviewable Dart files without activating them.
Artwork is generated separately; this importer never fabricates images.
"""

import argparse
import json
import re
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LANGUAGES = ("en", "kn", "hi")


def dart(value):
    return json.dumps(value, ensure_ascii=False).replace("$", r"\$")


def validate(package, manifest):
    assert manifest["story_id"] == "chanakya_muni"
    assert manifest["narrative_pages"] == 41
    assert manifest["moral_page"] == manifest["moral"]["page"] == 42
    assert [p["page"] for p in manifest["pages"]] == list(range(1, 42))
    normalize = lambda text: re.sub(r"\s+", " ", text).strip()
    comic = (package / "chanakya_comic_kn_hi_en.md").read_text(encoding="utf-8")
    for code in LANGUAGES:
        story = normalize((package / f"chanakya_story_{code}.md").read_text(encoding="utf-8"))
        for page in manifest["pages"]:
            assert normalize(page["story_text"][code]) in story
            assert set(page["comic_panels"]) == {"top", "bottom"}
            for panel in page["comic_panels"].values():
                for field in ("caption", "dialogue"):
                    assert panel[f"{field}_{code}"] in comic
        assert normalize(manifest["moral"]["text"][code]) in story
    paths = [p[key] for p in manifest["pages"] for key in ("story_image", "comic_image")]
    paths += list(manifest["special_assets"].values()) + [manifest["moral"]["image"]]
    assert len(paths) == len(set(paths)) == 87
    assert all(p.startswith("assets/stories/chanakya_muni/") for p in paths)


def translations(manifest, original):
    # Keep the established card title/description and unrelated search labels.
    header = {
        "en": ("Chanakya Muni", "A wise minister who chose vairagya, meditation, and forgiveness."),
        "kn": ("ಚಾಣಕ್ಯ ಮುನಿ", "ವೈರಾಗ್ಯ, ಧ್ಯಾನ ಮತ್ತು ಕ್ಷಮೆಯನ್ನು ಆರಿಸಿದ ಜ್ಞಾನಿ ಮಂತ್ರಿಯ ಕಥೆ."),
        "hi": ("चाणक्य मुनि", "वैराग्य, ध्यान और क्षमा को अपनाने वाले ज्ञानी मंत्री की कथा।"),
    }
    speakers = {
        "Chanakya": ("Chanakya", "ಚಾಣಕ್ಯ", "चाणक्य"),
        "Subandhu": ("Subandhu", "ಸುಬಂಧು", "सुबंधु"),
        "Kapi": ("Kapi", "ಕಾಪಿ", "कापि"),
        "Vasantaka": ("Vasantaka", "ವಸಂತಕ", "वसंतक"),
        "Elderly woman": ("Elderly woman", "ಮುದುಕಿ", "वृद्धा"),
    }
    output = ["// Approved ZIP text, imported by tool/import_chanakya_content.py."]
    for language_index, code in enumerate(LANGUAGES):
        entries = {"chanakya_title": header[code][0], "chanakya_description": header[code][1]}
        for page in manifest["pages"]:
            n = page["page"]
            entries[f"chanakya_p{n}"] = page["story_text"][code]
            entries[f"chanakya_p{n}_title"] = page["story_title"][code]
            for side, short in (("top", "t"), ("bottom", "b")):
                panel = page["comic_panels"][side]
                key = f"chanakya_c{n}_{short}"
                entries[key] = panel[f"caption_{code}"]
                line = panel[f"dialogue_{code}"].strip()
                if line not in ("", "—", "–", "-"):
                    assert panel["speaker"] in speakers, panel["speaker"]
                    entries[f"{key}_d1"] = line
                    entries[f"{key}_d1_speaker"] = speakers[panel["speaker"]][language_index]
        entries["chanakya_p42"] = manifest["moral"]["text"][code]
        entries["chanakya_p42_title"] = manifest["moral"]["title"][code]
        output.append(f"const chanakya{code.upper()} = <String, String>{{")
        output += [f"  {dart(key)}: {dart(value)}," for key, value in entries.items()]
        output.append("};\n")
    output.append("Map<String, String> chanakyaTextFor(String languageCode) => switch (languageCode) {\n  'kn' => chanakyaKN,\n  'hi' => chanakyaHI,\n  _ => chanakyaEN,\n};\n")
    tags = original[original.index("const chanakyaTagsEN"):]
    new_labels = {
        "EN": ["Chandrabhukta", "Bindusagara", "Kapi / Vishvasena", "Padma", "Mahapadma", "Acharya Mativara", "Chandramati", "Yashomati"],
        "KN": ["ಚಂದ್ರಭುಕ್ತ", "ಬಿಂದುಸಾಗರ", "ಕಾಪಿ / ವಿಶ್ವಸೇನ", "ಪದ್ಮ", "ಮಹಾಪದ್ಮ", "ಮತಿವರ ಆಚಾರ್ಯ", "ಚಂದ್ರಮತಿ", "ಯಶೋಮತಿ"],
        "HI": ["चंद्रभुक्त", "बिंदुसागर", "कापि / विश्वसेन", "पद्म", "महापद्म", "आचार्य मतिवर", "चंद्रमती", "यशोमती"],
    }
    names = ["chandrabhukta", "bindusagara", "kapi", "padma", "mahapadma", "mativara", "chandramati", "yashomati"]
    for code, values in new_labels.items():
        anchor = f"const chanakyaTags{code} = <String, String>{{"
        section = tags.split(anchor)[1].split("};")[0]
        extra = "".join(f"  'char_{name}': {dart(label)},\n" for name, label in zip(names, values) if f"'char_{name}'" not in section and f'"char_{name}"' not in section)
        tags = tags.replace(anchor, anchor + "\n" + extra)
    output.append(tags)
    return "\n".join(output)


def art_metadata(manifest, prompts):
    output = ["// Manifest paths and scene descriptions; no guessed image mapping."]
    for field, key in (("chanakyaStoryImages", "story_image"), ("chanakyaComicImages", "comic_image")):
        output.append(f"const {field} = <String>[")
        output += [f"  {dart(page[key])}," for page in manifest["pages"]]
        output.append("];\n")
    scenes = re.findall(r'^SOURCE-SPECIFIC SCENE \((\d+) [^\n]+?\): (.+)$', prompts, re.MULTILINE)
    assert [int(n) for n, _ in scenes] == list(range(1, 42))
    output.append("const chanakyaStoryScenes = <String>[")
    output += [f"  {dart(scene)}," for _, scene in scenes]
    output.append("];\n")
    output.append("const chanakyaComicScenes = <(String, String)>[")
    output += [f"  ({dart(p['comic_panels']['top']['scene'])}, {dart(p['comic_panels']['bottom']['scene'])})," for p in manifest["pages"]]
    output.append("];\nconst chanakyaComicPlacementNotes = <(String, String)>[")
    output += [f"  ({dart(p['comic_panels']['top']['placement'])}, {dart(p['comic_panels']['bottom']['placement'])})," for p in manifest["pages"]]
    output.append("];\n")
    for key, path in manifest["special_assets"].items():
        output.append(f"const chanakya{key.title()}Path = {dart(path)};")
    output.append(f"const chanakyaMoralPath = {dart(manifest['moral']['image'])};\n")
    return "\n".join(output)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("package", type=Path)
    parser.add_argument("--stage", action="store_true")
    args = parser.parse_args()
    manifest = json.loads((args.package / "chanakya_manifest.json").read_text(encoding="utf-8"))
    validate(args.package, manifest)
    destination = ROOT / ".codex-review/chanakya_final/staged" if args.stage else ROOT
    (destination / "lib/data").mkdir(parents=True, exist_ok=True)
    original = (ROOT / "lib/data/chanakya_translations.dart").read_text(encoding="utf-8")
    (destination / "lib/data/chanakya_translations.dart").write_text(translations(manifest, original), encoding="utf-8")
    prompts = (args.package / "chanakya_image_generation_prompts.md").read_text(encoding="utf-8")
    (destination / "lib/data/chanakya_art_metadata.dart").write_text(art_metadata(manifest, prompts), encoding="utf-8")
    fixture = destination / "test/fixtures/chanakya_approved_content.json"
    fixture.parent.mkdir(parents=True, exist_ok=True)
    fixture.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    docs = destination / "docs/content/chanakya"
    docs.mkdir(parents=True, exist_ok=True)
    for source in args.package.iterdir():
        if source.is_file():
            shutil.copy2(source, docs / source.name)
    print("Validated 41 aligned narrative/comic pages, three languages, moral, and 87 unique asset paths.")
    print(f"Prepared content in {destination}")


if __name__ == "__main__":
    main()
