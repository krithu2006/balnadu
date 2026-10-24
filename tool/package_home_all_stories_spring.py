"""Package actual production Flutter Step 2 evidence, with no frame interpolation.

Run home_all_stories_spring_review_test.dart before and after production edits.
The source View All button is captured because All Stories is reached from
Search in the current app. Its baseline is evidence, not a claim of integration.
"""
from pathlib import Path
from PIL import Image, ImageChops
import html
import json
import math

ROOT = Path('.codex-review/home_all_stories_spring')
search_source = Path('lib/screens/search_tab.dart').read_text(encoding='utf-8')
view_all_integrated = 'SpringPressFeedback' in search_source.split('class _SectionHeading')[1].split('class _StoryRail')[0]


def changed_pixels(first, second):
    difference = ImageChops.difference(first.convert('RGBA'), second.convert('RGBA'))
    channels = difference.split()
    maximum = channels[0]
    for channel in channels[1:]:
        maximum = ImageChops.lighter(maximum, channel)
    return first.width * first.height - maximum.histogram()[0]


def crop_rect(values, width, height, padding=12):
    x, y, w, h = values
    return (max(0, math.floor(x) - padding), max(0, math.floor(y) - padding),
            min(width, math.ceil(x + w) + padding), min(height, math.ceil(y + h) + padding))


comparisons = {}
sections = []
nav_sections = []
geometry_files = sorted((ROOT / 'before').glob('*_geometry.json'))
stems = [path.stem.removesuffix('_geometry') for path in geometry_files]


def owner(name):
    return max((stem for stem in stems if name.startswith(f'{stem}_')), key=len)


for before_geometry_file in geometry_files:
    stem = before_geometry_file.stem.removesuffix('_geometry')
    before_geometry = json.loads(before_geometry_file.read_text())
    after_geometry = json.loads((ROOT / 'after' / before_geometry_file.name).read_text())
    common_geometry = {key: before_geometry[key] == after_geometry.get(key)
                       for key in before_geometry}
    data = {'geometry_identical': all(common_geometry.values()),
            'geometry_by_control': common_geometry, 'before_geometry': before_geometry,
            'after_geometry': after_geometry, 'screenshots': {}, 'motions': {}}
    figures = []
    for before_file in sorted((ROOT / 'before').glob(f'{stem}_*.png')):
        if owner(before_file.stem) != stem:
            continue
        name = before_file.stem.removeprefix(f'{stem}_')
        after_file = ROOT / 'after' / before_file.name
        if not after_file.exists():
            raise RuntimeError(f'Missing matching after capture: {after_file}')
        with Image.open(before_file) as before, Image.open(after_file) as after:
            changed = changed_pixels(before, after)
            data['screenshots'][name] = {'changed_pixels': changed,
                                         'total_pixels': before.width * before.height}
            if name == 'rest' and 'navigation' in before_geometry:
                box = crop_rect(before_geometry['navigation'], before.width, before.height, 16)
                before_nav, after_nav = before.crop(box), after.crop(box)
                nav_name = f'{stem}_navigation'
                before_nav.save(ROOT / f'{nav_name}_before.png')
                after_nav.save(ROOT / f'{nav_name}_after.png')
                nav_diff = ImageChops.difference(before_nav.convert('RGB'), after_nav.convert('RGB'))
                nav_diff.save(ROOT / f'{nav_name}_diff.png')
                data['navigation'] = {'changed_pixels': changed_pixels(before_nav, after_nav),
                                      'total_pixels': before_nav.width * before_nav.height,
                                      'crop': box}
                nav_sections.append(f'<article><h3>{html.escape(stem.replace("_", " ").title())}</h3>'
                    f'<p>{data["navigation"]["changed_pixels"]:,} changed pixels; unchanged geometry.</p>'
                    f'<div class="pair"><figure><img src="{nav_name}_before.png"><figcaption>Before</figcaption></figure>'
                    f'<figure><img src="{nav_name}_after.png"><figcaption>After</figcaption></figure></div>'
                    f'<p><a href="{nav_name}_diff.png">Exact difference image</a></p></article>')
        figures.append(f'<article><h3>{html.escape(name.replace("_", " ").title())}</h3>'
            f'<p><strong>{changed:,} changed resting pixels</strong>.</p>'
            f'<div class="pair"><figure><a href="before/{before_file.name}"><img class="screen" src="before/{before_file.name}"></a>'
            '<figcaption>Before</figcaption></figure>'
            f'<figure><a href="after/{after_file.name}"><img class="screen" src="after/{after_file.name}"></a>'
            '<figcaption>After</figcaption></figure></div></article>')
    animations = []
    for folder in sorted((ROOT / 'after' / 'frames').glob(f'{stem}_*')):
        if owner(folder.name) != stem:
            continue
        action = folder.name.removeprefix(f'{stem}_')
        paths = sorted(folder.glob('*.png'))
        if not paths:
            continue
        # Crop actual rendered frames only. Scrolling retains enough surrounding
        # content to show the viewport taking ownership of the pointer.
        first = Image.open(paths[0])
        if 'cancel' in action:
            box = (0, 70, first.width, min(740, first.height))
        else:
            box = crop_rect(after_geometry[action], first.width, first.height)
        first.close()
        frames = []
        for path in paths:
            with Image.open(path) as image:
                frames.append(image.convert('RGB').crop(box).quantize(colors=256, method=Image.Quantize.FASTOCTREE))
        gif_name = f'{stem}_{action}.gif'
        durations = [450] + [33] * (len(frames) - 2) + [800]
        if 'cancel' in action:
            durations[1] = 140
        frames[0].save(ROOT / gif_name, save_all=True, append_images=frames[1:],
                       duration=durations, loop=0, disposal=2)
        for frame in frames:
            frame.close()
        data['motions'][action] = {'gif': gif_name, 'source_frames': len(paths),
                                  'crop': box, 'interpolation': False}
        label = action.replace('_', ' ').title()
        if action == 'view_all' and not view_all_integrated:
            label += ' — existing Material feedback, unchanged'
        animations.append(f'<figure><a href="{gif_name}"><img src="{gif_name}"></a>'
            f'<figcaption>{html.escape(label)} · '
            f'<a href="after/frames/{folder.name}/">{len(paths)} actual Flutter frames</a></figcaption></figure>')
    data['settled_comparisons'] = {}
    for action in ['spotlight', 'explore', 'continuation', 'view_all', 'tile', 'utility']:
        settled_file = ROOT / 'after' / f'{stem}_{action}_settled.png'
        reference = 'explore_rest' if action == 'explore' else 'view_all_rest' if action == 'view_all' else 'rest'
        reference_file = ROOT / 'after' / f'{stem}_{reference}.png'
        if settled_file.exists():
            with Image.open(settled_file) as settled, Image.open(reference_file) as rest:
                data['settled_comparisons'][action] = changed_pixels(settled, rest)
    comparisons[stem] = data
    sections.append(f'<section><h2>{html.escape(stem.replace("_", " ").title())}</h2>'
        f'<p>Original hit-test geometry identical: <strong>{data["geometry_identical"]}</strong>.</p>'
        + ''.join(figures) + f'<div class="motions">{"".join(animations)}</div></section>')

(ROOT / 'comparison.json').write_text(json.dumps(comparisons, indent=2), encoding='utf-8')
(ROOT / 'index.html').write_text('''<!doctype html><meta charset="utf-8">
<meta name="viewport" content="width=device-width">
<title>Balnadu Home and All Stories — Step 2 spring evidence</title>
<style>body{margin:0;background:#fff9f0;color:#38251e;font:16px system-ui;line-height:1.5}
main{max-width:1050px;padding:28px 22px;margin:auto}h1{font-size:34px;letter-spacing:-1px}
section{margin-top:40px;border-top:1px solid #d8c8b0;padding-top:22px}article{margin:24px 0}
.pair,.motions{display:flex;gap:20px;flex-wrap:wrap}figure{margin:0;flex:1;min-width:250px}
img{max-width:100%;border-radius:16px}.screen{width:390px}.motions{margin-top:30px}
.motions figure{flex:0 1 390px}.motions img{width:100%}figcaption{padding:8px 0 16px}a{color:#805500}
</style><main><p>BALNADU / STEP 2</p><h1>Home and All Stories spring feedback.</h1>
<p>Actual production Flutter widgets, real application artwork, and local application fonts.
Light and dark mode, 390 × 844 logical pixels, identical before/after fixtures.
Home's existing navigation hint is allowed to settle before either capture.</p>
<p>Press sequences use real pointer-down, hold, and pointer-cancel to show the return spring
while retaining the screen. Valid taps preserve immediate route navigation. Scroll samples
start on a card and move the same pointer until its scrollable wins. GIFs crop actual rendered
pixels without interpolation. These are host interaction samples, not Android recordings or
device frame-rate measurements.</p>
<p>The production View All entry is located on Search. Its resting capture documents the
existing path into All Stories; see the implementation report for the explicitly scoped decision
about its spring feedback.</p><p><a href="comparison.json">Exact pixel and geometry data</a></p>
<section><h2>Locked Home navigation: separate comparison</h2>''' + ''.join(nav_sections)
    + '</section>' + ''.join(sections) + '</main>', encoding='utf-8')
print(json.dumps({stem: {'screenshots': value['screenshots'],
                        'geometry_identical': value['geometry_identical'],
                        'navigation': value.get('navigation'),
                        'settled_comparisons': value['settled_comparisons']}
                  for stem, value in comparisons.items()}, indent=2))
print(f'Gallery: {(ROOT / "index.html").resolve()}')
