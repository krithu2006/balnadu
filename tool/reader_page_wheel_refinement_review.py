"""Build before/after comparisons from unretouched production Flutter captures."""

import html
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


def main():
    root = Path('.codex-review/page_wheel_refinement').resolve()
    font = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 24)
    cards = []
    for after in sorted((root / 'after').glob('*.png')):
        before = root / 'before' / after.name
        old = json.loads(before.with_suffix('.json').read_text(encoding='utf-8'))
        new = json.loads(after.with_suffix('.json').read_text(encoding='utf-8'))
        assert old['currentPage'] == new['currentPage'] == 20
        assert old['caption'] == new['caption']
        assert new['wheel']['width'] <= 180
        assert 42 <= new['wheel']['height'] <= 50
        with Image.open(before) as left, Image.open(after) as right:
            top = int((min(old['footer']['top'], new['footer']['top']) - 20) * 2)
            crops = [left.crop((0, top, left.width, left.height)),
                     right.crop((0, top, right.width, right.height))]
            comparison = Image.new('RGB', (left.width + right.width + 24, crops[0].height + 56), '#15262d')
            draw = ImageDraw.Draw(comparison)
            draw.text((16, 10), 'Before', fill='#e8fffe', font=font)
            draw.text((left.width + 40, 10), 'After', fill='#e8fffe', font=font)
            comparison.paste(crops[0], (0, 56))
            comparison.paste(crops[1], (left.width + 24, 56))
            comparison.save(root / f'comparison_{after.name}')
        title = html.escape(after.stem.replace('_', ' '))
        cards.append(
            f'<section><h2>{title}</h2><img class="detail" src="comparison_{after.name}" '
            f'alt="Before and after footer comparison: {title}">'
            f'<p>Wheel {old["wheel"]["width"]:.0f} × {old["wheel"]["height"]:.0f} dp → '
            f'{new["wheel"]["width"]:.0f} × {new["wheel"]["height"]:.0f} dp. '
            f'Page {new["currentPage"]}, same localized counter.</p>'
            f'<details><summary>Full reader screenshots</summary><div class="pair">'
            f'<figure><img src="before/{after.name}"><figcaption>Before</figcaption></figure>'
            f'<figure><img src="after/{after.name}"><figcaption>After</figcaption></figure>'
            f'</div></details></section>'
        )
        print(f'{after.stem}: {old["wheel"]} -> {new["wheel"]}')
    assert len(cards) == 6, 'Expected both readers in all three languages'
    (root / 'index.html').write_text('''<!doctype html>
<html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Balnadu reader footer refinement — before and after</title>
<style>
body{max-width:1120px;margin:32px auto;padding:0 20px;background:#15262d;color:#e8fffe;font:16px system-ui;line-height:1.5}
h1{line-height:1.2}h2{font-size:20px}section{margin:36px 0;border-top:1px solid #3b686d;padding-top:12px}
.detail{max-width:100%;height:auto}.pair{display:flex;gap:20px;overflow-x:auto;padding:16px 0}
figure{flex:0 0 320px;margin:0}figure img{width:320px}summary{cursor:pointer;color:#74e4da}figcaption{color:#b7dcdd}
</style><h1>Reader wheel and counter refinement</h1>
<p>Before and after: production Flutter readers, same page, locale, theme, and viewport.
Footer details are cropped from the full original captures below. No rendered content is retouched.
Peacock preserves the reference’s cyan glass; Signature keeps its warm accent.</p>
<p>Captured using the host software renderer with real artwork and fonts. These are not Android device captures.</p>
''' + '\n'.join(cards) + '</html>', encoding='utf-8')


if __name__ == '__main__':
    main()
