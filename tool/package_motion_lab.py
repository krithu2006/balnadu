"""Package actual Flutter frames as GIFs and an offline review gallery.
Run flutter test tool/motion_lab_review_test.dart first. Requires Pillow.
No generated or interpolated animation frames are added.
"""
from pathlib import Path
from PIL import Image
import html

root = Path('.codex-review/motion_lab')
names = ['Bouncy glass pill', 'Expanding reading companion', 'Magnetic selector',
         'Interactive glass lighting', 'Morphing reading action']
sections = []
for i, name in enumerate(names, 1):
    figures = []
    for mode in ['light', 'dark']:
        stem = f'{i}_{mode}'
        paths = sorted((root / 'frames' / stem).glob('*.png'))
        frames = [Image.open(p).convert('RGB') for p in paths]
        if not frames:
            raise RuntimeError(f'Missing Flutter frames for {stem}')
        frames[0].save(root / f'{stem}.gif', save_all=True, append_images=frames[1:],
                       duration=[33] * (len(frames)-1) + [700], loop=0)
        figures.append(f'<figure><img src="{stem}.gif" alt="{name}, {mode}"><figcaption>{mode.title()} · {len(frames)} Flutter-rendered frames</figcaption></figure>')
        for frame in frames:
            frame.close()
    sections.append(f'<section><h2>{i:02} {html.escape(name)}</h2><div>{"".join(figures)}</div></section>')
(root / 'index.html').write_text('''<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Balnadu Motion Lab — Flutter evidence</title><style>
body{margin:0;background:#fff9f0;color:#38251e;font:16px system-ui;line-height:1.5}main{max-width:960px;margin:auto;padding:32px 20px}
h1{font-size:36px;letter-spacing:-1px}section{margin-top:40px;border-top:1px solid #d8c8b0;padding-top:20px}
section>div{display:flex;gap:20px;flex-wrap:wrap}figure{margin:0;flex:1;min-width:240px}img{width:100%;max-width:390px;border-radius:24px}figcaption{padding:10px}
a{color:#805500}</style><main><p>BALNADU / DESIGN EXPLORATIONS</p><h1>Motion you can compare.</h1>
<p>Actual Flutter host renders driven by test pointer events. These GIFs show sampled frames at approximately 30 samples/second;
they do not measure runtime frame rate. No Android device validation or GPU performance claims.</p>
<p><a href="kn_large_text.png">Kannada at 2×</a> · <a href="hi_large_text.png">Hindi at 2×</a> · <a href="lab_header.png">Full lab header</a> · Run the development entry point for keyboard, drag and reduced-motion interaction.</p>
''' + ''.join(sections) + '</main>', encoding='utf-8')
print(f'Created 10 GIFs and gallery: {root.resolve() / "index.html"}')
