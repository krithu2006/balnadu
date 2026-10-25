"""Compare real H1 production-widget captures and create an offline gallery."""
from pathlib import Path
from PIL import Image, ImageChops
import html
import json
import math
import shutil

ROOT = Path('.codex-review/h1_haptic_foundation')
PORTABLE = ROOT / 'portable'
SCREENSHOTS = PORTABLE / 'screenshots'
SCREENSHOTS.mkdir(parents=True, exist_ok=True)


def changed_pixels(a, b):
    if a.size != b.size:
        raise ValueError(f'Image sizes differ: {a.size} / {b.size}')
    bands = ImageChops.difference(a.convert('RGBA'), b.convert('RGBA')).split()
    maximum = bands[0]
    for band in bands[1:]:
        maximum = ImageChops.lighter(maximum, band)
    return a.width * a.height - maximum.histogram()[0]


def bounds(rect, size):
    x, y, w, h = rect
    return (max(0, math.ceil(x)), max(0, math.ceil(y)),
            min(size[0], math.floor(x + w)), min(size[1], math.floor(y + h)))


def figure(path, caption):
    return (f'<figure><a href="screenshots/{path}"><img loading="lazy" '
            f'src="screenshots/{path}" alt="{html.escape(caption)}"></a>'
            f'<figcaption>{html.escape(caption)}</figcaption></figure>')


comparisons = {'fixture': 'Actual Flutter host widget renders, mock local data, '
               'local production fonts and artwork; no physical Android capture.',
               'platform_note': 'After-row images emulate eligibility in an injected '
               'service. Web-disabled views use the no-op eligibility policy; '
               'they are not actual browser screenshots.',
               'full_screens': {}, 'stable_regions': {}}
sections = []
for before_file in sorted((ROOT / 'before').glob('*.png')):
    after_file = ROOT / 'after' / before_file.name
    if not after_file.exists():
        raise FileNotFoundError(after_file)
    with Image.open(before_file) as before, Image.open(after_file) as after:
        changed = changed_pixels(before, after)
        intentional = '_settings_narration' in before_file.stem or '_settings_notifications' in before_file.stem
        comparisons['full_screens'][before_file.stem] = {
            'changed_pixels': changed, 'total_pixels': before.width * before.height,
            'interpretation': 'New row can change surrounding viewport content; '
            'compare the separately cropped unchanged section.' if intentional else
            'Unrelated resting layout comparison.'}
    bn, an = 'before_' + before_file.name, 'after_' + after_file.name
    shutil.copy2(before_file, SCREENSHOTS / bn)
    shutil.copy2(after_file, SCREENSHOTS / an)
    sections.append(f'<section><h2>{html.escape(before_file.stem.replace("_", " ").title())}</h2>'
                    f'<p>{changed:,} changed full-screen pixels. '
                    + comparisons['full_screens'][before_file.stem]['interpretation']
                    + f'</p><div class="pair">{figure(bn, "Before H1")}{figure(an, "After H1")}</div></section>')

for geometry_file in sorted((ROOT / 'before').glob('*_geometry.json')):
    stem = geometry_file.stem.removesuffix('_geometry')
    before_geometry = json.loads(geometry_file.read_text())
    after_geometry = json.loads((ROOT / 'after' / geometry_file.name).read_text())
    for region, rect in before_geometry.items():
        if region.endswith('_section'):
            state = region.removesuffix('_section')
        else:
            state = region.removesuffix('_navigation')
        before_path = ROOT / 'before' / f'{stem}_{state}.png'
        after_path = ROOT / 'after' / before_path.name
        with Image.open(before_path) as b, Image.open(after_path) as a:
            after_rect = after_geometry[region]
            growing_narration = region == 'narration_section' and rect[3] != after_rect[3]
            if growing_narration:
                # The same glass card now extends below its existing rows.
                # Its old bottom border/corners intentionally cease to exist.
                # Compare only the unaffected prefix above those corners.
                common_height = min(rect[3], after_rect[3]) - 24
                before_compare = [*rect[:3], common_height]
                after_compare = [*after_rect[:3], common_height]
            else:
                before_compare, after_compare = rect, after_rect
            br, ar = bounds(before_compare, b.size), bounds(after_compare, a.size)
            bc, ac = b.crop(br), a.crop(ar)
            changed = changed_pixels(bc, ac)
            total = bc.width * bc.height
            prefix = f'{stem}_{region}'
            bn, an, dn = f'{prefix}_before_crop.png', f'{prefix}_after_crop.png', f'{prefix}_diff.png'
            bc.save(SCREENSHOTS / bn)
            ac.save(SCREENSHOTS / an)
            ImageChops.difference(bc.convert('RGB'), ac.convert('RGB')).save(SCREENSHOTS / dn)
            comparisons['stable_regions'][prefix] = {
                'changed_pixels': changed, 'total_pixels': total,
                'before_crop': br, 'after_crop': ar,
                'complete_source_region_geometry_identical': rect == after_geometry[region],
                'region_scope': 'Unchanged Narration prefix, excluding the old '
                'bottom 24 px (the glass card intentionally grows for the new row).'
                if growing_narration else 'Complete original region.'}
        sections.append(f'<section><h2>{html.escape(prefix.replace("_", " ").title())}</h2>'
                        f'<p>{changed:,} changed pixels of {total:,} in the unaffected region. '
                        'Images are cropped at the exact production render bounds.</p>'
                        f'<div class="pair">{figure(bn, "Before region")}{figure(an, "After region")}'
                        f'{figure(dn, "Absolute pixel difference (black means equal)")}</div></section>')

extras = []
for after_file in sorted((ROOT / 'after').glob('*.png')):
    if (ROOT / 'before' / after_file.name).exists():
        continue
    name = 'after_' + after_file.name
    shutil.copy2(after_file, SCREENSHOTS / name)
    extras.append(figure(name, after_file.stem.replace('_', ' ').title()))
sections.append('<section><h2>New App Touch Feedback setting</h2><div class="pair">'
                + ''.join(extras) + '</div></section>')

summary = {
    'compared_full_screens': len(comparisons['full_screens']),
    'stable_regions': len(comparisons['stable_regions']),
    'stable_region_changed_pixels': sum(v['changed_pixels'] for v in comparisons['stable_regions'].values()),
    'stable_region_total_pixels': sum(v['total_pixels'] for v in comparisons['stable_regions'].values()),
    'screenshot_files': len(list(SCREENSHOTS.glob('*.png'))),
    'intentional_addition': 'One native App Touch Feedback card between Narration and Notifications; original cards remain unchanged.',
    'physical_android_verified': False,
    'animation_evidence': 'No extra spring or demonstration animation was added to the native switch.'}
comparisons['summary'] = summary
for path in [ROOT / 'SCREENSHOT_COMPARISONS.json', PORTABLE / 'SCREENSHOT_COMPARISONS.json']:
    path.write_text(json.dumps(comparisons, indent=2), encoding='utf-8')
decoded = []
for path in sorted(SCREENSHOTS.glob('*.png')):
    with Image.open(path) as image:
        image.load()
        decoded.append({'file': f'screenshots/{path.name}', 'size': image.size})
qa = {'all_png_files_decode': True, 'decoded_png_count': len(decoded),
      'decoded_images': decoded, 'pixel_comparisons': summary}
for path in [ROOT / 'EVIDENCE_QA_SUMMARY.json', PORTABLE / 'EVIDENCE_QA_SUMMARY.json']:
    path.write_text(json.dumps(qa, indent=2), encoding='utf-8')
(PORTABLE / 'evidence_index.html').write_text('''<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width"><title>Balnadu H1 — actual Flutter screenshots</title>
<style>body{margin:0;background:#fff9f0;color:#38251e;font:16px system-ui;line-height:1.5}main{max-width:1200px;margin:auto;padding:24px}h1{font-size:34px}section{border-top:1px solid #d8c8b0;margin-top:40px;padding-top:20px}.pair{display:flex;gap:18px;flex-wrap:wrap}figure{margin:20px 0;max-width:390px}.pair figure{margin:0;flex:1;min-width:260px}img{max-width:100%;border-radius:12px}figcaption{padding:8px 0}a{color:#805500}</style></head><body>
<main><p>BALNADU / H1</p><h1>Device-local app touch feedback.</h1>
<p>Real production Settings, Home and Profile Flutter widgets. Identical before/after English light/dark fixtures at 390 × 844. Local mock preferences, actual app artwork and local fonts. No account credentials or user data.</p>
<p>New setting captures exercise injected Android eligibility and unsupported Web policy on a host widget runner. These screenshots cannot verify Android hardware quality, TalkBack behavior, or actual browser vibration. The native switch retains its standard behavior; no extra spring or demonstration vibration was added.</p>
<p>The added App Touch Feedback card intentionally shifts later content. Full-screen differences near it are not reported as regressions. The original Narration and Notifications cards, Home navigation and Profile regions have their own precise comparisons.</p>
<p><a href="SCREENSHOT_COMPARISONS.json">Exact pixel comparisons</a> · <a href="EVIDENCE_QA_SUMMARY.json">Image decoding QA</a></p>'''
    + ''.join(sections) + '</main></body></html>', encoding='utf-8')
print(json.dumps(summary, indent=2))
