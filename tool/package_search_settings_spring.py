"""Package captured Flutter frames; no simulated screenshots/interpolation."""
from pathlib import Path
from PIL import Image, ImageChops
import html
import json
import math
import shutil

ROOT = Path('.codex-review/search_settings_spring')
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
for before_geometry_file in sorted((ROOT / 'before').glob('*_geometry.json')):
    stem = before_geometry_file.stem.removesuffix('_geometry')
    before_geometry = json.loads(before_geometry_file.read_text())
    after_geometry = json.loads((ROOT / 'after' / before_geometry_file.name).read_text())
    data = {'geometry_by_control': {key: before_geometry[key] == after_geometry.get(key)
                                   for key in before_geometry},
            'before_geometry': before_geometry, 'after_geometry': after_geometry,
            'screenshots': {}, 'settled_comparisons': {}, 'scroll_outcomes': {}, 'motions': {}}
    data['geometry_identical'] = all(data['geometry_by_control'].values())
    figures = []
    for before_file in sorted((ROOT / 'before').glob(f'{stem}_*.png')):
        after_file = ROOT / 'after' / before_file.name
        name = before_file.stem.removeprefix(stem + '_')
        with Image.open(before_file) as before, Image.open(after_file) as after:
            changed = difference_count(before, after)
            data['screenshots'][name] = {'changed_pixels': changed, 'total_pixels': before.width * before.height}
            if name == 'rest' and 'navigation' in before_geometry:
                bounds = crop(before_geometry['navigation'], before.size, 16)
                bnav, anav = before.crop(bounds), after.crop(bounds)
                bnav.save(SCREENSHOTS / f'{stem}_navigation_before.png')
                anav.save(SCREENSHOTS / f'{stem}_navigation_after.png')
                ImageChops.difference(bnav.convert('RGB'), anav.convert('RGB')).save(SCREENSHOTS / f'{stem}_navigation_diff.png')
                data['navigation'] = {'changed_pixels': difference_count(bnav, anav),
                                      'total_pixels': bnav.width * bnav.height, 'crop': bounds}
        bn, an = f'before_{before_file.name}', f'after_{after_file.name}'
        shutil.copy2(before_file, SCREENSHOTS / bn)
        shutil.copy2(after_file, SCREENSHOTS / an)
        figures.append(f'<article><h3>{html.escape(name.replace("_", " ").title())}</h3>'
                       f'<p>{changed:,} changed pixels of {data["screenshots"][name]["total_pixels"]:,}.</p>'
                       f'<div class="pair"><figure><a href="screenshots/{bn}"><img src="screenshots/{bn}"></a><figcaption>Before</figcaption></figure>'
                       f'<figure><a href="screenshots/{an}"><img src="screenshots/{an}"></a><figcaption>After at rest</figcaption></figure></div></article>')
    for after_file in sorted((ROOT / 'after').glob(f'{stem}_*_pressed.png')):
        shutil.copy2(after_file, SCREENSHOTS / f'after_{after_file.name}')
    for frames_dir in sorted((ROOT / 'after' / 'frames').glob(f'{stem}_*')):
        action = frames_dir.name.removeprefix(stem + '_')
        paths = sorted(frames_dir.glob('*.png'))
        if not paths:
            continue
        with Image.open(paths[0]) as first:
            bounds = (0, 80, first.width, min(740, first.height)) if 'cancel' in action else crop(after_geometry[action], first.size)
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
        data['motions'][action] = {'gif': f'animations/{name}', 'source_frames': len(paths), 'crop': bounds, 'interpolation': False}
        pressed = ROOT / 'after' / f'{stem}_{action}_pressed.png'
        settled = ROOT / 'after' / f'{stem}_{action}_settled.png'
        if settled.exists():
            with Image.open(settled) as a, Image.open(paths[0]) as b:
                changed = difference_count(a, b)
                if 'cancel' in action:
                    data['scroll_outcomes'][action] = {
                        'changed_pixels_vs_initial_view': changed,
                        'expected': 'Viewport content moves during an actual scroll; this is not a resting-state layout comparison.'}
                else:
                    data['settled_comparisons'][action] = changed
        label = html.escape(action.replace('_', ' ').title())
        figures.append(f'<figure><h3>{label}</h3><a href="animations/{name}"><img src="animations/{name}"></a>'
                       f'<figcaption>{len(paths)} actual Flutter frames. '
                       + (f'<a href="screenshots/after_{pressed.name}">Full pressed screenshot</a>' if pressed.exists() else 'Real scroll cancellation')
                       + '</figcaption></figure>')
    comparisons[stem] = data
    sections.append(f'<section><h2>{html.escape(stem.replace("_", " ").title())}</h2>'
                    f'<p>Original control geometry identical: {data["geometry_identical"]}.</p>{"".join(figures)}</section>')

(ROOT / 'comparison.json').write_text(json.dumps(comparisons, indent=2), encoding='utf-8')
shutil.copy2(ROOT / 'comparison.json', ROOT / 'SCREENSHOT_COMPARISONS.json')
shutil.copy2(ROOT / 'comparison.json', PORTABLE / 'SCREENSHOT_COMPARISONS.json')
(PORTABLE / 'evidence_index.html').write_text('''<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width"><title>Balnadu Step 3 — actual Flutter visual evidence</title>
<style>body{margin:0;background:#fff9f0;color:#38251e;font:16px system-ui;line-height:1.5}main{max-width:1000px;margin:auto;padding:24px}h1{font-size:34px}section{border-top:1px solid #d8c8b0;margin-top:40px;padding-top:20px}.pair{display:flex;gap:18px;flex-wrap:wrap}figure{margin:20px 0;max-width:390px}.pair figure{margin:0;flex:1;min-width:260px}img{max-width:100%;border-radius:12px}figcaption{padding:8px 0}a{color:#805500}article{margin-bottom:35px}</style>
<main><p>BALNADU / STEP 3</p><h1>Search and Settings press feedback.</h1>
<p>Real production Flutter widgets, actual app artwork and local fonts. Both phases use identical English, light/dark, 390 × 844 fixtures. Search is rendered inside Home with the original navigation; Settings uses its production screen without a signed-in account fixture.</p>
<p>Bounce recordings use a real pointer down, 264 ms hold, then pointer cancellation so the return spring can remain visible. Valid tap behavior is checked separately; these recordings do not wait for the spring before navigation. No frame interpolation. These samples are host Flutter renders, not physical Android recordings or device FPS evidence.</p>
<p><a href="SCREENSHOT_COMPARISONS.json">Exact pixel and geometry comparisons</a> · <a href="index.html">Main review package</a></p>'''
    + ''.join(sections) + '</main></html>', encoding='utf-8')
print(json.dumps({'comparisons': comparisons, 'portable_root': str(PORTABLE.resolve()),
                  'screenshot_files': len(list(SCREENSHOTS.glob('*.png'))),
                  'animations': len(list(ANIMATIONS.glob('*.gif')))}, indent=2))
