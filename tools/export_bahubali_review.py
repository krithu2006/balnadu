"""Build Kannada review PDFs from the existing Flutter story maps and artwork.

Run with uv run --with reportlab --with uharfbuzz --with Pillow --with pypdf
--with fonttools python tools/export_bahubali_review.py --reference PATH
"""
import argparse
from functools import lru_cache
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
import re
import tempfile

from fontTools.ttLib import TTFont as DesignFont
from fontTools.varLib.instancer import instantiateVariableFont
from PIL import Image, ImageStat
from pypdf import PdfReader
from reportlab.lib import colors
from reportlab.lib.utils import ImageReader
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont

from export_vidyucchora_review import Review, ROOT, W, H, M, WIDTH, GOLD

SLUG = 'bahubali_shravanabelagola_kn'
OUT = ROOT / 'docs/review_exports/bahubali_shravanabelagola'
TITLE = 'ಬಾಹುಬಲಿ ಮತ್ತು ಶ್ರವಣಬೆಳಗೊಳ'
SUBTITLE = 'ತ್ಯಾಗ, ತಪಸ್ಸು ಮತ್ತು ಆತ್ಮವಿಜಯದ ಮಹಾಗಾಥೆ'
BAHU = 'ಬಾಹುಬಲಿ'
SHRAV = 'ಶ್ರವಣಬೆಳಗೊಳ'
STORIES = ('bahubali', 'shravanabelagola')
ASSETS = Path('assets/stories')
COMICS = ASSETS / 'bahubali/comic'
# Divider rows measured from the original JPEG pixels, in file order.
CUTS = [(502,989),(568,1029),(510,1009),(586,1039),(510,1021),
        (492,1036),(520,1028),(562,983),(541,1083),(528,1040),
        (517,1019),(512,1023),(518,1032),(607,1087),None,
        (508,1025),(587,1053),(518,1032),(516,1020),(513,1024),
        (533,1026),(591,1039),(510,1053),(526,1028)]
# Each entry matches an existing prose paragraph to its own art or to
# a corresponding panel, e.g. 5t is the top panel of source JPEG 05.
PROSE_ART = (
    '1m 1b 2t own 3m 3b 5t 5b 7m 8t 9t 9m 10b own own 12m 12b own 13m own 14m own 14b 16m',
    '20t 16b 17t own own 20m own 21t own 22m 23t own own hero 24b 24t',
)
CHAPTERS = (
    ('ಆದಿನಾಥರು ಮತ್ತು ರಾಜಕುಮಾರರು', 'ನೀಲಾಂಜನೆಯ ನೃತ್ಯ', 'ವೈರಾಗ್ಯ ಮತ್ತು ರಾಜ್ಯವಿಭಜನೆ',
     'ಭರತನ ದಿಗ್ವಿಜಯ', 'ಸಹೋದರರ ಸಂಘರ್ಷ', 'ದೃಷ್ಟಿಯುದ್ಧ ಮತ್ತು ಜಲಯುದ್ಧ',
     'ಮಲ್ಲಯುದ್ಧ ಮತ್ತು ಮನಃಪರಿವರ್ತನೆ', 'ಚಕ್ರರತ್ನ ಮತ್ತು ಕ್ಷಮೆ', 'ತ್ಯಾಗ ಮತ್ತು ಕಾಯೋತ್ಸರ್ಗ',
     'ಸಾಧನೆಯ ಹಾದಿಯಲ್ಲಿ', 'ವಿನಯ ಮತ್ತು ಕೇವಲಜ್ಞಾನ', 'ಭರತನ ಆತ್ಮಸಾಧನೆ'),
    ('ಪಶ್ಚಿಮ ಗಂಗರ ಕಾಲದಲ್ಲಿ', 'ಅವಳಿ ಬೆಟ್ಟಗಳು ಮತ್ತು ಸ್ಥಳಕಥೆ', 'ಬಾಣದ ಕಥೆ ಮತ್ತು ಶಿಲ್ಪಿಗಳು',
     'ವಿಂಧ್ಯಗಿರಿಯ ಏಕಶಿಲಾ ಮೂರ್ತಿ', 'ಅಭಿಷೇಕದ ಸ್ಥಳಕಥೆ', 'ಗುಳ್ಳಕಾಯಜ್ಜಿಯ ಅರ್ಪಣೆ',
     'ವಿನಯ ಮತ್ತು ಗೊಮ್ಮಟೇಶ್ವರ', 'ಮಹಾಮಸ್ತಕಾಭಿಷೇಕ ಮತ್ತು ಅದರ ಸಂದೇಶ'),
)
MORAL = [
    'ಅಹಿಂಸೆ ಮತ್ತು ಕ್ಷಮೆ. ಮನಸ್ತಾಪವಾದಾಗ ಕಟುವಾಗಿ ಮಾತನಾಡುವ ಮೊದಲು ಕ್ಷಣಕಾಲ ತಡೆಯೋಣ. ಎದುರಿನವರ ಮಾತನ್ನು ಕೇಳೋಣ. ನಮ್ಮಿಂದ ತಪ್ಪಾದರೆ ಕ್ಷಮೆ ಕೇಳೋಣ. ಸಣ್ಣ ಜೀವಿಗಳಿಗೂ ನೋವು ಕೊಡದಂತೆ ನಡೆದುಕೊಳ್ಳೋಣ.',
    'ತ್ಯಾಗ ಮತ್ತು ಅಪರಿಗ್ರಹ. ನಮಗೆ ಬೇಕಾದಷ್ಟನ್ನು ಇಟ್ಟುಕೊಂಡು, ಉಳಿದುದನ್ನು ಅಗತ್ಯವಿರುವವರೊಂದಿಗೆ ಹಂಚಿಕೊಳ್ಳೋಣ. ನಮ್ಮ ಪಾಲಿನ ಸೌಕರ್ಯವನ್ನು ಕೆಲವೊಮ್ಮೆ ಬಿಟ್ಟುಕೊಡುವುದೂ ತ್ಯಾಗದ ಅಭ್ಯಾಸ.',
    'ಆತ್ಮಸಂಯಮ ಮತ್ತು ಆತ್ಮವಿಜಯ. ಕೋಪ ಬಂದಾಗ ಅದನ್ನು ಗಮನಿಸೋಣ. ಗೆಲುವು ಸಿಕ್ಕಾಗ ಗರ್ವಕ್ಕೆ ಜಾಗ ಕೊಡದೆ, ಸಹಾಯ ಮಾಡಿದವರನ್ನು ನೆನೆಯೋಣ. ನಮ್ಮ ಹಠ ಮತ್ತು ಅಹಂಕಾರವನ್ನು ಒಂದೊಂದಾಗಿ ಬಿಡುವುದೇ ಆತ್ಮವಿಜಯದ ಹಾದಿ.',
]

def read_map(path, name):
    src = (ROOT / 'lib/data' / path).read_text(encoding='utf-8')
    block = re.search(r'\b' + name + r'\s*=\s*\{(.*?)\n\};', src, re.S)[1]
    return {key: value.replace(r'\n', '\n').replace(r"\'", "'")
            for key, value in re.findall(r"'([^']+)':\s*'((?:\\.|[^'\\])*)',", block)}

def panel_asset(file_number, side):
    return COMICS / f'page_{file_number:02}.jpeg', 'tmb'.index(side)

def prose_asset(story, number, key):
    folder = ASSETS / story
    if key == 'own':
        return folder / 'story' / f'page_{number:02}.jpg', None
    if key == 'hero':
        return folder / 'hero.jpg', None
    return panel_asset(int(key[:-1]), key[-1])

def comic_panels(strings):
    for file_number in range(1, 25):
        if file_number == 15:
            yield (ASSETS / 'shravanabelagola/banner.jpg', None), [SHRAV], 'ಕ್ಷೇತ್ರ ಪರಿಚಯ'
            continue
        for side in 'tmb':
            key = f'comic_p{file_number-1}_{side}'
            lines = [strings[f'{key}_c1']]
            for bubble in sorted(k for k in strings if k.startswith(key + '_b') and k.endswith('_line')):
                lines.append(strings[bubble[:-5] + '_name'] + ' · «' + strings[bubble] + '»')
            note = ('ಸ್ಥಳದಲ್ಲಿ ಹೇಳುವ ಕಥೆ' if 18 <= file_number <= 19 or 21 <= file_number <= 24
                    else 'ಜೈನ ಧಾರ್ಮಿಕ ಕಥನ' if file_number <= 14 else 'ಕ್ಷೇತ್ರ ಪರಿಚಯ')
            yield panel_asset(file_number, side), lines, note

def digits(number):
    return str(number).translate(str.maketrans('0123456789', '೦೧೨೩೪೫೬೭೮೯'))

@lru_cache(maxsize=None)
def prepare_picture(ref):
    path, panel = ref
    assert (ROOT/path).is_file(), f'Missing original artwork {path}'
    with Image.open(ROOT / path) as source:
        crop = None
        if panel is None:
            im = source.convert('RGB')
            jpeg = path.suffix.lower() in ('.jpg', '.jpeg') and source.mode == 'RGB'
        else:
            first, second = CUTS[int(path.stem[-2:])-1]
            low = (3, first + 6, second + 6)[panel]
            high = (first - 6, second - 6, source.height - 3)[panel]
            left = 580 if path.stem == 'page_04' and panel == 2 else 3
            crop = (left, low, source.width - 3, high)
            im = source.crop(crop).convert('RGB')
            jpeg = False
        iw, ih = im.size
        sample = im.crop((int(iw*.2), 0, int(iw*.8), int(ih*.4)))
        mean = ImageStat.Stat(sample.convert('L')).mean[0]
        if jpeg:
            image = ImageReader(BytesIO((ROOT / path).read_bytes()))
        else:
            image = ImageReader(im)
    return image, iw, ih, mean, crop


class KannadaReview(Review):
    def para(self, value, size=18, leading=None, color=None, bold=False):
        p = super().para(value, size, leading or size * 1.5, color or colors.HexColor('#292623'))
        if bold:
            p.style.fontName = 'KannadaBold'
            for fragment in p.frags:
                if hasattr(fragment, 'fontName'):
                    fragment.fontName = 'KannadaBold'
        return p

    def start(self, label, heading=None):
        self.finish()
        self.number += 1
        self.c.setFillColor(colors.HexColor('#fffdf9'))
        self.c.rect(0, 0, W, H, fill=1, stroke=0)
        self.draw(self.para(label, 10, color=GOLD), H - 32)
        self.draw(self.para('ಬಳ್ನಾಡು  ·  ಪರಿಶೀಲನಾ ಪ್ರತಿ', 9, color=GOLD), 34)
        self.draw(self.para(digits(self.number), 10, color=GOLD), 34, 27, W - M - 27)
        self.records.append(dict(page=self.number, label=label, heading=heading, images=[], text=[]))
        if heading:
            return self.draw(self.para(heading, 25, 38, GOLD, bold=True), H - 56) - 9
        return H - 65

    def picture(self, ref, top, max_height, comic=False):
        path, _ = ref
        image, iw, ih, mean, crop = prepare_picture(ref)
        scale = min(WIDTH / iw, max_height / ih)
        width, height = iw * scale, ih * scale
        left, bottom = (W - width)/2, top - height
        assert bottom >= 46
        self.c.drawImage(image, left, bottom, width, height)
        self.image_watermark(left, bottom, width, height, mean, comic=comic)
        self.records[-1]['images'].append(dict(asset=path.as_posix(), crop=crop, box=[left,bottom,width,height]))
        return bottom

    def cover_page(self, edition):
        self.start('ಬಳ್ನಾಡು  ·  ಪರಿಶೀಲನಾ ಪ್ರತಿ')
        y = self.draw(self.para(TITLE, 32, 48, GOLD, bold=True), H - 100)
        y = self.draw(self.para(SUBTITLE, 21, 32), y - 8)
        y = self.draw(self.para(edition, 16, color=GOLD), y - 17)
        self.picture((ASSETS/'shravanabelagola/hero.jpg', None), y - 28, 470)

    def story_page(self, section, title, pairs):
        y = self.start('ಕಥಾ ವಿಭಾಗ  ·  ' + section, digits(self.number) + '. ' + title)
        paragraphs = [self.para(text, 18, 27) for _, text in pairs]
        heights = [p.wrap(WIDTH, H)[1] for p in paragraphs]
        image_height = min(278, (y - 50 - sum(heights) - 40)/2)
        assert image_height >= 128, (title, heights, image_height)
        for (ref, value), p in zip(pairs, paragraphs):
            y = self.picture(ref, y, image_height) - 10
            y = self.draw(p, y) - 10
            self.records[-1]['text'].append(value)
        assert y >= 49, (title, y)

    def comic_page(self, number, pairs):
        title = BAHU if number <= 21 else SHRAV
        y = self.start('ಚಿತ್ರಕಥೆ  ·  ' + title, 'ಚಿತ್ರಕಥೆ ' + digits(number))
        paras = [[self.para(text, 17, 24) for text in lines] for _, lines, _ in pairs]
        image_height = min(320, (y - 73)/2)
        for (ref, lines, note), ps in zip(pairs, paras):
            panel_top = y
            bottom = self.picture(ref, panel_top, image_height, comic=True)
            left, _, image_width, displayed_height = self.records[-1]['images'][-1]['box']
            box_width = min(image_width - 18, max(245, image_width * .89))
            x = left + (image_width - box_width) / 2
            h = sum(p.wrap(box_width - 24, H)[1] for p in ps) + 26
            assert h + 15 < displayed_height, (number, h, displayed_height)
            y = bottom + h + 9
            self.c.setFillColor(colors.HexColor('#fff8e9'))
            self.c.setStrokeColor(colors.HexColor('#c5a66f'))
            self.c.roundRect(x, y-h, box_width, h, 5, fill=1, stroke=1)
            yy = self.draw(self.para(note, 9, 12, GOLD), y-6, box_width-24, x+12)
            for p in ps:
                yy = self.draw(p, yy, box_width-24, x+12)
            y = bottom - 20
            self.records[-1]['text'].extend(lines)
        assert y >= 45, (number, y)

    def moral_page(self):
        y = self.start('ಬಳ್ನಾಡು', 'ಕಥೆಯ ನೀತಿ')
        y = self.picture((ASSETS/'bahubali/story/page_22.jpg', None), y, 260) - 20
        for value in MORAL:
            y = self.draw(self.para(value), y) - 12
        assert y >= 48

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--reference', required=True, type=Path)
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    original = sorted(p for story in STORIES for p in (ROOT/ASSETS/story).rglob('*') if p.is_file())
    hashes = {p.relative_to(ROOT).as_posix(): sha256(p.read_bytes()).hexdigest() for p in original}
    source_text = {s: read_map(s+'_story.dart', s+'Kannada') for s in STORIES}
    comic_text = read_map('bahubali_comic_translations.dart', 'bahubaliComicKannadaText')
    panels = list(comic_panels(comic_text))
    assert len(panels) == 70
    for s, count in zip(STORIES, (24, 16)):
        assert len(source_text[s]) == 2*count
    with tempfile.TemporaryDirectory() as temp:
        font = ROOT/'test/fixtures/auth_fonts/NotoSansKannada.ttf'
        for name, weight in [('Kannada',400), ('KannadaBold',700)]:
            target = Path(temp)/f'{name}.ttf'
            instantiateVariableFont(DesignFont(font), {'wght':weight,'wdth':100}, updateFontNames=True).save(target)
            pdfmetrics.registerFont(TTFont(name, str(target), shapable=True))
        outputs = {}
        reference = PdfReader(args.reference)
        ref_stream = reference.pages[1].get_contents().get_data()
        ref_grid = re.findall(rb'([^\n]+ cm)\nBT [^\n]+ \(balnadu\) Tj', ref_stream)
        assert len(ref_grid) == 181
        for kind, label in [('review','ಕಥೆ ಮತ್ತು ಚಿತ್ರಕಥೆ'),('story','ಕಥಾ ವಿಭಾಗ'),('comic','ಚಿತ್ರಕಥೆ')]:
            name = f'{SLUG}_{kind}.pdf'
            path = OUT/name
            review = KannadaReview(path, 'kn', {'title':TITLE}, None)
            review.c.setTitle(TITLE + ' · ಪರಿಶೀಲನಾ ಪ್ರತಿ')
            review.cover_page(label)
            if kind != 'comic':
                for s, keys, titles in zip(STORIES, PROSE_ART, CHAPTERS):
                    keys = keys.split()
                    for i, title in enumerate(titles):
                        section = ('ಜೈನ ಧಾರ್ಮಿಕ ಕಥನ' if s == 'bahubali' else
                                   'ಕ್ಷೇತ್ರದ ಇತಿಹಾಸ ಮತ್ತು ಸ್ಥಳದಲ್ಲಿ ಹೇಳುವ ಕಥೆಗಳು')
                        review.story_page(section, title, [
                            (prose_asset(s,n,keys[n-1]), source_text[s][f'{s}_p{n}_text'])
                            for n in (2*i+1,2*i+2)])
            if kind != 'story':
                for i in range(0, len(panels), 2):
                    review.comic_page(i//2 + 1, panels[i:i+2])
            if kind != 'comic':
                review.moral_page()
            review.save()
            pages = PdfReader(path).pages
            assert len(pages) == len(review.records) == {'review':57,'story':22,'comic':36}[kind]
            for page, record in zip(pages, review.records):
                stream = page.get_contents().get_data()
                grid = re.findall(rb'([^\n]+ cm)\nBT [^\n]+ \(balnadu\) Tj', stream)
                assert grid == ref_grid
                im_count = len(record['images'])
                assert len(page.images) == im_count
                assert stream.count(b'(CONFIDENTIAL)') == stream.count(b'(BALNADU)') == im_count
                assert sorted({float(x['/ca']) for x in page['/Resources']['/ExtGState'].values()}) == [.12, .18]
                assert im_count == (2 if record['text'] else 1)
                assert all(float(a) == float(b) for a,b in zip(page.mediabox, reference.pages[1].mediabox))
            outputs[name] = review.records
            print(name, len(pages), sum(len(r['images']) for r in review.records))
    assert all(sha256((ROOT/p).read_bytes()).hexdigest() == h for p,h in hashes.items())
    dump = lambda path, data: path.write_text(json.dumps(data, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    dump(OUT/'validation.json', {'watermark_placements':len(ref_grid), 'source_art_sha256':hashes, 'outputs':outputs})
    dump(OUT/'kannada_content.json', {**source_text, 'comic':comic_text})
    dart = ('// Original Balnadu Kannada review text.\n' + '\n'.join(
        f'const {s}ReviewKn = <String, String>' + json.dumps(values, ensure_ascii=False, indent=2) + ';'
        for s, values in {**source_text, 'bahubaliComic':comic_text}.items()))
    (OUT/'kannada_content.dart').write_text(dart+'\n', encoding='utf-8')

if __name__ == '__main__':
    main()






