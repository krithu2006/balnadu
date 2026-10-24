"""Package real Flutter story-detail evidence. Requires Pillow; no interpolation.

Run tool/story_detail_spring_review_test.dart with STORY_SPRING_PHASE=before
before production edits, then STORY_SPRING_PHASE=after after integration.
"""
from pathlib import Path
from PIL import Image, ImageChops
import html
import json

root = Path('.codex-review/story_detail_spring')
comparisons = {}
sections = []


def changed_pixels(first, second):
    red, green, blue = ImageChops.difference(first.convert('RGB'), second.convert('RGB')).split()
    maximum = ImageChops.lighter(ImageChops.lighter(red, green), blue)
    return first.width * first.height - maximum.histogram()[0]


for stem in ['light', 'dark', 'light_resume', 'dark_resume']:
    before = Image.open(root / 'before' / f'{stem}_rest.png').convert('RGBA')
    after = Image.open(root / 'after' / f'{stem}_rest.png').convert('RGBA')
    pixels = changed_pixels(before, after)
    before_geometry = json.loads((root / 'before' / f'{stem}_geometry.json').read_text())
    after_geometry = json.loads((root / 'after' / f'{stem}_geometry.json').read_text())
    comparisons[stem] = {
        'rest_changed_pixels': pixels,
        'total_pixels': before.width * before.height,
        'geometry_identical': before_geometry == after_geometry,
        'before_geometry': before_geometry,
        'after_geometry': after_geometry,
        'after_settled_changed_pixels': {},
    }
    for action in ['story', 'comic']:
        with Image.open(root / 'after' / f'{stem}_{action}_settled.png') as settled:
            comparisons[stem]['after_settled_changed_pixels'][action] = changed_pixels(after, settled)
    before.close()
    after.close()
    figures = []
    for action in ['story', 'comic']:
        paths = sorted((root / 'after' / 'frames' / f'{stem}_{action}').glob('*.png'))
        if not paths:
            raise RuntimeError(f'Missing rendered frames: {stem} {action}')
        frames = [Image.open(path).convert('RGB') for path in paths]
        # GIF timing follows the test clock: rest, 8 press samples, 20 release
        # samples. Crop only; no resize, generated or interpolated frames.
        durations = [450] + [33] * (len(frames) - 2) + [800]
        rectangles = list(after_geometry.values())
        left = max(0, int(min(r[0] for r in rectangles)) - 10)
        top = max(0, int(min(r[1] for r in rectangles)) - 14)
        right = min(frames[0].width, int(max(r[0] + r[2] for r in rectangles)) + 10)
        bottom = min(frames[0].height, int(max(r[1] + r[3] for r in rectangles)) + 14)
        crops = [frame.crop((left, top, right, bottom)) for frame in frames]
        crop_name = f'{stem}_{action}_buttons.gif'
        crops[0].save(root / crop_name, save_all=True, append_images=crops[1:],
                      duration=durations, loop=0)
        figures.append(
            f'<figure><a href="{crop_name}"><img src="{crop_name}" '
            f'alt="Actual Flutter {action} press and cancellation release"></a>'
            f'<figcaption>{action.title()} · press, hold, cancel, return to rest '
            f'· <a href="after/{stem}_rest.png">full resting screen</a> · '
            f'<a href="after/{stem}_{action}_pressed.png">pressed</a> · '
            f'<a href="after/{stem}_{action}_release.png">release</a></figcaption></figure>'
        )
        for frame in frames + crops:
            frame.close()
    label = stem.replace('_', ' ').title()
    sections.append(
        f'<section><h2>{html.escape(label)}</h2>'
        f'<p>Rest comparison: <strong>{pixels:,} changed pixels</strong> of '
        f'{comparisons[stem]["total_pixels"]:,}. Button geometry identical: '
        f'<strong>{comparisons[stem]["geometry_identical"]}</strong>.</p>'
        f'<div class="pair"><figure><a href="before/{stem}_rest.png">'
        f'<img class="screen" src="before/{stem}_rest.png" alt="Before at rest"></a>'
        '<figcaption>Before production integration</figcaption></figure>'
        f'<figure><a href="after/{stem}_rest.png">'
        f'<img class="screen" src="after/{stem}_rest.png" alt="After at rest"></a>'
        '<figcaption>After production integration, at rest</figcaption></figure></div>'
        f'<div class="motions">{"".join(figures)}</div></section>'
    )

(root / 'comparison.json').write_text(json.dumps(comparisons, indent=2), encoding='utf-8')
(root / 'index.html').write_text('''<!doctype html><meta charset="utf-8">
<meta name="viewport" content="width=device-width">
<title>Balnadu Story Detail — spring feedback evidence</title>
<style>body{margin:0;color:#38251e;background:#fff9f0;font:16px system-ui;line-height:1.5}
main{max-width:960px;padding:28px 20px;margin:auto}h1{font-size:34px;letter-spacing:-1px}
section{margin:36px 0;border-top:1px solid #d8c8b0;padding-top:20px}
.pair,.motions{display:flex;gap:20px;flex-wrap:wrap}figure{margin:0;flex:1;min-width:250px}
img{max-width:100%;border-radius:16px}.screen{max-width:390px;width:100%}
.motions{margin-top:24px}.motions img{width:100%}figcaption{padding:8px 0 18px}a{color:#805500}
</style><main><p>BALNADU / STEP 1</p><h1>Story Detail press feedback.</h1>
<p>Actual production Flutter widgets, artwork and locally cached application fonts,
rendered on the host at 390 × 844 logical pixels. Identical fixtures were captured
before and after the production integration.</p>
<p>Animations are real pointer-down / hold / pointer-cancel sequences sampled every
33 ms with the Flutter test clock. Cancellation shows the actual return spring
while keeping Story Detail visible. Valid pointer-up follows the existing reader
navigation immediately; the continuous return animation is therefore demonstrated
using cancellation. GIFs crop rendered pixels only and do not interpolate frames.
These are interaction samples, not frame-rate measurements or Android recordings.</p>
<p><a href="comparison.json">Pixel and geometry comparison data</a></p>
''' + ''.join(sections) + '</main>', encoding='utf-8')
print(json.dumps({stem: {'changed_pixels': data['rest_changed_pixels'],
                         'geometry_identical': data['geometry_identical']}
                  for stem, data in comparisons.items()}, indent=2))
print(f'Gallery: {(root / "index.html").resolve()}')
