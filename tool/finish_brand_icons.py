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

sheet = Image.new('RGB', (980, 540), '#e5e0d8')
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
    sheet.paste(viewport, (20+i*290, 24), mask)
    draw.text((20+i*290, 255), shape+' mask', fill='black')

# Show generated raster assets enlarged with nearest-neighbour resampling so
# the source pixel sizes and small-size detail can be judged honestly.
samples = [
    ('Small launcher · 48px', Image.open(ROOT/'android/app/src/main/res/mipmap-mdpi/ic_launcher.png').convert('RGBA'), (48, 48), 96, 20),
    ('Favicon · 32px', Image.open(ROOT/'web/favicon.png').convert('RGBA'), (32, 32), 96, 250),
    ('Web maskable · 192px', Image.open(ROOT/'web/icons/Icon-maskable-192.png').convert('RGBA'), (192, 192), 144, 520),
]
for label, image, _, display, x in samples:
    sample = image.resize((display, display), Image.Resampling.NEAREST)
    sheet.paste(sample, (x, 320), sample if sample.mode == 'RGBA' else None)
    draw.text((x, 478), label, fill='black')
output = ROOT / 'build/branding/icon-review.png'
output.parent.mkdir(parents=True, exist_ok=True)
sheet.save(output)
print(output)
