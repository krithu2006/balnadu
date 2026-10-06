"""Static review export; never writes to app assets or production code.

Requires reportlab >=4.4, uharfbuzz, Pillow and pypdf. Run from any directory:
  python tools/export_vidyucchora_review.py --font-dir PATH --render

Exports one PDF per locale. Missing standalone story art uses an unlettered
scene from that event's existing comic art, without modifying source assets.
"""
import argparse
import hashlib
import json
import math
from io import BytesIO
import re
from pathlib import Path
from xml.sax.saxutils import escape

import uharfbuzz  # Required: fail instead of silently exporting unshaped Indic text.
from PIL import Image, ImageStat
from pypdf import PdfReader
from reportlab.lib import colors
from reportlab.lib.enums import TA_LEFT
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.utils import ImageReader
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen import canvas
from reportlab.platypus import Paragraph

ROOT = Path(__file__).resolve().parents[1]
W, H = 595.2756, 841.8898
M = 44  # Comfortable storybook margins
WIDTH = W - 2 * M
INK = colors.HexColor('#292623')
GOLD = colors.HexColor('#967239')


def current_content():
    source = (ROOT / 'lib/data/vidyucchora_translations.dart').read_text(encoding='utf-8')
    data = {}
    for code in ['kn', 'en', 'hi']:
        match = re.search(r'const vidyucchora' + code.upper() + r'\s*=\s*<String, String>(\{.*?\n\});', source, re.S)
        assert match, f'Missing production locale {code}'
        data[code] = json.loads(re.sub(r',\s*}', '}', match[1]))
    story = (ROOT / 'lib/data/vidyucchora_story.dart').read_text(encoding='utf-8')
    comic = (ROOT / 'lib/data/vidyucchora_comic.dart').read_text(encoding='utf-8')
    count = int(re.search(r'vidyucchoraPageCount = (\d+)', story)[1])
    illustrated = {int(n) for n in re.search(r'vidyucchoraIllustratedPages = \{([^}]+)', story)[1].split(',')}
    # Guard the audited production mapping rather than silently guessing it.
    assert count == 20 and illustrated == {11, 12, 20}
    assert "number == 20" in story and 'moral.png' in story
    assert '/comic/page_' in comic and 'vidyucchoraPageCount' in comic
    manifest = json.loads((ROOT / 'docs/vidyucchora_artwork.json').read_text(encoding='utf-8'))
    pages = manifest['pages']
    assert len(pages) == count
    for n, page in enumerate(pages, 1):
        assert page['number'] == page['story_page'] == page['comic_page'] == n
        assert page['comic_asset'] == f'assets/stories/vidyucchora/comic/page_{n:02}.jpg'
        expected = f'assets/stories/vidyucchora/story/story_{n:02}.jpg' if n in [11, 12] else 'assets/stories/vidyucchora/moral.png' if n == count else None
        assert page['story_asset'] == expected
        for code, strings in data.items():
            assert all(k in strings for k in [f'p{n}', f'p{n}_title', f'c{n}_t', f'c{n}_b'])
            for i, side in enumerate(['t', 'b']):
                assert page['panels'][i]['caption'][code] == strings[f'c{n}_{side}']
                dialogue = page['panels'][i]['dialogue'][code]
                if dialogue:
                    assert dialogue['line'] == strings[f'c{n}_{side}_d']
    return data, pages


LABELS = {
    'kn': ('ಕಥೆ', 'ಚಿತ್ರಕಥೆ', 'ಪರಿಶೀಲನಾ ಪ್ರತಿ', 'ಕಥೆಯ ನೀತಿ'),
    'hi': ('कथा', 'चित्रकथा', 'समीक्षा प्रति', 'कहानी की सीख'),
    'en': ('Story Mode', 'Comic Book Mode', 'Review Copy', 'Moral of the Story'),
}


def comic_geometry():
    """Read the authored placement pockets from the current app data."""
    dart = (ROOT / 'lib/data/vidyucchora_comic.dart').read_text(encoding='utf-8')
    caption = dart.split('captionSafeZone:', 1)[1].split('sceneDescription:', 1)[0]
    clauses = re.findall(r"number == (\d+)(?: && side == '([tb])')?\s*\? const ComicOverlayZone\(([^)]+)\)", caption)
    default = re.search(r': const ComicOverlayZone\(([^)]+)\),\s*$', caption.strip())[1]
    defaults = tuple(float(v) for v in default.split(','))
    overrides = {(int(n), side or None): tuple(float(v) for v in values.split(',')) for n, side, values in clauses}
    # Fail visibly if the bubble geometry or unequal divider changes in-app.
    assert "number == 18 && side == 't'" in dart
    assert 'ComicOverlayZone(.02, .80, .96, .18)' in dart
    assert 'ComicOverlayZone(.02, .65, .96, .32)' in dart
    assert "heightWeight: number == 17 ? (side == 't' ? 54 : 46) : 1" in dart
    assert "kind: number == 9 || (number == 12 && side == 'b')" in dart
    return defaults, overrides


class Review:
    def __init__(self, path, code, strings, geometry):
        self.c = canvas.Canvas(str(path), pagesize=(W, H), pageCompression=1)
        self.c.setTitle(strings['title'] + ' - Balnadu ' + LABELS[code][2])
        self.c.setAuthor('Balnadu')
        self.c.setSubject('Story and comic review')
        self.c.setCreator('Balnadu')
        self.code, self.strings, self.geometry = code, strings, geometry
        self.number = 0
        self.records = []

    def para(self, text, size=12, leading=None, color=INK):
        return Paragraph(escape(text).replace('\n', '<br/>'), ParagraphStyle(
            'review', fontName={'en': 'Latin', 'kn': 'Kannada', 'hi': 'Hindi'}[self.code],
            fontSize=size, leading=leading or size * 1.45, textColor=color,
            alignment=TA_LEFT, shaping=1))

    def draw(self, p, y, width=WIDTH, x=M):
        height = p.wrap(width, H)[1]
        p.drawOn(self.c, x, y - height)
        return y - height

    def watermark(self):
        """Small repeated words over the full page, including the artwork."""
        c = self.c
        c.saveState()
        c.setFillColor(colors.HexColor('#808080'))
        c.setFillAlpha(.12)
        c.setFont('Helvetica', 12)
        for row, y in enumerate(range(15, int(H), 44)):
            for x in range(-20 + (row % 2) * 35, int(W) + 20, 70):
                c.saveState()
                c.translate(x, y)
                c.rotate(32)
                c.drawString(0, 0, 'balnadu')
                c.restoreState()
        c.restoreState()

    def finish(self):
        if self.number:
            self.watermark()
            self.c.showPage()

    def new(self, mode, event=None):
        self.finish()
        self.number += 1
        c = self.c
        c.setFillColor(colors.HexColor('#fffdf9'))
        c.rect(0, 0, W, H, fill=1, stroke=0)
        label = LABELS[self.code][mode]
        self.draw(self.para(label, 10, color=GOLD), H - M)
        c.setFillColor(GOLD)
        c.setFont('Latin', 8)
        c.drawRightString(W - M, 25, str(self.number))
        self.records.append({'pdf_page': self.number, 'mode': mode, 'event': event,
                             'images': [], 'overlays': []})
        return H - M - 32

    def art(self, path, top, max_height, max_width=WIDTH, story_scene=False, event=None):
        with Image.open(path) as im:
            im = im.convert('RGB')
            if story_scene:
                # A scene illustration, with no captions or dialogue boxes.
                ratio = .54 if event == 17 else .50
                im = im.crop((0, 0, im.width, round(im.height * ratio)))
            iw, ih = im.size
            comic_art = '/comic/' in path.as_posix() and not story_scene
            sample = im.crop((int(iw * .45), int(ih * .12), int(iw * .92), int(ih * .40))) if comic_art else im.crop((int(iw * .2), 0, int(iw * .8), int(ih * .4)))
            mean = ImageStat.Stat(sample.resize((80, 80)).convert('L')).mean[0]
            im.thumbnail((1400, 1400), Image.Resampling.LANCZOS)
            encoded = BytesIO()
            im.save(encoded, format='JPEG', quality=90, optimize=True)
            encoded.seek(0)
        scale = min(max_width / iw, max_height / ih)
        w, h = iw * scale, ih * scale
        x, bottom = (W - w) / 2, top - h
        self.c.drawImage(ImageReader(encoded), x, bottom, w, h)
        self.image_watermark(x, bottom, w, h, mean,
                             comic='/comic/' in path.as_posix() and not story_scene)
        self.records[-1]['images'].append({'asset': str(path.relative_to(ROOT)),
                                         'scene_extract': story_scene, 'bounds': [x, bottom, w, h],
                                         'watermark': 'CONFIDENTIAL / BALNADU', 'opacity': .18})
        return x, bottom, w, h

    def image_watermark(self, x, bottom, w, h, mean, comic=False):
        """PDF-only protection, between artwork and localized lettering."""
        c = self.c
        c.saveState()
        clip = c.beginPath()
        clip.rect(x, bottom, w, h)
        c.clipPath(clip, stroke=0)
        c.setFillColor(colors.HexColor('#403a32') if mean > 145 else colors.white)
        c.setFillAlpha(.18)
        angle = math.radians(35)
        unit = pdfmetrics.stringWidth('CONFIDENTIAL', 'Helvetica-Bold', 1)
        rw = unit * math.cos(angle) + 1.4 * math.sin(angle)
        rh = unit * math.sin(angle) + 1.4 * math.cos(angle)
        size = min(w * (.56 if comic else .82) / rw, h * (.16 if comic else .40) / rh)
        # Upper-panel scenery keeps the protection clear of the centre gutter
        # captions and lower speech bands. Story faces are lower in the frame.
        c.translate(x + w * (.67 if comic else .5), bottom + h * .78)
        c.rotate(35)
        c.setFont('Helvetica-Bold', size)
        c.drawCentredString(0, size * .05, 'CONFIDENTIAL')
        c.setFont('Helvetica-Bold', size * .58)
        c.drawCentredString(0, -size * .65, 'BALNADU')
        c.restoreState()

    def title(self, y, n):
        return self.draw(self.para(str(n) + '. ' + self.strings[f'p{n}_title'], 16, 23, GOLD), y) - 16

    def cover(self):
        y = self.new(2)
        self.draw(self.para(self.strings['title'], 29, 43, GOLD), 680)
        self.draw(self.para(LABELS[self.code][2], 17), 570)
        self.draw(self.para(LABELS[self.code][0] + '  /  ' + LABELS[self.code][1], 16), 515)
        self.draw(self.para(self.strings['description'], 14), 430)
        self.art(ROOT / 'assets/stories/vidyucchora/moral.png', 340, 240)

    def story(self, n, page, moral=False):
        y = self.new(3 if moral else 0, None if moral else n)
        y = self.draw(self.para(self.strings[f'p{n}_title'], 16, 23, GOLD), y) - 16 if moral else self.title(y, n)
        blocks = self.strings[f'p{n}'].split('\n\n')
        size = 12.5
        while True:
            ps = [self.para(b, size) for b in blocks]
            text_height = sum(p.wrap(WIDTH, H)[1] + 9 for p in ps)
            art_height = min(285, y - 57 - text_height - 17)
            if art_height >= 145:
                break
            size -= .25
            assert size >= 10.5, (self.code, n, 'Story cannot fit legibly')
        separate = page['story_asset']
        _, bottom, _, _ = self.art(ROOT / (separate or page['comic_asset']), y,
                                   art_height, story_scene=not separate, event=n)
        y = bottom - 17
        for p in ps:
            y = self.draw(p, y) - 9
        assert y >= 48, (self.code, n, 'Story overflow', y)
        self.records[-1]['body_text'] = self.strings[f'p{n}']
        self.records[-1]['font_size'] = size

    def box(self, text, bounds, speech=False, speaker=None, thought=False):
        x, top, w, max_h = bounds
        padding = 7
        tail = 7 if speech else 0
        size = 14
        while True:
            p = self.para(text, size, size * 1.22)
            ph = p.wrap(w - 2 * padding, H)[1]
            sp = self.para(speaker, size * .72, size) if speaker and not thought else None
            sh = sp.wrap(w - 2 * padding, H)[1] + 3 if sp else 0
            h = ph + sh + padding * 2
            if h + tail <= max_h:
                break
            size -= .2
            assert size >= 8.5, (self.code, self.records[-1]['event'], 'Overlay too small')
        c = self.c
        c.setFillColor(colors.HexColor('#fff8e9') if not speech else colors.white)
        c.setStrokeColor(colors.HexColor('#33251c'))
        c.setLineWidth(.85)
        c.roundRect(x, top - h, w, h, 7 if speech else 2, stroke=1, fill=1)
        if speech:
            if thought:
                for dx, dy, radius in [(15, 3, 3), (10, 9, 1.8)]:
                    c.circle(x + dx, top - h - dy, radius, fill=1, stroke=1)
            else:
                shape = c.beginPath()
                shape.moveTo(x + 13, top - h + .5)
                shape.lineTo(x + 9, top - h - tail)
                shape.lineTo(x + 26, top - h + .5)
                c.drawPath(shape, fill=1, stroke=1)
        yy = top - padding
        if sp:
            yy = self.draw(sp, yy, w - 2 * padding, x + padding) - 3
        self.draw(p, yy, w - 2 * padding, x + padding)
        self.records[-1]['overlays'].append({'text': text, 'speaker': speaker,
            'kind': 'thought' if thought else 'speech' if speech else 'caption',
            'bounds': [x, top - h - tail, w, h + tail], 'pocket': list(bounds), 'font_size': size})

    def comic(self, n, page):
        y = self.title(self.new(1, n), n)
        x, bottom, w, h = self.art(ROOT / page['comic_asset'], y, y - 49)
        defaults, overrides = self.geometry
        split = .54 if n == 17 else .50
        for side, start, fraction in [('t', 0, split), ('b', split, 1 - split)]:
            panel_top, panel_h = bottom + h * (1 - start), h * fraction
            zone = overrides.get((n, side), overrides.get((n, None), defaults))
            left, down, width, height = zone
            self.box(self.strings[f'c{n}_{side}'],
                     (x + left*w, panel_top - down*panel_h, width*w, height*panel_h))
            key = f'c{n}_{side}_d'
            if key in self.strings:
                zone = (.02, .80, .96, .18) if n == 18 and side == 't' else (.02, .65, .96, .32)
                left, down, width, height = zone
                thought = n == 9 or (n == 12 and side == 'b')
                self.box(self.strings[key], (x + left*w, panel_top - down*panel_h,
                         width*w, height*panel_h), speech=True,
                         speaker=self.strings[f'c{n}_{side}_speaker'], thought=thought)
        assert len(self.records[-1]['overlays']) >= 2

    def save(self):
        self.finish()
        self.c.save()


def validate(path, review, pages):
    reader = PdfReader(path)
    assert len(reader.pages) == 40
    assert [p['event'] for p in review.records[1:20]] == list(range(1, 20))
    assert [p['event'] for p in review.records[20:39]] == list(range(1, 20))
    assert review.records[-1]['mode'] == 3 and review.records[-1]['event'] is None
    for pdf_page, record in zip(reader.pages, review.records):
        text = pdf_page.extract_text()
        assert text.count('balnadu') > 100
        assert not any(forbidden in text for forbidden in ['TOP PANEL', 'BOTTOM PANEL', 'assets/stories/', 'C:\\'])
        assert len(pdf_page.images) == 1
        assert text.count('CONFIDENTIAL') == len(record['images'])
        assert text.count('BALNADU') == len(record['images'])
        assert (record['mode'] == 1) == bool(record['overlays'])
        if record['mode'] == 1:
            x, y, w, h = record['images'][0]['bounds']
            for overlay in record['overlays']:
                bx, by, bw, bh = overlay['bounds']
                assert x <= bx and y <= by and bx+bw <= x+w+.1 and by+bh <= y+h+.1
    return {'language': review.code, 'pdf_page_count': len(reader.pages),
            'story_pages': 19, 'comic_pages': 19, 'separate_moral_pages': 1,
            'pages': review.records}


def render(outputs, output_dir):
    import concurrent.futures
    import shutil
    import subprocess
    poppler = shutil.which('pdftoppm')
    if not poppler:
        candidates = list((Path.home() / '.cache/codex-runtimes').glob('*/dependencies/native/poppler/Library/bin/pdftoppm.exe'))
        assert candidates, 'Poppler is needed to render previews'
        poppler = str(candidates[0])
    def one(item):
        code, path, n = item
        subprocess.run([poppler, '-f', str(n), '-l', str(n), '-singlefile', '-scale-to', '1300',
                        '-png', str(path), str(output_dir / f'{code}_{n:02}')], check=True,
                       stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(one, [(code, path, n) for code, path in outputs for n in range(1, 41)]))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--font-dir', type=Path, required=True)
    parser.add_argument('--output-dir', type=Path, default=ROOT / 'docs/review_exports/vidyucchora_muni')
    parser.add_argument('--render', action='store_true', help='Render every output page into tmp/ for visual review')
    args = parser.parse_args()
    args.output_dir.mkdir(parents=True, exist_ok=True)
    qa = args.output_dir / 'tmp'
    qa.mkdir(exist_ok=True)
    for name, file in [('Latin', 'Nunito.ttf'), ('Kannada', 'NotoSansKannada.ttf'), ('Hindi', 'NotoSansDevanagari.ttf')]:
        font_path = Path('C:/Windows/Fonts/arial.ttf') if name == 'Latin' and Path('C:/Windows/Fonts/arial.ttf').exists() else args.font_dir / file
        pdfmetrics.registerFont(TTFont(name, str(font_path), shapable=True))
    data, pages = current_content()
    geometry = comic_geometry()
    paths = sorted({ROOT / p[k] for p in pages for k in ['story_asset', 'comic_asset'] if p[k]} | {ROOT / 'assets/stories/vidyucchora/moral.png'})
    before = {str(p): hashlib.sha256(p.read_bytes()).hexdigest() for p in paths}
    outputs, reports = [], []
    for code in ['kn', 'hi', 'en']:
        path = args.output_dir / f'vidyucchora_muni_{code}_review.pdf'
        review = Review(path, code, data[code], geometry)
        review.cover()
        for n, page in enumerate(pages[:-1], 1):
            review.story(n, page)
        for n, page in enumerate(pages[:-1], 1):
            review.comic(n, page)
        review.story(20, pages[-1], moral=True)
        review.save()
        reports.append(validate(path, review, pages))
        outputs.append((code, path))
        print(f'{path}: 40 pages, 19 story pages, 19 comics, separate moral, all pictures protected')
    after = {str(p): hashlib.sha256(p.read_bytes()).hexdigest() for p in paths}
    assert before == after, 'Production asset changed'
    (qa / 'audit.json').write_text(json.dumps({'original_assets_unchanged': True, 'outputs': reports}, ensure_ascii=False, indent=2), encoding='utf-8')
    if args.render:
        render(outputs, qa)
        print('All 120 PDF pages rendered successfully into tmp/')


if __name__ == '__main__':
    main()
