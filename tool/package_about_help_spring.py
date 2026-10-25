"""Package real Flutter Step 4 captures, measured differences and GIF frames."""
from pathlib import Path
from PIL import Image, ImageChops
import html
import json
import math
import shutil

ROOT = Path('.codex-review/about_help_spring')
PORTABLE = ROOT / 'portable'
SCREENSHOTS = PORTABLE / 'screenshots'
ANIMATIONS = PORTABLE / 'animations'
SCREENSHOTS.mkdir(parents=True, exist_ok=True)
ANIMATIONS.mkdir(parents=True, exist_ok=True)


def difference_count(a, b):
    if a.size != b.size:
        raise RuntimeError(f'Mismatching sizes: {a.size} vs {b.size}')
    bands = ImageChops.difference(a.convert('RGBA'), b.convert('RGBA')).split()
    maximum = bands[0]
    for band in bands[1:]:
        maximum = ImageChops.lighter(maximum, band)
    return a.width * a.height - maximum.histogram()[0]


def crop(values, size, padding=14):
    x, y, w, h = values
    return (max(0, math.floor(x - padding)), max(0, math.floor(y - padding)),
            min(size[0], math.ceil(x + w + padding)), min(size[1], math.ceil(y + h + padding)))


comparisons = {}
sections = []
for geometry_file in sorted((ROOT / 'before').glob('*_geometry.json')):
    stem = geometry_file.stem.removesuffix('_geometry')
    before_geometry = json.loads(geometry_file.read_text())
    after_geometry = json.loads((ROOT / 'after' / geometry_file.name).read_text())
    data = {
        'geometry_by_control': {key: before_geometry[key] == after_geometry.get(key)
                                for key in before_geometry},
        'before_geometry': before_geometry, 'after_geometry': after_geometry,
        'screenshots': {}, 'settled_comparisons': {}, 'scroll_outcomes': {}, 'motions': {},
        'navigation_bar': 'About has no Home navigation bar. Protected-source hashes are verified separately.',
    }
    data['geometry_identical'] = all(data['geometry_by_control'].values())
    figures = []
    for before_file in sorted((ROOT / 'before').glob(f'{stem}_*.png')):
        after_file = ROOT / 'after' / before_file.name
        name = before_file.stem.removeprefix(stem + '_')
        with Image.open(before_file) as before, Image.open(after_file) as after:
            changed = difference_count(before, after)
            data['screenshots'][name] = {
                'changed_pixels': changed, 'total_pixels': before.width * before.height,
                'intentional_faq_content_surface': name in {'faq_collapsed_rest', 'faq_first_answer_rest'},
                'explanation': ('The user explicitly requested new FAQ questions and solutions; appended entries can increase the existing sheet height and its scroll extent.'
                                if name in {'faq_collapsed_rest', 'faq_first_answer_rest'} else 'Original content and layout comparison.'),
            }
        bn, an = f'before_{before_file.name}', f'after_{after_file.name}'
        shutil.copy2(before_file, SCREENSHOTS / bn)
        shutil.copy2(after_file, SCREENSHOTS / an)
        figures.append(f'<article><h3>{html.escape(name.replace("_", " ").title())}</h3>'
                       f'<p>{changed:,} changed pixels of {data["screenshots"][name]["total_pixels"]:,}. '
                       f'{html.escape(data["screenshots"][name]["explanation"])}</p>'
                       f'<div class="pair"><figure><a href="screenshots/{bn}"><img src="screenshots/{bn}"></a><figcaption>Before</figcaption></figure>'
                       f'<figure><a href="screenshots/{an}"><img src="screenshots/{an}"></a><figcaption>After at rest</figcaption></figure></div></article>')
    for after_file in sorted((ROOT / 'after').glob(f'{stem}_*.png')):
        if (ROOT / 'before' / after_file.name).exists() or after_file.stem.endswith('_settled'):
            continue
        shutil.copy2(after_file, SCREENSHOTS / f'after_{after_file.name}')
        if 'intentional_content' in after_file.name:
            name = f'after_{after_file.name}'
            figures.append(f'<figure><h3>New FAQ content requested by the user</h3><a href="screenshots/{name}"><img src="screenshots/{name}"></a>'
                           '<figcaption>New appended entries; original FAQ wording is preserved.</figcaption></figure>')
    for frames_dir in sorted((ROOT / 'after' / 'frames').glob(f'{stem}_*')):
        action = frames_dir.name.removeprefix(stem + '_')
        paths = sorted(frames_dir.glob('*.png'))
        if not paths:
            continue
        with Image.open(paths[0]) as first:
            bounds = (0, 75, first.width, min(815, first.height)) if 'cancel' in action else crop(after_geometry[action], first.size)
        frames = []
        for path in paths:
            with Image.open(path) as im:
                frames.append(im.convert('RGB').crop(bounds).quantize(colors=256, method=Image.Quantize.FASTOCTREE))
        name = f'{stem}_{action}.gif'
        durations = [450] + [33] * (len(frames) - 2) + [800]
        if 'cancel' in action:
            durations[1] = 140
        frames[0].save(ANIMATIONS / name, save_all=True, append_images=frames[1:],
                       duration=durations, disposal=2, loop=0)
        for frame in frames:
            frame.close()
        data['motions'][action] = {'gif': f'animations/{name}', 'source_frames': len(paths),
                                   'crop': bounds, 'interpolation': False}
        pressed = ROOT / 'after' / f'{stem}_{action}_pressed.png'
        settled = ROOT / 'after' / f'{stem}_{action}_settled.png'
        if settled.exists():
            with Image.open(settled) as a, Image.open(paths[0]) as b:
                changed = difference_count(a, b)
                if 'cancel' in action:
                    data['scroll_outcomes'][action] = {
                        'changed_pixels_vs_initial_view': changed,
                        'expected': 'Viewport moves during actual native scrolling. This is not a rest-layout comparison.'}
                else:
                    data['settled_comparisons'][action] = changed
        figures.append(f'<figure><h3>{html.escape(action.replace("_", " ").title())}</h3>'
                       f'<a href="animations/{name}"><img src="animations/{name}"></a>'
                       f'<figcaption>{len(paths)} captured Flutter source frames. '
                       + (f'<a href="screenshots/after_{pressed.name}">Full pressed screenshot</a>' if pressed.exists() else 'Real native scroll cancellation')
                       + '</figcaption></figure>')
    comparisons[stem] = data
    sections.append(f'<section><h2>{html.escape(stem.replace("_", " ").title())}</h2>'
                    '<p>Geometry by control is reported in the comparison JSON. FAQ content can intentionally change sheet height.</p>'
                    + ''.join(figures) + '</section>')

for target in [ROOT / 'SCREENSHOT_COMPARISONS.json', PORTABLE / 'SCREENSHOT_COMPARISONS.json']:
    target.write_text(json.dumps(comparisons, indent=2), encoding='utf-8')
(PORTABLE / 'evidence_index.html').write_text('''<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width"><title>Balnadu Step 4 — actual Flutter visual evidence</title>
<style>body{margin:0;background:#fff9f0;color:#38251e;font:16px system-ui;line-height:1.5}main{max-width:1000px;margin:auto;padding:24px}h1{font-size:34px}section{border-top:1px solid #d8c8b0;margin-top:40px;padding-top:20px}.pair{display:flex;gap:18px;flex-wrap:wrap}figure{margin:20px 0;max-width:390px}.pair figure{margin:0;flex:1;min-width:260px}img{max-width:100%;border-radius:12px}figcaption{padding:8px 0}a{color:#805500}article{margin-bottom:35px}</style>
<main><p>BALNADU / STEP 4</p><h1>About and Help press feedback.</h1>
<p>Real production Flutter widgets, original app artwork and local fonts. Both phases use the same English, Signature light/dark, 390 × 844 fixtures. No Home navigation bar exists on the About screen.</p>
<p>The user additionally requested useful FAQ questions and solutions. Those entries are appended after the four original FAQs. Any measured difference in FAQ sheet height and content is reported explicitly.</p>
<p>Bounce recordings use real pointer down, 264 ms hold, then pointer cancellation so the return spring remains visible. A separate 660 ms hold records the original long-press behavior. Valid activation is checked by production-widget tests. There is no frame interpolation. These are host Flutter captures, not physical Android recordings or device FPS measurements.</p>
<p><a href="SCREENSHOT_COMPARISONS.json">Exact pixel and geometry comparisons</a> · <a href="index.html">Main review package</a></p>'''
    + ''.join(sections) + '</main></html>', encoding='utf-8')

qa = {'screenshots': {}, 'animations': {}, 'invalid_files': []}
for path in sorted(SCREENSHOTS.glob('*.png')):
    try:
        with Image.open(path) as im:
            im.load()
            qa['screenshots'][path.name] = {'size': list(im.size), 'decode': 'passed'}
    except Exception as exc:
        qa['invalid_files'].append({'file': path.name, 'error': str(exc)})
for path in sorted(ANIMATIONS.glob('*.gif')):
    try:
        with Image.open(path) as im:
            for i in range(im.n_frames):
                im.seek(i)
                im.load()
            assert im.n_frames > 1
            qa['animations'][path.name] = {'frames': im.n_frames, 'decode': 'passed'}
    except Exception as exc:
        qa['invalid_files'].append({'file': path.name, 'error': str(exc)})
qa['visual_inspection'] = 'PNG/GIF decode check only; human/model inspection is recorded separately.'
(ROOT / 'EVIDENCE_QA_SUMMARY.json').write_text(json.dumps(qa, indent=2), encoding='utf-8')
print(json.dumps({'portable_root': str(PORTABLE.resolve()),
                  'screenshot_files': len(qa['screenshots']), 'animations': len(qa['animations']),
                  'invalid_files': qa['invalid_files']}, indent=2))
