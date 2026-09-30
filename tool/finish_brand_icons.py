"""Run after dart run flutter_launcher_icons. Requires Pillow.

Adds safe padding to web maskable outputs (the generator does not), syncs
public icons in the checked-in client bundle, and writes a visual review sheet.
No source logo artwork is changed.
"""
from pathlib import Path
import shutil
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
source = Image.open(ROOT / 'assets/logo/app_logo.png').convert('RGB')
background = '#04365F'
for size in (192, 512):
    canvas = Image.new('RGB', (size, size), background)
    side = round(size * .8)
    canvas.paste(source.resize((side, side), Image.Resampling.LANCZOS),
                 ((size - side) // 2,) * 2)
    canvas.save(ROOT / f'web/icons/Icon-maskable-{size}.png')
for relative in ('favicon.png', 'icons/Icon-192.png', 'icons/Icon-512.png',
                 'icons/Icon-maskable-192.png', 'icons/Icon-maskable-512.png'):
    target = ROOT / 'client' / relative
    if target.parent.exists():
        shutil.copyfile(ROOT / 'web' / relative, target)

sheet = Image.new('RGB', (900, 560), '#e5e0d8')
draw = ImageDraw.Draw(sheet)
# Android's 108-unit layer has a central 72-unit mask viewport.
layer = Image.new('RGB', (432, 432), background)
side = round(432 * .68)  # configured 16% inset on each side
layer.paste(source.resize((side, side), Image.Resampling.LANCZOS),
            ((432 - side) // 2,) * 2)
viewport = layer.crop((72, 72, 360, 360)).resize((220, 220))
for i, shape in enumerate(('Circle', 'Rounded square', 'Squircle')):
    mask = Image.new('L', (220, 220))
    d = ImageDraw.Draw(mask)
    if i == 0:
        d.ellipse((0, 0, 219, 219), fill=255)
    elif i == 1:
        d.rounded_rectangle((0, 0, 219, 219), radius=44, fill=255)
    else:
        for y in range(220):
            for x in range(220):
                if abs((x-109.5)/109.5)**4 + abs((y-109.5)/109.5)**4 <= 1:
                    mask.putpixel((x, y), 255)
    sheet.paste(viewport, (30+i*290, 40), mask)
    draw.text((30+i*290, 275), shape, fill='black')
for i, color in enumerate(('#fef1e1', '#17110e')):
    x = 30+i*290
    draw.rounded_rectangle((x, 325, x+220, 510), 20, fill=color)
    sheet.paste(source.resize((72, 72), Image.Resampling.LANCZOS), (x+74, 365))
    draw.text((x, 520), 'About logo at 72px: '+('light' if i == 0 else 'dark'), fill='black')
sheet.paste(Image.open(ROOT/'web/icons/Icon-maskable-192.png'), (610, 325))
draw.text((610, 520), 'Web maskable (20% total padding)', fill='black')
output = ROOT / 'build/branding/icon-review.png'
output.parent.mkdir(parents=True, exist_ok=True)
sheet.save(output)
print(output)
