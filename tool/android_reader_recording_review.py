"""Audit real production-reader frames and assemble the local review package."""
import json
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / '.codex-review/android_recording_repair'
FFMPEG = ROOT / '.codex-review/page_wheel/python/imageio_ffmpeg/binaries/ffmpeg-win-x86_64-v7.1.exe'


def read(phase, name):
    return json.loads((OUT / phase / f'{name}_trace.json').read_text())


def video(name, folders):
    dest = OUT / f'{name}.mp4'
    sources = [OUT / folder for folder in folders]
    if dest.exists() and dest.stat().st_size > 0 and dest.stat().st_mtime > max(p.stat().st_mtime for folder in sources for p in folder.glob('*.png')):
        return
    args = [str(FFMPEG), '-hide_banner', '-loglevel', 'error', '-y']
    for folder in sources:
        args += ['-framerate', '20', '-i', str(folder / '%04d.png')]
    if len(sources) == 2:
        args += ['-filter_complex', '[0:v][1:v]hstack=inputs=2']
    else:
        args += ['-vf', 'pad=ceil(iw/2)*2:ceil(ih/2)*2']
    args += ['-c:v', 'libx264', '-crf', '20', '-pix_fmt', 'yuv420p', '-threads', '2', '-movflags', '+faststart', str(dest)]
    subprocess.run(args, check=True)


def contact(name, before, after, actions):
    sheet = Image.new('RGB', (5 * 234, 2 * 532), '#1b2c32')
    draw = ImageDraw.Draw(sheet)
    for row, (phase, trace) in enumerate([('before', before), ('after', after)]):
        for col, action in enumerate(actions):
            candidates = [v for v in trace if v['action'] == action]
            record = candidates[-1]
            image = Image.open(OUT / phase / 'story' / f"{record['frame']:04d}.png").convert('RGB').resize((234, 506))
            x, y = col * 234, row * 532
            sheet.paste(image, (x, y + 26))
            draw.text((x + 5, y + 5), f"{phase} | {action} | {record['position']:.2f}", fill='white')
    sheet.save(OUT / f'{name}.png')


def main():
    before = read('before', 'story')
    after = read('after', 'story')
    audit = {}
    for action in ['backward_25', 'backward_50', 'backward_75']:
        old = next(v for v in before if v['action'] == action)
        new = next(v for v in after if v['action'] == action)
        assert old['position'] == 3 and not old['edge']
        assert 2 < new['position'] < 3 and new['edge'] and new['committed'] == 3
        a, b = new['page_3']['rect'], new['page_2']['rect']
        overlap = min(a[1]+a[3], b[1]+b[3]) - max(a[1], b[1])
        assert overlap > 0
        audit[action] = {'beforePosition': old['position'], 'afterPosition': new['position'], 'overlapHeight': overlap, 'accentPainted': new['edge']}
    old_comic, new_comic = read('before', 'comic'), read('after', 'comic')
    assert len(old_comic) == len(new_comic)
    for old, new in zip(old_comic, new_comic):
        assert old['action'] == new['action']
        assert abs(old['position'] - new['position']) < 1e-8
        assert old['committed'] == new['committed'] and old['edge'] == new['edge']
        for key in old.keys() & new.keys():
            if not key.startswith('page_'):
                continue
            assert abs(old[key]['scale'] - new[key]['scale']) < 1e-8
            assert max(abs(a-b) for a,b in zip(old[key]['rect'],new[key]['rect'])) < 1e-8
    audit['comicControl'] = {'matchedFrames': len(old_comic), 'geometryAndCommitMatch': True}
    loading = read('after', 'loading')
    for record in loading:
        if not record['ready']:
            assert record['targets'] == [], record
        else:
            assert len(record['targets']) == 1, record
    audit['loading'] = {'auditedFrames': len(loading), 'noOrphanedCaptionTargets': True}
    (OUT / 'visual-audit.json').write_text(json.dumps(audit, indent=2))
    video('story_before_after', ['before/story', 'after/story'])
    video('comic_control', ['before/comic', 'after/comic'])
    video('prose_forward', ['after/prose_forward'])
    video('artwork_readiness', ['after/loading'])
    contact('story_backward_contact', before, after, ['forward_100', 'backward_25', 'backward_50', 'backward_75', 'backward_settle'])
    html = '''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Balnadu Android recording investigation</title><style>
body{max-width:1200px;margin:32px auto;padding:0 20px;background:#1b2c32;color:#edfafa;font:16px system-ui;line-height:1.55}
a{color:#8de0d5}video,img{max-width:100%;height:auto}video{max-height:760px}section{border-top:1px solid #4b676b;margin-top:28px;padding-top:14px}
.pair{display:flex;gap:18px;overflow-x:auto}.pair img{max-width:350px}h1{line-height:1.2}</style>
<h1>Reader repair from the supplied Android recording</h1>
<p><b>Physical Android runtime acceptance pending.</b> No phone is connected. The original Android recording is evidence of the reported symptoms.
The new captures below use real Flutter production readers, real artwork/fonts and pointer input in the host renderer.
Videos encode original frames at 20 fps without interpolation or retouching.</p>
<section><h2>Story Reader: before / after</h2><p>Before on the left, after on the right. Same pointer movement and viewport.
Short prose already supported manuscript motion. Long prose previously waited until release at its edge; the sheet now follows the finger continuously.
Arrow buttons retain their existing 500ms animation; long wheel jumps remain direct.</p>
<video controls src="story_before_after.mp4"></video><img src="story_backward_contact.png">
<p><a href="before/story_trace.json">Before trace</a> · <a href="after/story_trace.json">After trace</a> · <a href="visual-audit.json">Geometry and state audit</a></p></section>
<section><h2>Long prose forward handoff and internal scrolling</h2><video controls src="prose_forward.mp4"></video>
<p>Ordinary internal text movement keeps the page position and accent edge stationary:</p><img style="max-width:350px" src="after/prose_internal.png">
<div class="pair">'''
    for stage in [0,25,50,75,100]:
        html += f'<figure><img src="after/illustrated_{stage}.png"><figcaption>Illustrated story: {stage}%</figcaption></figure>'
    html += '''</div></section><section><h2>Comic control</h2><p>Matched before/after gesture sequence. Page positions, sheet bounds, scale, accent and committed page match exactly.</p>
<video controls src="comic_control.mp4"></video></section>
<section><h2>Delayed artwork and rapid distant jumps</h2><p>Actual destination JPEG bytes are deliberately held, then released. The production Image widget is used.
No caption or magnifier target appears until that illustration has a decoded frame. A late obsolete decode cannot reveal an old page.</p>
<video controls src="artwork_readiness.mp4"></video><p><a href="after/loading_trace.json">Readiness and caption-target trace</a></p>
<p>The supplied recording at 18.2 seconds shows fully visible lettering over an illustration that is still fading in:</p>
<img style="max-width:350px" src="reference/018.20.png"></section>
<section><h2>Magnifier and Page Curl protection</h2><p>Placement, opacity and gestures are unchanged. Production captures confirm the popup stays inside the illustrated frame,
releases normally, and tap/pinch zoom resets. Curl engine and shaders are byte-identical to the starting sources.</p>'''
    for locale in ['en','kn','hi']:
        html += f'<h3>{locale}</h3><div class="pair">'
        for name in [f'magnifier_{locale}_inside',f'magnifier_{locale}_zoom',f'curl_{locale}_moving',f'curl_{locale}_settled']:
            html += f'<img loading="lazy" src="after/{name}.png">'
        html += '</div>'
    html += '''</section><section><h2>Notification and wheel audit</h2>
<p>Comic chapter banners announce a committed forward boundary crossing. They award no badge by themselves.
The session-only suppression forgot previously announced chapters on reopen. It now also seeds from the existing furthest resume point; no saved keys, badges or history are changed.</p>
<p>Wheel preview and commit remain separate. During recorded scrubbing, a preview number is expected to differ from the last committed artwork.
The wheel design is unchanged. A synchronous scroll-end from cancelling an active manuscript turn could overwrite a newer direct destination;
the viewport now suppresses that obsolete event during external positioning.</p></section></html>'''
    (OUT / 'index.html').write_text(html, encoding='utf-8')
    print(json.dumps(audit, indent=2))


if __name__ == '__main__':
    main()
