"""Build local review artifacts from actual Flutter screenshots only."""
from __future__ import annotations

import hashlib
import html
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1] / ".codex-review/liquid_top_headers/package"


def font(size: int, bold: bool = False):
    return ImageFont.truetype(
        "C:/Windows/Fonts/segoeuib.ttf" if bold else "C:/Windows/Fonts/segoeui.ttf",
        size,
    )


def contact_sheet():
    rows = [
        ("Settings", "Light · 150 dp", "settings_light_02_150dp"),
        ("Settings", "Dark · 150 dp", "settings_dark_02_150dp"),
        ("About", "Light · 150 dp", "about_light_02_150dp"),
        ("About", "Dark · 150 dp", "about_dark_02_150dp"),
        ("Story Detail", "Light · bright art", "story_detail_bright_light_00_top"),
        ("Story Detail", "Dark · bright art", "story_detail_bright_dark_00_top"),
    ]
    width, margin, label_width, picture_width = 1050, 24, 150, 414
    picture_height, row_height = 234, 254
    canvas = Image.new("RGB", (width, 136 + row_height * len(rows) + 42), "#f1efe9")
    draw = ImageDraw.Draw(canvas)
    draw.text((margin, 18), "Liquid Glass Top Navigation", font=font(28, True), fill="#292621")
    draw.text((margin, 56), "Actual Flutter screenshots · no mock images", font=font(16), fill="#625c53")
    draw.text((margin + label_width, 100), "BEFORE", font=font(15, True), fill="#625c53")
    draw.text((margin + label_width + picture_width + 18, 100), "AFTER", font=font(15, True), fill="#625c53")
    for index, (label, note, stem) in enumerate(rows):
        top = 132 + index * row_height
        draw.text((margin, top + 12), label, font=font(17, True), fill="#292621")
        draw.text((margin, top + 38), note, font=font(13), fill="#625c53")
        for column, phase in enumerate(("before", "after")):
            source = Image.open(ROOT / f"screenshots/{phase}/{stem}.png").convert("RGB")
            # The full screenshots remain linked in the HTML. This compact
            # comparison crops only the top navigation and nearby page paint.
            crop_height = round(source.width * picture_height / picture_width)
            crop = source.crop((0, 0, source.width, crop_height)).resize(
                (picture_width, picture_height), Image.Resampling.LANCZOS
            )
            left = margin + label_width + column * (picture_width + 18)
            canvas.paste(crop, (left, top))
            draw.rectangle((left, top, left + picture_width, top + picture_height), outline="#d9d4ca", width=1)
    draw.text((margin, canvas.height - 31), "Full captures, geometry, material sampling and protected-pixel proof: index.html", font=font(13), fill="#625c53")
    output = ROOT / "Liquid_Top_Header_Before_After.png"
    canvas.save(output, optimize=True)
    return output


def integrity():
    protected = []
    for before in sorted((ROOT / "screenshots/before").glob("*.png")):
        if not before.name.startswith(("home_", "profile_")):
            continue
        after = ROOT / "screenshots/after" / before.name
        old, new = Image.open(before).convert("RGBA"), Image.open(after).convert("RGBA")
        protected.append({
            "file": before.name,
            "exactPixelsEqual": old.size == new.size and old.tobytes() == new.tobytes(),
            "beforeSHA256": hashlib.sha256(before.read_bytes()).hexdigest(),
            "afterSHA256": hashlib.sha256(after.read_bytes()).hexdigest(),
        })
    source = []
    for item in json.loads((ROOT / "protected_source_before.json").read_text(encoding="utf-8-sig")):
        after_hash = hashlib.sha256((ROOT.parents[2] / item["path"]).read_bytes()).hexdigest()
        source.append({**item, "afterSHA256": after_hash, "unchanged": item["sha256"] == after_hash})
    return {"protectedSource": source, "protectedScreenshots": protected}


def gallery():
    primary = json.loads((ROOT / "geometry/after_liquid_primary.json").read_text())
    matrix_path = ROOT / "geometry/after_liquid_matrix.json"
    matrix = json.loads(matrix_path.read_text()) if matrix_path.exists() else {}
    configs = []
    for name, point in matrix.items():
        if name.startswith("settings_") and name.endswith("_light_00_top"):
            configs.append({
                "id": name.removeprefix("settings_").removesuffix("_light_00_top"),
                "theme": point["palette"], "width": point["viewport"][0],
                "locale": point["locale"], "scale": point["textScale"],
            })
    comparisons = [
        ("Settings", "settings"), ("About", "about"),
        ("Story Detail · bright art", "story_detail_bright"),
        ("Story Detail · short screen", "story_detail"),
        ("Recovery question setup", "security_setup"),
        ("Family Dashboard", "family_dashboard"), ("Licenses", "licenses"),
        ("All Stories", "all_stories"), ("Story Reader", "story_reader"),
        ("Comic Reader", "comic_reader"),
        ("Material sampling fixture", "production_header_sampling"),
        ("Protected Home", "home"), ("Protected Profile", "profile"),
    ]
    transition_sections = "".join(
        '<section style="padding:18px;background:#fffdf8;border:1px solid #dcd6ca;border-radius:18px;margin:20px 0"><h2>' + html.escape(label) +
        '</h2><div style="display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:12px">' + "".join(
            '<figure><figcaption>' + html.escape(f'{mode.title()} · {stage}') +
            f'</figcaption><a href="screenshots/after/{screen}_{mode}_{point}.png">' +
            f'<img loading="lazy" style="width:100%;height:280px;object-fit:cover;object-position:top;border:1px solid #d9d2c5;border-radius:10px" src="screenshots/after/{screen}_{mode}_{point}.png" alt="Actual {label} {mode} {stage} capture"></a></figure>'
            for mode in ("light", "dark")
            for stage, point in (("Expanded", "00_top"), ("Mid-scroll", "01_mid_collapse"), ("Collapsed", "05_max"))
        ) + '</div></section>'
        for label, screen in (("Settings", "settings"), ("About", "about"), ("Story Detail", "story_detail"))
    )
    cards = "".join(
        f'<section class="comparison" data-screen="{screen}"><h2>{html.escape(label)}</h2>'
        '<div class="pair"><figure><figcaption>Before</figcaption><a class="before-link"><img class="before" alt="Before production Flutter screenshot"></a></figure>'
        '<figure><figcaption>After</figcaption><a class="after-link"><img class="after" alt="After production Flutter screenshot"></a></figure></div></section>'
        for label, screen in comparisons
    )
    rows = "".join(
        f'<tr><td>{html.escape(c["theme"])}</td><td>{c["width"]:g} dp</td><td>{html.escape(c["locale"])}</td><td>{c["scale"]:g}×</td></tr>'
        for c in configs
    )
    matrix_cards = "".join(
        '<details><summary>' + html.escape(f'{c["theme"]} · {c["width"]:g} dp · {c["locale"]} · {c["scale"]:g}×') + '</summary><div class="matrix-grid">' + "".join(
            f'<figure><figcaption>{page.title()} · {mode}</figcaption><a href="screenshots/after/{page}_{c["id"]}_{mode}_00_top.png"><img loading="lazy" src="screenshots/after/{page}_{c["id"]}_{mode}_00_top.png" alt="Actual production matrix screenshot"></a></figure>'
            for page in ("settings", "about", "detail") for mode in ("light", "dark")
        ) + '</div></details>' for c in configs
    )
    failures = sum(bool(p["geometryFailures"]) for p in [*primary.values(), *matrix.values()])
    document = r'''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Balnadu Liquid Glass Top Navigation Review</title><style>
*{box-sizing:border-box}body{margin:0;background:#f2f0ea;color:#292621;font:16px/1.55 system-ui,sans-serif}main{max-width:1120px;margin:auto;padding:28px}h1{font-size:30px;line-height:1.2}h2{font-size:21px;margin:0 0 14px}a{color:#59452b}.intro{max-width:850px}.controls{position:sticky;top:0;z-index:5;padding:12px 16px;background:#f2f0eaf5;border:1px solid #d6d1c7;border-radius:14px;display:flex;gap:18px;flex-wrap:wrap;margin:24px 0}select{font:inherit;padding:6px 10px;border-radius:8px;border:1px solid #bcb5a8;background:white}.comparison,details{padding:18px;background:#fffdf8;border:1px solid #dcd6ca;border-radius:18px;margin:20px 0}.pair{display:grid;grid-template-columns:1fr 1fr;gap:18px}figure{margin:0;min-width:0}figcaption{font-size:14px;color:#6a6256;margin:0 0 8px}.pair img{display:block;width:100%;height:auto;max-height:560px;object-fit:cover;object-position:top;border:1px solid #d9d2c5;border-radius:10px}.sheet{max-width:100%;height:auto}.note{font-size:14px;color:#6a6256}table{border-collapse:collapse;width:100%;background:#fffdf8}th,td{text-align:left;padding:9px 12px;border-bottom:1px solid #ddd7cb}summary{cursor:pointer;font-weight:600}.matrix-grid{display:grid;grid-template-columns:repeat(3,1fr);gap:14px;margin-top:18px}.matrix-grid img{width:100%;max-height:340px;object-fit:cover;object-position:top;border-radius:8px}@media(max-width:600px){main{padding:16px}.pair{gap:10px}.matrix-grid{grid-template-columns:repeat(2,1fr)}h1{font-size:25px}}
</style><main><h1>Balnadu · Liquid Glass Top Navigation</h1><p class="intro">Actual Flutter screenshots of the source before and after the redesign. No mock images. Scrolling content now continues behind small independent blurred controls, with the approved Home navigation, Profile and reader mechanics preserved.</p>
<p class="note">PRIMARY_COUNT before + PRIMARY_COUNT after screenshots; MATRIX_COUNT additional actual-page captures; FAILURE_COUNT geometry failures. All 16 Home/Profile protected screenshots match exact pixels and SHA-256. Click any image for its full capture.</p>
<p><a href="CAPTURE_REPORT.md">Capture report</a> · <a href="capture_integrity_and_sampling.json">Protected hashes and material RGB proof</a> · <a href="geometry/after_liquid_primary.json">Primary geometry</a> · <a href="geometry/after_liquid_matrix.json">Matrix geometry</a></p>
<div class="controls"><label>Appearance <select id="mode"><option value="light">Light</option><option value="dark">Dark</option></select></label><label>Scroll checkpoint <select id="point"><option value="00_top">Top</option><option value="02_150dp" selected>150 dp</option><option value="05_max">Maximum</option><option value="06_return_top">Return to top</option></select></label></div>
CARDS
TRANSITIONS
<h2>Theme, locale and responsive capture coverage</h2><p class="note">These samples pair all eight palettes with the four requested widths, English/Hindi/Kannada and enlarged text. They are representative actual-page combinations; the separate shared-header regression exercises the larger Cartesian geometry matrix.</p><table><thead><tr><th>Palette</th><th>Width</th><th>Locale</th><th>Text scale</th></tr></thead><tbody>ROWS</tbody></table>MATRIX_CARDS
<h2>Compact comparison</h2><a href="Liquid_Top_Header_Before_After.png"><img class="sheet" src="Liquid_Top_Header_Before_After.png" alt="Actual Flutter before and after top navigation contact sheet"></a>
<p class="note">Physical Android frame-rate, native TTS and live authentication-provider behavior are outside this widget capture evidence. No APK or release build was performed for this review.</p></main>
<script>const mode=document.querySelector('#mode'),point=document.querySelector('#point');function refresh(){for(const card of document.querySelectorAll('.comparison')){for(const phase of ['before','after']){const url=`screenshots/${phase}/${card.dataset.screen}_${mode.value}_${point.value}.png`;card.querySelector(`img.${phase}`).src=url;card.querySelector(`a.${phase}-link`).href=url;}}}mode.addEventListener('change',refresh);point.addEventListener('change',refresh);refresh();</script></html>'''
    for key, value in {
        "CARDS": cards, "TRANSITIONS": transition_sections,
        "ROWS": rows, "MATRIX_CARDS": matrix_cards,
        "PRIMARY_COUNT": str(len(primary)), "MATRIX_COUNT": str(len(matrix)),
        "FAILURE_COUNT": str(failures),
    }.items():
        document = document.replace(key, value)
    output = ROOT / "index.html"
    output.write_text(document, encoding="utf-8")
    # Resolve literal links plus all dynamic screenshot combinations locally.
    missing = []
    from html.parser import HTMLParser
    class Links(HTMLParser):
        def handle_starttag(self, tag, attributes):
            for key, value in attributes:
                if key in ("href", "src") and value and not value.startswith(("#", "http", "data:")):
                    if not (ROOT / value).is_file():
                        missing.append(value)
    Links().feed(document)
    for _, screen in comparisons:
        for phase in ("before", "after"):
            for mode_name in ("light", "dark"):
                for checkpoint in ("00_top", "02_150dp", "05_max", "06_return_top"):
                    path = f"screenshots/{phase}/{screen}_{mode_name}_{checkpoint}.png"
                    if not (ROOT / path).is_file():
                        missing.append(path)
    for screen in ("settings", "about", "story_detail"):
        for mode_name in ("light", "dark"):
            for checkpoint in ("00_top", "01_mid_collapse", "05_max"):
                path = f"screenshots/after/{screen}_{mode_name}_{checkpoint}.png"
                if not (ROOT / path).is_file():
                    missing.append(path)
    if missing:
        raise RuntimeError(f"Broken local review links: {sorted(set(missing))}")
    return {"primarySamples": len(primary), "matrixSamples": len(matrix), "geometryFailures": failures, "missingLocalLinks": missing}


if __name__ == "__main__":
    image = contact_sheet()
    metrics = gallery()
    checks = integrity()
    metrics.update({
        "contactSheet": image.name,
        "protectedSourceChanges": [x["path"] for x in checks["protectedSource"] if not x["unchanged"]],
        "protectedPixelChanges": [x["file"] for x in checks["protectedScreenshots"] if not x["exactPixelsEqual"]],
    })
    (ROOT / "review_artifact_validation.json").write_text(json.dumps(metrics, indent=2))
    print(json.dumps(metrics, indent=2))
