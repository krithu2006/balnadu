"""Audit real generated assets and retain explicit per-image visual review."""

import argparse
import hashlib
import json
import shutil
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parents[1]
REVIEW = ROOT / '.codex-review/chanakya_final'
STATE = REVIEW / 'generation_manifest.json'


def read_state():
    if STATE.exists():
        return json.loads(STATE.read_text(encoding='utf-8'))
    jobs = json.loads((REVIEW / 'generation_jobs.json').read_text(encoding='utf-8'))
    return {j['id']: {
        'asset_id': j['id'], 'final_path': j['path'],
        'generation_status': 'pending', 'qa_status': 'pending', 'issues': [],
        'expected_dimensions': [1024, 1536] if j['id'].startswith('comic') else
            [1024, 1024] if j['id'] == 'thumbnail' else [1672, 941],
        'attempts': [],
    } for j in jobs}


def save(state):
    STATE.write_text(json.dumps(state, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--asset')
    parser.add_argument('--source', type=Path)
    parser.add_argument('--crop', type=int, nargs=4, metavar=('LEFT', 'TOP', 'RIGHT', 'BOTTOM'))
    parser.add_argument('--panel-divider', type=int,
                        help='Measured centre of the generated comic gutter; uniformly crop/resize each panel to 1024x768')
    parser.add_argument('--qa', choices=['pending', 'approved', 'rejected'])
    parser.add_argument('--issue', default='')
    parser.add_argument('--publish', action='store_true')
    parser.add_argument('--contact', action='store_true')
    args = parser.parse_args()
    state = read_state()
    if args.asset:
        item = state[args.asset]
        if args.source:
            if item['attempts'] and item['attempts'][-1]['qa_status'] == 'pending':
                item['attempts'][-1]['qa_status'] = 'rejected'
                item['attempts'][-1]['issues'] = 'Superseded during visual review; see following attempt.'
            with Image.open(args.source) as img:
                img.load()
                dimensions = list(img.size)
                raw_format = img.format
                if args.crop:
                    left, top, right, bottom = args.crop
                    if not (0 <= left < right <= img.width and 0 <= top < bottom <= img.height):
                        raise ValueError('Crop must stay inside the generated image')
                    img = img.crop((left, top, right, bottom))
                if args.panel_divider is not None:
                    if not args.asset.startswith('comic_') or args.crop:
                        raise ValueError('Panel alignment is only for uncropped comic pages')
                    split = args.panel_divider
                    if not .45 * img.height <= split <= .55 * img.height:
                        raise ValueError('Measured divider must be near the image centre')
                    # User-authorized crop/resize: preserve generated pixels and
                    # proportions, never paint or synthesize scene content.
                    top_panel = ImageOps.fit(img.crop((0, 0, img.width, split)),
                        (1024, 768), method=Image.Resampling.LANCZOS)
                    bottom_panel = ImageOps.fit(img.crop((0, split, img.width, img.height)),
                        (1024, 768), method=Image.Resampling.LANCZOS)
                    aligned = Image.new('RGB', (1024, 1536))
                    aligned.paste(top_panel, (0, 0))
                    aligned.paste(bottom_panel, (0, 768))
                    img = aligned
                # Format conversion and an optional uniform size correction only.
                # Never draw substitutes, repair scene content, or distort subjects.
                if list(img.size) != item['expected_dimensions']:
                    old_ratio = img.width / img.height
                    new_ratio = item['expected_dimensions'][0] / item['expected_dimensions'][1]
                    if abs(old_ratio - new_ratio) > .01:
                        raise ValueError('Artwork needs explicit crop review; aspect ratio differs')
                    img = img.resize(item['expected_dimensions'], Image.Resampling.LANCZOS)
                candidate = REVIEW / 'approved_art' / item['final_path']
                candidate.parent.mkdir(parents=True, exist_ok=True)
                img.convert('RGB').save(candidate, 'JPEG', quality=94, subsampling=0)
            item['attempts'].append({'source': str(args.source), 'dimensions': dimensions,
                'format': raw_format, 'crop': args.crop, 'panel_divider': args.panel_divider,
                'qa_status': args.qa or 'pending', 'issues': args.issue})
            item.update(source=str(args.source), review_path=str(candidate),
                dimensions=item['expected_dimensions'], format='JPEG',
                generation_status='generated', method='built-in image_gen')
        if args.qa:
            item['qa_status'] = args.qa
            item['issues'] = [args.issue] if args.issue else []
            if item['attempts']:
                item['attempts'][-1]['qa_status'] = args.qa
                item['attempts'][-1]['issues'] = args.issue
    if args.publish:
        if len(state) != 87 or any(item['qa_status'] != 'approved' for item in state.values()):
            raise ValueError('Publish requires all 87 assets to pass visual review')
        for item in state.values():
            if item['qa_status'] != 'approved':
                continue
            target = ROOT / item['final_path']
            backup = REVIEW / 'original_art' / item['final_path']
            if target.exists() and not backup.exists():
                backup.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(target, backup)
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(item['review_path'], target)
            item['generation_status'] = 'integrated'
    if args.contact:
        for group in ['story', 'comic', 'special']:
            items = [v for k,v in state.items() if 'review_path' in v and
                (k.startswith(group + '_') if group != 'special' else '_' not in k)]
            for batch in range(0, len(items), 9):
                selected = items[batch:batch+9]
                tw, th = (380, 290) if group != 'comic' else (260, 425)
                canvas = Image.new('RGB', (3*tw, ((len(selected)+2)//3)*th), 'white')
                draw = ImageDraw.Draw(canvas)
                for i, item in enumerate(selected):
                    with Image.open(item['review_path']) as img:
                        preview = ImageOps.contain(img, (tw-10, th-30))
                    x, y = (i%3)*tw, (i//3)*th
                    canvas.paste(preview, (x+(tw-preview.width)//2, y+24))
                    draw.text((x+5,y+5), item['asset_id']+' / '+item['qa_status'], fill='black')
                canvas.save(REVIEW / f'{group}_contact_{batch//9+1:02d}.jpg', quality=94)
    hashes = {}
    for item in state.values():
        if item['qa_status'] == 'approved':
            path = Path(item['review_path'])
            with Image.open(path) as img:
                assert img.format == 'JPEG' and list(img.size) == item['expected_dimensions']
                img.verify()
            digest = hashlib.sha256(path.read_bytes()).hexdigest()
            if digest in hashes:
                raise ValueError('Duplicate filler artwork: '+item['asset_id']+' / '+hashes[digest])
            hashes[digest] = item['asset_id']
            item['sha256'] = digest
    save(state)
    print(json.dumps({'total':len(state), 'generated':sum('review_path' in v for v in state.values()),
        'approved':sum(v['qa_status']=='approved' for v in state.values()),
        'integrated':sum(v['generation_status']=='integrated' for v in state.values())}))


if __name__ == '__main__':
    main()
