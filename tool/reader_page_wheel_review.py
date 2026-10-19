"""Package real Flutter pointer-driven review frames into MP4s and a gallery.

First run: flutter test tool/reader_page_wheel_review_test.dart
Then run this file with --ffmpeg PATH, or install imageio-ffmpeg for discovery.
No source frame is retouched and no intermediate animation frames are invented.
"""

import argparse
import html
import json
import math
from pathlib import Path
import shutil
import subprocess


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--root', default='.codex-review/page_wheel')
    parser.add_argument('--ffmpeg')
    args = parser.parse_args()
    root = Path(args.root).resolve()
    ffmpeg = args.ffmpeg or shutil.which('ffmpeg')
    if not ffmpeg:
        import imageio_ffmpeg
        ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
    cards = []
    for trace_path in sorted(root.glob('*_trace.json')):
        stem = trace_path.name.removesuffix('_trace.json')
        trace = json.loads(trace_path.read_text(encoding='utf-8'))
        last = trace[-1]
        for record in trace:
            nearest = math.floor(record['wheelPositionZeroBased'] + .5)
            if nearest != record['committedZeroBased']:
                assert any(marker in record['caption'] for marker in ['Preview', 'पूर्वावलोकन', 'ಮುನ್ನೋಟ']), record
        assert abs(last['wheelPositionZeroBased'] - last['committedZeroBased']) < .001
        assert not any(marker in last['caption'] for marker in ['Preview', 'पूर्वावलोकन', 'ಮುನ್ನೋಟ'])
        video = root / f'{stem}.mp4'
        previews = [record for record in trace if record['action'] == 'holding preview']
        if previews:
            shutil.copyfile(
                root / 'frames' / stem / f'{previews[-1]["frame"]:04d}.png',
                root / f'{stem}_preview.png',
            )
        subprocess.run([
            str(ffmpeg), '-hide_banner', '-loglevel', 'error', '-y',
            '-framerate', '20', '-i', str(root / 'frames' / stem / '%04d.png'),
            '-vf', 'pad=ceil(iw/2)*2:ceil(ih/2)*2',
            '-c:v', 'libx264', '-preset', 'fast', '-crf', '20',
            '-pix_fmt', 'yuv420p', '-movflags', '+faststart', str(video),
        ], check=True)
        figures = ''.join(
            f'<figure><img loading="lazy" src="{p.name}"><figcaption>{html.escape(p.stem.removeprefix(stem + "_"))}</figcaption></figure>'
            for p in sorted(root.glob(f'{stem}_*.png'))
        )
        cards.append(
            f'<section><h2>{html.escape(stem.replace("_", " "))}</h2>'
            f'<video controls preload="metadata" poster="{stem}_page_1.png" src="{video.name}"></video>'
            f'<p>{len(trace)} actual Flutter frames. Final page {last["committedZeroBased"] + 1}; wheel and footer agree. '
            f'<a href="{trace_path.name}">Frame-by-frame state trace</a></p>'
            f'<div class="shots">{figures}</div></section>'
        )
        print(f'{video.name}: {len(trace)} frames, final page {last["committedZeroBased"] + 1}')
    if not cards:
        raise SystemExit('No completed Flutter captures found.')
    (root / 'index.html').write_text('''<!doctype html>
<html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Balnadu page navigation wheel — actual Flutter review</title>
<style>
body{max-width:1200px;margin:32px auto;padding:0 20px;background:#202523;color:#f6edda;font:16px system-ui;line-height:1.5}
a{color:#e5b957}h1{line-height:1.2}h2{font-size:20px;margin-top:40px}section{border-top:1px solid #58645e;margin-top:40px}
video{width:min(100%,390px);border-radius:16px}.shots{display:flex;gap:16px;overflow-x:auto;padding:12px 0}
figure{margin:0;flex:0 0 260px}img{width:260px;border-radius:14px}figcaption{font-size:13px;color:#d5d0c5}
</style><h1>Balnadu page navigation wheel</h1>
<p>Actual production Flutter readers, original artwork and fonts, driven by test pointer events.
Videos encode captured rendered frames at 20 fps, with no invented frames or retouching.
These are host software-renderer captures, not Android recordings. The available Android emulator
could not boot because the hypervisor driver is missing. Physical-device audio, vibration and GPU performance remain unverified.</p>
<p>Each sequence shows a wheel drag, a labeled preview, magnetic snapping, the resulting page change,
a neighboring-number tap, and an existing curl or manuscript gesture updating the wheel.
Comic sequences also show the floating magnifier and a wheel selection exiting artwork zoom safely.</p>
''' + '\n'.join(cards) + '</html>', encoding='utf-8')


if __name__ == '__main__':
    main()
