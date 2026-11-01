"""Package actual Flutter evidence; never synthesizes application pixels."""
from __future__ import annotations

import hashlib
import html
import json
from pathlib import Path
import re
import shutil
import subprocess
import zipfile

from PIL import Image, ImageDraw, ImageFont

PROJECT = Path(__file__).resolve().parents[1]
ROOT = PROJECT / '.codex-review/floating_header'
EVIDENCE = ROOT / 'package'
STAGE = ROOT / 'review'
SHARE = PROJECT / '.codex-review/share'


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def font(size, bold=False):
    return ImageFont.truetype('C:/Windows/Fonts/' + ('segoeuib.ttf' if bold else 'segoeui.ttf'), size)


def comparison():
    # Full-width header/body excerpts plus matched scroll checkpoints. Every
    # application region comes directly from a PNG produced by Flutter.
    screens = [('settings', 'Settings'), ('story_detail', 'Story Detail'), ('about', 'About'), ('profile', 'Profile')]
    canvas = Image.new('RGB', (2080, 2530), '#171b22')
    draw = ImageDraw.Draw(canvas)
    draw.text((30, 18), 'BALNADU  |  FLOATING HEADER REVIEW', font=font(34, True), fill='white')
    draw.text((30, 66), 'Actual Flutter renders • same scroll requests • independent fixed controls', font=font(22), fill='#bcc9d8')
    for x, label in zip([30, 545, 1060, 1575], ['LIGHT / BEFORE', 'LIGHT / AFTER', 'DARK / BEFORE', 'DARK / AFTER']):
        draw.text((x, 112), label, font=font(23, True), fill='#e8ba66')
    for row, (screen, label) in enumerate(screens):
        top = 162 + row * 585
        draw.text((30, top), label + ' — 150 dp requested (clamped on short pages)', font=font(25, True), fill='white')
        for col, (mode, phase) in enumerate([('light', 'before'), ('light', 'after'), ('dark', 'before'), ('dark', 'after')]):
            p = EVIDENCE / f'screenshots/{phase}/{screen}_{mode}_02_150dp.png'
            im = Image.open(p).convert('RGB')
            ratio = im.width / 390
            region = im.crop((0, 0, im.width, min(im.height, round(285 * ratio))))
            region = region.resize((480, round(region.height * 480 / region.width)), Image.Resampling.LANCZOS)
            canvas.paste(region, (30 + col * 515, top + 40))
            strip_top = top + 405
            for i, (checkpoint, caption) in enumerate([('00_top', 'Top'), ('05_max', 'Maximum scroll'), ('06_return_top', 'Return to top')]):
                p = EVIDENCE / f'screenshots/{phase}/{screen}_{mode}_{checkpoint}.png'
                small = Image.open(p).convert('RGB')
                header = small.crop((0, 0, small.width, round(98 * small.width / 390)))
                header = header.resize((150, 38), Image.Resampling.LANCZOS)
                x = 30 + col * 515 + i * 165
                draw.text((x, strip_top), caption, font=font(13), fill='#bcc9d8')
                canvas.paste(header, (x, strip_top + 22))
    SHARE.mkdir(parents=True, exist_ok=True)
    target = SHARE / 'Balnadu_Floating_Header_Before_After.png'
    canvas.save(target, optimize=True)
    return target


def make_gifs():
    out = STAGE / 'scroll_gifs'
    out.mkdir(parents=True, exist_ok=True)
    names = sorted({re.sub(r'_\d+\.png$', '', p.name) for p in (EVIDENCE / 'scroll_frames/after').glob('*.png')})
    for stem in names:
        paths = sorted((EVIDENCE / 'scroll_frames/after').glob(stem + '_*.png'))
        if len(paths) < 2:
            continue
        rasters = []
        for p in paths:
            image = Image.open(p).convert('RGB')
            image = image.resize((260, round(image.height * 260 / image.width)), Image.Resampling.LANCZOS)
            rasters.append(image)
        # One palette avoids temporal color flicker and permits GIF frame
        # differencing without discarding any captured animation frames.
        atlas = Image.new('RGB', (rasters[0].width, sum(im.height for im in rasters)))
        y = 0
        for im in rasters:
            atlas.paste(im, (0, y))
            y += im.height
        palette = atlas.quantize(colors=96, method=Image.Quantize.MEDIANCUT)
        frames = [im.quantize(palette=palette, dither=Image.Dither.NONE) for im in rasters]
        frames[0].save(out / f'{stem}.gif', save_all=True, append_images=frames[1:], duration=50, loop=0, optimize=True, disposal=1)


def main():
    if STAGE.exists():
        assert STAGE.resolve().parent == ROOT.resolve()
        shutil.rmtree(STAGE)
    STAGE.mkdir(parents=True)
    # PNG originals are preserved locally. The ZIP contains WebP review
    # encodings at logical pixel dimensions, with source and review hashes.
    originals = {}
    images = []
    cache = ROOT / 'media_cache'
    cache.mkdir(parents=True, exist_ok=True)
    for p in sorted((EVIDENCE / 'screenshots').rglob('*.png')):
        rel = p.relative_to(EVIDENCE)
        out = STAGE / rel.with_suffix('.webp')
        out.parent.mkdir(parents=True, exist_ok=True)
        im = Image.open(p)
        original_size = im.size
        # The capture harness uses DPR 1.5. Logical-size review copies keep
        # the complete screen and text readable within the 30 MiB ZIP target.
        image_hash = sha(p)
        review_size = (round(im.width / 1.5), round(im.height / 1.5))
        cached = cache / (image_hash + '_logical_q84.webp')
        if not cached.exists():
            im = im.resize(review_size, Image.Resampling.LANCZOS)
            im.save(cached, format='WEBP', quality=84, method=4)
        shutil.copy2(cached, out)
        originals[str(rel).replace('\\', '/')] = {'sha256': image_hash, 'bytes': p.stat().st_size, 'pixel_size': original_size, 'review_pixel_size': review_size, 'review_image': str(out.relative_to(STAGE)).replace('\\', '/')}
        images.append(str(out.relative_to(STAGE)).replace('\\', '/'))
    (STAGE / 'original_screenshot_hashes.json').write_text(json.dumps(originals, indent=2), encoding='utf-8')
    for p in EVIDENCE.rglob('*'):
        if not p.is_file() or p.suffix.lower() not in {'.md', '.json', '.log', '.txt', '.patch'}:
            continue
        if any(part in {'screenshots', 'scroll_frames'} for part in p.relative_to(EVIDENCE).parts):
            continue
        out = STAGE / p.relative_to(EVIDENCE)
        out.parent.mkdir(parents=True, exist_ok=True)
        # Redirect screenshot references in geometry to the supplied encodings.
        content = p.read_text(encoding='utf-8-sig', errors='replace')
        if p.parent.name == 'geometry':
            content = content.replace('.png', '.webp')
        out.write_text(content, encoding='utf-8')
    source = STAGE / 'source'
    changed = subprocess.check_output(['git', 'diff', '--name-only'], cwd=PROJECT, text=True).splitlines()
    untracked = subprocess.check_output(['git', 'ls-files', '--others', '--exclude-standard'], cwd=PROJECT, text=True).splitlines()
    for name in changed + untracked:
        if not name.endswith(('.dart', '.py', '.md')):
            continue
        p = PROJECT / name
        if p.is_file():
            out = source / name
            out.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(p, out)
    (STAGE / 'source_changes.patch').write_bytes(subprocess.check_output(['git', 'diff', '--binary'], cwd=PROJECT))
    make_gifs()
    image = comparison()
    shutil.copy2(image, STAGE / image.name)
    gifs = [str(p.relative_to(STAGE)).replace('\\', '/') for p in (STAGE / 'scroll_gifs').glob('*.gif')]
    docs = [str(p.relative_to(STAGE)).replace('\\', '/') for p in STAGE.rglob('*') if p.is_file() and p.suffix in {'.md', '.json', '.log', '.patch'}]
    (STAGE / 'index.html').write_text('''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Balnadu Floating Headers</title>
<style>body{font:16px system-ui;background:#171b22;color:#f6f1e6;max-width:1500px;margin:32px auto;padding:0 20px}h1{font-size:32px}p{line-height:1.6;color:#c5cdd8}a{color:#eabd71}nav{display:flex;gap:12px;flex-wrap:wrap}select{font:inherit;padding:10px;border-radius:10px;background:#2b323d;color:white;border:1px solid #606a77}#gallery{display:grid;grid-template-columns:repeat(auto-fit,minmax(250px,1fr));gap:18px}figure{margin:0;background:#222a35;border-radius:16px;padding:10px}img{max-width:100%;height:auto}figcaption{padding:8px 0;font-size:14px;overflow-wrap:anywhere}details{margin:18px 0}li{margin:6px 0}.compare{width:100%}</style>
<h1>Balnadu floating navigation header review</h1><p>Production Flutter widgets rendered with real bundled artwork and local font fixtures, synthetic local state and platform-service test doubles. These are Flutter raster captures, not HTML mockups or device screenshots. Geometry and pixel tests use original renders. ZIP screenshots are WebP review encodings resized from DPR 1.5 to logical pixels; untouched PNG originals and hashes remain in the local evidence folder. GIFs use actual Flutter scroll animation frames at 20 fps, resized for review. Physical Android touch, TalkBack and frame-rate checks are not claimed.</p>
<nav><a href="FINAL_REVIEW.md">Findings and validation</a><a href="page_inventory.md">Complete inventory</a><a href="protected_feature_audit.md">Protected features</a><a href="source_changes.patch">Source diff</a><a href="manifest.json">SHA-256 manifest</a></nav>
<details><summary>Before / after comparison</summary><img class="compare" src="Balnadu_Floating_Header_Before_After.png"></details>
<h2>Actual scrolling</h2><div id="movies"></div><h2>Flutter captures</h2><p><select id="phase"><option value="">Both revisions</option><option>before</option><option>after</option></select> <select id="screen"><option value="">All screens</option></select> <select id="mode"><option value="">Both modes</option><option>light</option><option>dark</option></select></p><div id="gallery"></div><details><summary>Audit, geometry and validation files</summary><ul id="docs"></ul></details>
<script>const images=IMAGES,gifs=GIFS,docs=DOCS;const screens=[...new Set(images.map(x=>x.split('/').pop().replace(/_(light|dark)_.*/,'')))].sort();const screen=document.querySelector('#screen');screens.forEach(x=>screen.add(new Option(x.replaceAll('_',' '),x)));function show(){const p=document.querySelector('#phase').value,s=screen.value,m=document.querySelector('#mode').value;document.querySelector('#gallery').innerHTML=images.filter(x=>(!p||x.includes('/'+p+'/'))&&(!s||x.split('/').pop().startsWith(s+'_'))&&(!m||x.includes('_'+m+'_'))).map(x=>`<figure><figcaption>${x.replace('screenshots/','').replace('.webp','').replaceAll('_',' ')}</figcaption><a href="${x}"><img loading="lazy" src="${x}"></a></figure>`).join('')}document.querySelectorAll('select').forEach(x=>x.onchange=show);document.querySelector('#movies').innerHTML=gifs.map(x=>`<figure style="display:inline-block;max-width:300px"><figcaption>${x.split('/').pop()}</figcaption><img loading="lazy" src="${x}"></figure>`).join('');document.querySelector('#docs').innerHTML=docs.map(x=>`<li><a href="${x}">${x}</a></li>`).join('');show();</script></html>'''.replace('IMAGES', json.dumps(images)).replace('GIFS', json.dumps(gifs)).replace('DOCS', json.dumps(docs)), encoding='utf-8')
    files = sorted(p for p in STAGE.rglob('*') if p.is_file())
    manifest = {str(p.relative_to(STAGE)).replace('\\', '/'): {'bytes': p.stat().st_size, 'sha256': sha(p)} for p in files}
    (STAGE / 'manifest.json').write_text(json.dumps(manifest, indent=2), encoding='utf-8')
    # Check every local static gallery target and all dynamic media paths.
    targets = images + gifs + re.findall(r'(?:href|src)="([^"$]+)"', (STAGE / 'index.html').read_text(encoding='utf-8'))
    for target in targets:
        assert (STAGE / target).is_file(), target
    for name, item in manifest.items():
        assert sha(STAGE / name) == item['sha256'], name
    target = SHARE / 'Balnadu_All_Pages_Floating_Header_Review.zip'
    with zipfile.ZipFile(target, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for p in sorted(STAGE.rglob('*')):
            if p.is_file():
                archive.write(p, p.relative_to(STAGE).as_posix())
    with zipfile.ZipFile(target) as archive:
        assert archive.testzip() is None
        for name, item in manifest.items():
            assert hashlib.sha256(archive.read(name)).hexdigest() == item['sha256'], name
    result = {'zip': str(target), 'bytes': target.stat().st_size, 'MiB': target.stat().st_size / 2**20, 'sha256': sha(target), 'files': len(manifest) + 1, 'screenshots': len(images), 'scroll_gifs': len(gifs), 'CRC': 'PASS', 'manifest_hashes': 'PASS', 'offline_links': 'PASS'}
    (ROOT / 'package_verification.json').write_text(json.dumps(result, indent=2), encoding='utf-8')
    print(json.dumps(result, indent=2))
    assert target.stat().st_size < 30 * 2**20, 'Review ZIP exceeds the 30 MiB target'


if __name__ == '__main__':
    main()
