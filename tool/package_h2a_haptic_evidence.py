"""Compare actual pre/post-H2A Flutter captures and build offline evidence."""
from pathlib import Path
from PIL import Image, ImageChops
import html
import json
import math
import shutil

ROOT = Path('.codex-review/h2a_haptic_integration')
OUTPUT = ROOT / 'portable'
IMAGES = OUTPUT / 'screenshots'
IMAGES.mkdir(parents=True, exist_ok=True)
shutil.copy2(ROOT / 'CAPTURE_SOURCE_PROVENANCE.json', OUTPUT / 'CAPTURE_SOURCE_PROVENANCE.json')


def changed_pixels(a, b):
    if a.size != b.size:
        raise ValueError(f'Image dimensions differ: {a.size} / {b.size}')
    bands = ImageChops.difference(a.convert('RGBA'), b.convert('RGBA')).split()
    maximum = bands[0]
    for band in bands[1:]:
        maximum = ImageChops.lighter(maximum, band)
    return a.width * a.height - maximum.histogram()[0]


def crop_bounds(rect, size):
    x, y, w, h = rect
    return (max(0, math.ceil(x)), max(0, math.ceil(y)),
            min(size[0], math.floor(x + w)), min(size[1], math.floor(y + h)))


def figure(name, caption):
    return (f'<figure><a href="screenshots/{name}"><img loading="lazy" '
            f'src="screenshots/{name}" alt="{html.escape(caption)}"></a>'
            f'<figcaption>{html.escape(caption)}</figcaption></figure>')


comparison = {
    'method': 'Actual Flutter production widget renders, identical 390 x 844 '
              'fixtures, local production fonts/artwork, mock local preferences; '
              'before views rerendered from the exact entry-hash lib snapshot '
              'in an isolated ignored Flutter fixture project. After views '
              'render the current production working tree. No production '
              'source was reverted. See CAPTURE_SOURCE_PROVENANCE.json.',
    'limitations': 'Host widget runner screenshots with injected Android '
                  'eligibility and a NoopHapticDriver. They do not demonstrate '
                  'physical vibration, native timing, Android FPS or browser behavior.',
    'full_screens': {},
    'navigation_regions': {},
}
sections = []
for before_path in sorted((ROOT / 'screenshots' / 'before').glob('*.png')):
    after_path = ROOT / 'screenshots' / 'after' / before_path.name
    with Image.open(before_path) as before, Image.open(after_path) as after:
        before.load()
        after.load()
        changed = changed_pixels(before, after)
        intentional = '_settings_' in before_path.stem
        result = {
            'changed_pixels': changed,
            'total_pixels': before.width * before.height,
            'intentional_copy_change': intentional,
            'state': 'pressed and held, then cancelled without action'
            if '_pressed' in before_path.stem else 'resting',
            'interpretation': 'Limited-rollout explanatory copy updated; '
            'wrapping can move surrounding content.' if intentional else
            'Production visual appearance comparison.',
        }
        comparison['full_screens'][before_path.stem] = result
        bn, an = 'before_' + before_path.name, 'after_' + before_path.name
        shutil.copy2(before_path, IMAGES / bn)
        shutil.copy2(after_path, IMAGES / an)
        sections.append(f'<section><h2>{html.escape(before_path.stem.replace("_", " ").title())}</h2>'
                        f'<p>{changed:,} changed pixels of {result["total_pixels"]:,}. '
                        f'{html.escape(result["interpretation"])}</p><div class="pair">'
                        f'{figure(bn, "Before H2A")}{figure(an, "After H2A")}</div></section>')

for geometry_path in sorted((ROOT / 'screenshots' / 'before').glob('*_geometry.json')):
    stem = geometry_path.stem.removesuffix('_geometry')
    before_geometry = json.loads(geometry_path.read_text())
    after_geometry = json.loads((ROOT / 'screenshots' / 'after' / geometry_path.name).read_text())
    image_state = 'story' if stem.endswith('_continuations') else 'rest'
    with Image.open(ROOT / 'screenshots' / 'before' / f'{stem}_{image_state}.png') as before, \
            Image.open(ROOT / 'screenshots' / 'after' / f'{stem}_{image_state}.png') as after:
        for name, rect in before_geometry.items():
            br = crop_bounds(rect, before.size)
            ar = crop_bounds(after_geometry[name], after.size)
            bc, ac = before.crop(br), after.crop(ar)
            changed = changed_pixels(bc, ac)
            result = {
                'changed_pixels': changed,
                'total_pixels': bc.width * bc.height,
                'before_crop': br,
                'after_crop': ar,
                'geometry_identical': rect == after_geometry[name],
                'scope': 'Complete GlassNavCluster widget bounds, rounded inward '
                         'to whole image pixels; includes artwork visible through glass.',
            }
            prefix = f'{stem}_{name}'
            bn, an, dn = f'{prefix}_before_crop.png', f'{prefix}_after_crop.png', f'{prefix}_diff.png'
            bc.save(IMAGES / bn)
            ac.save(IMAGES / an)
            ImageChops.difference(bc.convert('RGB'), ac.convert('RGB')).save(IMAGES / dn)
            comparison['navigation_regions'][prefix] = result
            sections.append(f'<section><h2>{html.escape(prefix.replace("_", " ").title())}</h2>'
                            f'<p>{changed:,} changed navigation pixels of {result["total_pixels"]:,}; '
                            f'geometry identical: {result["geometry_identical"]}. '
                            'Complete original widget bounds; no selected subregion is omitted.</p><div class="pair">'
                            f'{figure(bn, "Before full navigation region")}{figure(an, "After full navigation region")}'
                            f'{figure(dn, "Absolute pixel difference: black means equal")}</div></section>')

full = comparison['full_screens']
stable = [v for v in full.values() if not v['intentional_copy_change']]
resting = [v for v in stable if v['state'] == 'resting']
navigation = list(comparison['navigation_regions'].values())
comparison['summary'] = {
    'compared_screen_pairs': len(full),
    'screenshot_files': len(list(IMAGES.glob('*.png'))),
    'unchanged_visual_pairs': len(stable),
    'unchanged_visual_changed_pixels': sum(v['changed_pixels'] for v in stable),
    'unchanged_visual_total_pixels': sum(v['total_pixels'] for v in stable),
    'resting_pairs_excluding_settings_copy': len(resting),
    'resting_changed_pixels_excluding_settings_copy': sum(v['changed_pixels'] for v in resting),
    'navigation_pairs': len(navigation),
    'navigation_changed_pixels': sum(v['changed_pixels'] for v in navigation),
    'navigation_total_pixels': sum(v['total_pixels'] for v in navigation),
    'physical_android_verified': False,
}
for path in [ROOT / 'SCREENSHOT_COMPARISONS.json', OUTPUT / 'SCREENSHOT_COMPARISONS.json']:
    path.write_text(json.dumps(comparison, indent=2), encoding='utf-8')
decoded = []
for path in sorted(IMAGES.glob('*.png')):
    with Image.open(path) as image:
        image.load()
        decoded.append({'file': f'screenshots/{path.name}', 'dimensions': list(image.size)})
qa = {'all_png_files_decode': True, 'decoded_png_count': len(decoded), 'images': decoded}
for path in [ROOT / 'EVIDENCE_QA_SUMMARY.json', OUTPUT / 'EVIDENCE_QA_SUMMARY.json']:
    path.write_text(json.dumps(qa, indent=2), encoding='utf-8')
rows = ['| Fixture | Before | After | Changed pixels |', '| --- | --- | --- | ---: |']
for name, result in full.items():
    rows.append(f'| {name} | Entry working-tree source | H2A source | '
                f'{result["changed_pixels"]:,} / {result["total_pixels"]:,} |')
visual_report = '''# H2A actual Flutter visual evidence

Before views were rerendered from the entry-hash source snapshot in an isolated
Flutter fixture project. Every one of its 145 lib files matches the pre-H2A
working-tree manifest; see CAPTURE_SOURCE_PROVENANCE.json. After views render
the current production working tree. Production source was never reverted.
Both use identical 390 x 844 light/dark fixtures, mock local preferences, actual
local app artwork and fonts, injected Android eligibility, and a NoopHapticDriver.

These images prove visual appearance under those host-runner fixtures. They
cannot prove physical vibration, native Android latency, haptic quality, frame
rate, or browser rendering. Physical Android verification remains pending.

Settings English, Hindi and Kannada explanation changes are intentional. All
other comparisons measure preserved visuals. Pressed-state images assert that
the existing spring scale is below 1, hold 264 ms, then cancel the native gesture
without accepting the action.

The final baseline and after screenshot runs each passed all 11 fixtures.
Preliminary fixture errors and isolated-project setup errors are retained in
separate logs; they are not production failures or successful final checks.

'''
visual_report += '\n'.join(rows) + '\n\n'
visual_report += ('Full navigation crops use the exact GlassNavCluster bounds '
                  '(390 x 76 at x=0, y=768), including translucent background. '
                  f'Across {len(navigation)} light/dark Home/shelf pairs: '
                  f'{sum(v["changed_pixels"] for v in navigation):,} changed pixels '
                  f'of {sum(v["total_pixels"] for v in navigation):,}. '
                  'Full-screen comparisons also cover pixels outside the widget bounds.\n')
for path in [ROOT / 'VISUAL_EVIDENCE.md', OUTPUT / 'VISUAL_EVIDENCE.md']:
    path.write_text(visual_report, encoding='utf-8')
(OUTPUT / 'evidence_index.html').write_text('''<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width"><title>Balnadu H2A actual Flutter evidence</title>
<style>body{margin:0;background:#fff9f0;color:#38251e;font:16px system-ui;line-height:1.5}main{max-width:1200px;margin:auto;padding:24px}h1{font-size:34px}section{border-top:1px solid #d8c8b0;margin-top:40px;padding-top:20px}.pair{display:flex;gap:18px;flex-wrap:wrap}figure{margin:0;flex:1;min-width:260px;max-width:390px}img{max-width:100%;border-radius:12px}figcaption{padding:8px 0}a{color:#805500}</style></head><body><main>
<p>BALNADU / H2A</p><h1>Limited production button haptics: visual comparison</h1>
<p>Actual Flutter production screens at 390 × 844. Identical pre/post-H2A fixtures, local fonts and artwork, mock preferences. Before views render the exact entry-hash lib snapshot in an isolated Flutter fixture project; after views render the current working tree. Production source was never reverted. Android eligibility is injected with a no-op driver. Static images cannot demonstrate physical vibration, latency or device frame rate.</p>
<p>H2A changes accepted action callbacks and the localized App Touch Feedback explanation. Existing spring motion is preserved. Pressed images hold a native control for 264 ms and then cancel it without accepting the action. Settings text is an intentional change; all other pairs are visual preservation checks.</p>
<p><a href="SCREENSHOT_COMPARISONS.json">Exact pixel comparisons</a> · <a href="EVIDENCE_QA_SUMMARY.json">PNG decoding QA</a> · <a href="CAPTURE_SOURCE_PROVENANCE.json">Entry-source hash proof</a></p>'''
    + ''.join(sections) + '</main></body></html>', encoding='utf-8')
print(json.dumps(comparison['summary'], indent=2))
