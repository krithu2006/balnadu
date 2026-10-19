"""Compare real Flutter frames, audit exterior pixels, and encode motion evidence."""

import argparse
import html
import json
from pathlib import Path
import shutil
import subprocess

from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageStat


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--ffmpeg')
    args = parser.parse_args()
    ffmpeg = args.ffmpeg or shutil.which('ffmpeg')
    if not ffmpeg:
        import imageio_ffmpeg
        ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
    root = Path('.codex-review/reader_visual_bugs').resolve()
    font = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 21)
    cards, motions, audit = [], [], []
    for after in sorted((root / 'after').glob('frame_*.json')):
        stem = after.stem
        new = json.loads(after.read_text())
        old = json.loads((root / 'before' / after.name).read_text())
        assert new == old, f'Geometry changed: {stem}'
        left, top, width, height = new['frame']
        right, bottom = left + width, top + height
        scale = 1.5

        def box(l, t, r, b):
            return tuple(round(v * scale) for v in [l, t, r, b])

        before = Image.open(root / 'before' / f'{stem}.png').convert('RGB')
        after_image = Image.open(root / 'after' / f'{stem}.png').convert('RGB')
        control = Image.open(root / 'before' / f'{stem}_shadow_control.png').convert('RGB')
        art = box(left + 12, top + 12, right - 12, bottom - 12)
        interior = ImageChops.difference(before.crop(art), after_image.crop(art))
        interior_maximum = max(high for low, high in interior.getextrema())
        # At 430dp the floating glass magnifier overlaps the frame's top-right
        # corner. Its backdrop legitimately changes when the shadow beneath it
        # disappears. Check source artwork outside that control separately.
        interior.paste((0, 0, 0), (
            max(0, interior.width - round(72 * scale)), 0,
            interior.width, min(interior.height, round(72 * scale)),
        ))
        assert interior.getbbox() is None, stem
        assert interior_maximum <= 2, (stem, interior_maximum)
        outside = box(left + 20, bottom + 1, right - 20, bottom + 25)
        removed = ImageChops.difference(before.crop(outside), control.crop(outside))
        residual = ImageChops.difference(after_image.crop(outside), control.crop(outside))
        maximum = max(maximum for minimum, maximum in residual.getextrema())
        mean_removed = sum(ImageStat.Stat(removed).mean) / 3
        assert maximum <= 1, (stem, maximum)
        assert mean_removed > .5, (stem, mean_removed)
        audit.append(dict(case=stem, unchangedFrameBounds=True,
                          unchangedArtworkPixelsOutsideFloatingControl=True,
                          floatingControlMaxCompositingDelta=interior_maximum,
                          afterMatchesShadowControlMaxDelta=maximum,
                          removedExteriorMeanRgbDelta=round(mean_removed, 3)))
        region = box(max(0, left - 12), bottom - 30,
                     min(new['width'], right + 12), min(844, bottom + 58))
        crops = [before.crop(region), after_image.crop(region)]
        pair = Image.new('RGB', (crops[0].width * 2 + 20, crops[0].height + 38), '#1b2c32')
        draw = ImageDraw.Draw(pair)
        draw.text((12, 6), 'Before', font=font, fill='#e8fffe')
        draw.text((crops[0].width + 32, 6), 'After', font=font, fill='#e8fffe')
        pair.paste(crops[0], (0, 38))
        pair.paste(crops[1], (crops[0].width + 20, 38))
        pair.save(root / f'comparison_{stem}.png')
        cards.append(f'<section><h3>{html.escape(stem.replace("_", " "))}</h3>'
                     f'<img class="wide" src="comparison_{stem}.png">'
                     f'<p>Artwork outside the floating control and frame geometry unchanged. Exterior shadow removed '
                     f'(mean RGB difference {mean_removed:.2f}); final exterior matches the isolated '
                     f'shadow-removal control within {maximum}/255.</p>'
                     f'<details><summary>Original full captures</summary><div class="pair">'
                     f'<img src="before/{stem}.png"><img src="after/{stem}.png"></div></details></section>')
    assert len(audit) == 12, 'Expected both styles, modes, and all three widths'
    for trace_path in sorted((root / 'after').glob('motion_*_trace.json')):
        stem = trace_path.name.removesuffix('_trace.json')
        trace = json.loads(trace_path.read_text())
        baseline = json.loads((root / 'before' / trace_path.name).read_text())
        assert len(trace) == len(baseline)
        for old, new in zip(baseline, trace):
            assert abs(old['position'] - new['position']) < .0001
            assert old['committed'] == new['committed']
            for k in new.keys() & old.keys():
                if k.startswith('page_'):
                    assert old[k] == new[k], (stem, new['frame'], k)
        initial = trace[0]['committed']
        for record in trace:
            progress = abs(record['position'] - record['committed'])
            if .01 < progress < .99:
                assert record['layered']
        if stem.startswith('motion_comic_'):
            mode = stem.removeprefix('motion_comic_')
            expected = Image.open(root / 'after' / f'frame_verticalFlow_{mode}_390.png').convert('RGB')
            for action in ['forward_100', 'after_navigation', 'after_zoom_reset', 'after_wheel']:
                record = next(r for r in trace if r['action'] == action)
                l, t, w, h = record['frameBounds']
                region = tuple(round(v * 1.5) for v in [l + 20, t + h + 1, l + w - 20, t + h + 25])
                actual = Image.open(root / 'after' / f'{stem}_{action}.png').convert('RGB')
                delta = ImageChops.difference(expected.crop(region), actual.crop(region))
                assert delta.getbbox() is None, (stem, action, delta.getextrema())
                audit.append(dict(case=f'{stem}_{action}', cleanExteriorAfterInteraction=True,
                                  maxBackgroundRgbDelta=0))
        video = f'{stem}_comparison.mp4'
        command = [
            str(ffmpeg), '-hide_banner', '-loglevel', 'error', '-y',
            '-framerate', '20', '-i', str(root / 'before' / 'frames' / stem / '%04d.png'),
            '-framerate', '20', '-i', str(root / 'after' / 'frames' / stem / '%04d.png'),
            '-filter_complex', 'hstack=inputs=2,pad=ceil(iw/2)*2:ceil(ih/2)*2',
            '-c:v', 'libx264', '-preset', 'fast', '-crf', '20', '-threads', '2',
            '-pix_fmt', 'yuv420p', '-movflags', '+faststart', str(root / video),
        ]
        latest_input = max(trace_path.stat().st_mtime,
                           (root / 'before' / trace_path.name).stat().st_mtime)
        if not (root / video).exists() or (root / video).stat().st_mtime < latest_input:
            subprocess.run(command, check=True)
        contacts = []
        for direction in ['forward', 'backward']:
            names = ([f'{stem}_forward_{n:03d}.png' for n in [0, 25, 50, 75, 100]]
                     if direction == 'forward' else
                     [f'{stem}_forward_100.png'] + [f'{stem}_backward_{n:03d}.png' for n in [25, 50, 75, 100]])
            shots = [root / 'after' / name for name in names]
            width = 190
            montage = Image.new('RGB', (width * len(shots), 440), '#1b2c32')
            for i, shot in enumerate(shots):
                image = Image.open(shot)
                image.thumbnail((width, 408))
                montage.paste(image, (i * width, 32))
                ImageDraw.Draw(montage).text((i * width + 8, 3), f'{i * 25}%', font=font, fill='#e8fffe')
            name = f'{stem}_{direction}_contact.png'
            montage.save(root / name)
            contacts.append(f'<img class="wide" src="{name}">')
        motions.append(f'<section><h3>{html.escape(stem.replace("_", " "))}</h3>'
                       f'<p>Before (left), after (right). {len(trace)} real frames per side at 20 fps. '
                       f'Same pointer inputs, page geometry and commits; initial page {initial + 1}. '
                       f'<a href="after/{trace_path.name}">Paint geometry trace</a></p>'
                       f'<video controls preload="metadata" src="{video}"></video>' + ''.join(contacts) + '</section>')
        if stem.startswith('motion_comic_'):
            motions[-1] = motions[-1].removesuffix('</section>') + (
                '<details><summary>Settled frame after interaction</summary><div class="pair">' +
                ''.join(f'<figure><img loading="lazy" src="after/{stem}_{action}.png"><figcaption>{action.replace("_", " ")}</figcaption></figure>'
                        for action in ['forward_100', 'after_navigation', 'after_zoom_reset', 'after_wheel']) +
                '</div></details></section>')
    assert len(motions) == 4
    (root / 'visual-audit.json').write_text(json.dumps(audit, indent=2))
    (root / 'index.html').write_text('''<!doctype html>
<html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Balnadu reader shadow and manuscript verification</title>
<style>body{max-width:1200px;margin:32px auto;padding:0 20px;background:#1b2c32;color:#e8fffe;font:16px system-ui;line-height:1.5}
h1{line-height:1.2}h2{margin-top:48px}h3{font-size:19px}section{border-top:1px solid #47656b;margin:28px 0;padding-top:10px}
.wide,video{max-width:100%;height:auto}video{width:780px}.pair{display:flex;gap:16px;overflow-x:auto}.pair img{width:320px}
a,summary{color:#91ded5}summary{cursor:pointer}</style>
<h1>Comic frame and Layered Manuscript verification</h1>
<p>The production correction removes only two permanent exterior shadows on the comic frame.
Artwork, black border, page engines, and the compact page wheel are unchanged.</p>
<p>These comparisons use the Flutter host software renderer, real production readers, artwork,
fonts and pointer events. Videos encode original frames without interpolation or retouching.
They establish host paint geometry, not physical Android runtime acceptance.</p>
<h2>Genuine page motion: before and after</h2><p>Forward, backward, held-gesture reversal,
fast swipe, Next/Previous, and comic zoom reset and wheel navigation.</p>
''' + '\n'.join(motions) + '<h2>Clean settled comic frame</h2>' + '\n'.join(cards) + '</html>', encoding='utf-8')
    print(f'Validated {len(audit)} pixel comparisons and {len(motions)} matched motion sequences.')


if __name__ == '__main__':
    main()
