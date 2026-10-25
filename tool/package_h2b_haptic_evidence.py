"""Measure real Flutter screenshots; no simulated UI or vibration claims."""
from pathlib import Path
from PIL import Image, ImageChops
import html,json,math,shutil

ROOT=Path('.codex-review/h2b_haptic')
OUTPUT=ROOT/'portable'
IMAGES=OUTPUT/'screenshots'
IMAGES.mkdir(parents=True,exist_ok=True)

def changed(a,b):
    if a.size!=b.size:
        return None
    diff=ImageChops.difference(a.convert('RGB'),b.convert('RGB'))
    bands=diff.split()
    maximum=ImageChops.lighter(ImageChops.lighter(bands[0],bands[1]),bands[2])
    return a.width*a.height-maximum.histogram()[0]

def bounds(rect,size):
    x,y,w,h=rect
    result=(max(0,round(x)),max(0,round(y)),min(size[0],round(x+w)),min(size[1],round(y+h)))
    assert result[2]>result[0] and result[3]>result[1],(rect,size)
    return result

def image_pair(name,before,after,interpretation,*,br=None,ar=None):
    if br is not None: before=before.crop(bounds(br,before.size))
    if ar is not None: after=after.crop(bounds(ar,after.size))
    bn,an=f'{name}_before.png',f'{name}_after.png'
    before.save(IMAGES/bn)
    after.save(IMAGES/an)
    pixels=changed(before,after)
    record={'name':name,'before_dimensions':list(before.size),'after_dimensions':list(after.size),'changed_pixels':pixels,'total_comparable_pixels':before.width*before.height if pixels is not None else None,'interpretation':interpretation,'before_image':f'screenshots/{bn}','after_image':f'screenshots/{an}'}
    if pixels is not None:
        dn=f'{name}_diff.png'
        ImageChops.difference(before.convert('RGB'),after.convert('RGB')).save(IMAGES/dn)
        record['difference_image']=f'screenshots/{dn}'
        record['maximum_channel_difference_0_to_255']=max(v[1] for v in ImageChops.difference(before.convert('RGB'),after.convert('RGB')).getextrema())
    return record

cards=[];adjacent=[];stable=[];geometry=[]
for bp in sorted((ROOT/'screenshots/before').glob('*_geometry.json')):
    stem=bp.stem.removesuffix('_geometry')
    ap=ROOT/'screenshots/after'/bp.name
    b=json.loads(bp.read_text(encoding='utf-8'));a=json.loads(ap.read_text(encoding='utf-8'))
    if 'card' in b:
        with Image.open(ROOT/'screenshots/before'/f'{stem}_touch_feedback.png') as bi,Image.open(ROOT/'screenshots/after'/f'{stem}_touch_feedback.png') as ai:
            cards.append(image_pair(stem+'_touch_feedback',bi,ai,'Intentional description shortening; complete GlassSurface card, including original icon and full native switch.',br=b['card'],ar=a['card']))
        geometry.append({'fixture':stem,'before':b,'after':a,'card_height_reduction_dp':b['card'][3]-a['card'][3],
                         'switch_size_identical':b.get('switch',[0,0,None,None])[2:]==a.get('switch',[0,0,None,None])[2:],
                         'icon_size_identical':b.get('icon',[0,0,None,None])[2:]==a.get('icon',[0,0,None,None])[2:],
                         'glass_padding_identical':b.get('glass_padding')==a.get('glass_padding'),
                         'row_padding_identical':b.get('row_padding')==a.get('row_padding'),
                         'radius_identical':b.get('glass_radius')==a.get('glass_radius')})
        for name in ['narration','notifications']:
            if f'{name}_card' not in b:continue
            with Image.open(ROOT/'screenshots/before'/f'{stem}_{name}.png') as bi,Image.open(ROOT/'screenshots/after'/f'{stem}_{name}.png') as ai:
                adjacent.append(image_pair(f'{stem}_{name}',bi,ai,'Unrelated Settings card compared in its own complete GlassSurface bounds; position may move because the preceding card shrank.',br=b[f'{name}_card'],ar=a[f'{name}_card']))
    if 'navigation' in b:
        with Image.open(ROOT/'screenshots/before'/f'{stem}_rest.png') as bi,Image.open(ROOT/'screenshots/after'/f'{stem}_rest.png') as ai:
            stable.append(image_pair(stem+'_navigation',bi,ai,'Complete Home floating GlassNavCluster bounds including translucent background.',br=b['navigation'],ar=a['navigation']))
for bp in sorted((ROOT/'screenshots/before').glob('*.png')):
    if '_touch_feedback' in bp.stem or '_narration' in bp.stem or '_notifications' in bp.stem:continue
    with Image.open(bp) as bi,Image.open(ROOT/'screenshots/after'/bp.name) as ai:
        stable.append(image_pair(bp.stem,bi,ai,'Unchanged resting production view; same fixtures, assets, fonts, preferences and host rendering.'))

summary={'card_pairs':len(cards),'adjacent_settings_pairs':len(adjacent),'stable_pairs':len(stable),'stable_changed_pixels':sum(r['changed_pixels'] for r in stable),'stable_total_pixels':sum(r['total_comparable_pixels'] for r in stable),
         'navigation_changed_pixels':sum(r['changed_pixels'] for r in stable if r['name'].endswith('_navigation')),'navigation_total_pixels':sum(r['total_comparable_pixels'] for r in stable if r['name'].endswith('_navigation')),
         'adjacent_settings_changed_pixels':sum(r['changed_pixels'] for r in adjacent),'adjacent_settings_total_pixels':sum(r['total_comparable_pixels'] for r in adjacent),
         'physical_android_verified':False,'method':'Actual production Flutter widgets; BEFORE isolated 146-file library matching entry working-tree hashes; AFTER current library. Android eligibility and no-op driver injected. 24 Settings language/width/text-scale/brightness fixtures and 14 supplementary palette fixtures. Full source provenance in CAPTURE_SOURCE_PROVENANCE.json.',
         'limitations':['Static renders do not demonstrate physical haptics, latency, device FPS or browser behavior.','Different card heights cannot be pixel-subtracted; full before and after cards remain visible.','Subpixel card positions round to the nearest pixel for crops; position/geometry are recorded separately.']}
evidence={'summary':summary,'compact_cards':cards,'adjacent_settings_cards':adjacent,'preserved_views':stable,'geometry':geometry}
for path in [ROOT/'SCREENSHOT_COMPARISONS.json',OUTPUT/'SCREENSHOT_COMPARISONS.json']:
    path.write_text(json.dumps(evidence,indent=2,ensure_ascii=False),encoding='utf-8')
decoded=[]
for path in sorted(IMAGES.glob('*.png')):
    with Image.open(path) as im:im.load();decoded.append({'file':f'screenshots/{path.name}','dimensions':list(im.size)})
qa={'all_png_files_decode':True,'decoded_png_count':len(decoded),'images':decoded}
(OUTPUT/'EVIDENCE_QA_SUMMARY.json').write_text(json.dumps(qa,indent=2),encoding='utf-8')
shutil.copy2(ROOT/'CAPTURE_SOURCE_PROVENANCE.json',OUTPUT/'CAPTURE_SOURCE_PROVENANCE.json')

def fig(path,label):
    return f'<figure><a href="{path}"><img loading="lazy" src="{path}" alt="{html.escape(label)}"></a><figcaption>{html.escape(label)}</figcaption></figure>'
sections=[]
for title,rows in [('Compact touch-feedback cards',cards),('Original adjacent Settings cards',adjacent),('Protected and unchanged production views',stable)]:
    sections.append(f'<h2>{title}</h2>')
    for r in rows:
        result=(f'{r["changed_pixels"]:,} changed pixels / {r["total_comparable_pixels"]:,}' if r['changed_pixels'] is not None else 'Height intentionally changed; direct pixel subtraction is not defined.')
        sections.append(f'<section><h3>{html.escape(r["name"])}</h3><p>{result}. {html.escape(r["interpretation"])}</p><div class="pair">'+fig(r['before_image'],'Before H2B')+fig(r['after_image'],'After H2B')+'</div></section>')
(OUTPUT/'evidence_index.html').write_text('''<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Balnadu H2B actual Flutter evidence</title><style>body{margin:0;background:#fff9f0;color:#38251e;font:16px system-ui;line-height:1.5}main{max-width:1120px;margin:auto;padding:24px}.pair{display:flex;gap:20px;flex-wrap:wrap}figure{margin:0;max-width:390px;flex:1;min-width:280px}img{max-width:100%;border-radius:12px}section{border-top:1px solid #d8c8b0;margin-top:30px;padding-top:12px}figcaption{padding:8px 0}a{color:#805500}</style></head><body><main><h1>H2B actual Flutter comparison</h1><p>Entry working-tree source and final source render the same fixtures. Real production widgets, fonts and local artwork; no artificial mockups. Physical Android vibration remains pending. All figures are static host-runner renders.</p><p><a href="SCREENSHOT_COMPARISONS.json">Exact comparisons and geometry</a> · <a href="CAPTURE_SOURCE_PROVENANCE.json">Baseline source hashes</a> · <a href="EVIDENCE_QA_SUMMARY.json">PNG decoding checks</a></p>'''+''.join(sections)+'</main></body></html>',encoding='utf-8')
print(json.dumps(summary,indent=2))

metrics=[g for g in geometry if not g['fixture'].startswith('palette_')]
rows=['| Fixture | Before height (dp) | After height (dp) | Reduction (dp) |', '| --- | ---: | ---: | ---: |']
rows += [f'| {g["fixture"]} | {g["before"]["card"][3]:.1f} | {g["after"]["card"][3]:.1f} | {g["card_height_reduction_dp"]:.1f} |' for g in metrics]
description='''# Compact App Touch Feedback description

Only the existing App Touch Feedback description changed. The redundant rollout
paragraph and its three unused translation keys were removed. The original title
and localized titles remain unchanged. No unrelated translation was modified.

| Locale | Exact single description |
| --- | --- |
| English | Gentle vibration for buttons and selections on Android. |
| Hindi | Android पर बटन और विकल्प चुनने के लिए हल्का कंपन। |
| Kannada | Android ನಲ್ಲಿ ಬಟನ್‌ಗಳು ಮತ್ತು ಆಯ್ಕೆಗಳಿಗೆ ಸೌಮ್ಯ ಕಂಪನ. |

The description refers to eligible app-authored ordinary buttons and selections.
Profile, Home navigation, reader gestures and system controls remain excluded.
Android-only eligibility/default Off/raw device-local persistence are unchanged.
The native On/Off switch itself stays silent. Unsupported platforms retain the
existing disabled switch and localized unavailable explanation; no forced pulse.

## Actual rendered measurements

Before screenshots use the exact 146-library-file H2B entry snapshot in an
isolated ignored Flutter project. After screenshots use the final production
library. All 44 fixtures passed on both sides. These are host Flutter production
widget renders with actual local fonts and artwork and an injected no-op driver.
The primary Settings view is2400dp tall to capture every complete original card
while preserving actual scrolling and card alignment. Supplementary palette views
are1800dp tall. The portable gallery crops the entire GlassSurface, including the icon
and switch. No simulated screenshots or extrapolated hardware results are used.

The primary matrix contains 24 matched pairs: English/Hindi/Kannada ×320/390dp
×1.0/1.6 text scale ×light/dark. Fourteen extra English390dp1.0 pairs cover the
other seven palettes in both brightnesses, for all eight palettes overall. The
separate focused widget matrix covers all palette/locale/width/scale combinations.

'''+ '\n'.join(rows)+'\n\n'
description+=f'''The native switch stays **60×48dp** in every primary fixture; its 48dp
touch target is preserved. The icon stays **24×24dp**. The glass padding remains
`EdgeInsets(18,6,18,6)`, row padding `EdgeInsets(0,12,0,12)`, icon/text gap12dp,
and radius20dp. No maximum-line truncation or artificial card height was added.
The complete row and original Liquid Glass material shrink with content.

All primary fixtures preserve switch/icon dimensions, glass/row padding and
radius: **{all(all(g[k] for k in ['switch_size_identical','icon_size_identical','glass_padding_identical','row_padding_identical','radius_identical']) for g in metrics)}**.

Unrelated Narration and Notifications cards were each rendered and compared in
their complete card bounds for all24primary fixtures. Their measured result is
**{summary['adjacent_settings_changed_pixels']:,} changed pixels /
{summary['adjacent_settings_total_pixels']:,}**. Their source/layout/style is
unchanged; naturally moved vertical positions are recorded separately. Exact
geometry, per-card crop comparisons and decoded PNG checks are in the JSON evidence.
Full original before/after captures are retained outside the portable ZIP.

Protected/other resting views: **{summary['stable_changed_pixels']:,} changed
pixels/{summary['stable_total_pixels']:,}**. Complete Home navigation regions:
**{summary['navigation_changed_pixels']:,}/{summary['navigation_total_pixels']:,}**.

The first baseline run found42successful fixtures and2Search fixture failures
because that standalone test omitted Search's normal Scaffold/Material host.
The harness was corrected and the complete44fixture baseline rerun passed. The
preliminary log is retained; no production change addressed this fixture issue.

The tall viewport fits all normal-scale Settings content, so shortening the
card moves Notifications within the viewport. Twelve normal-scale comparison
crops differ by at most1RGBlevel; this is reported as a measured difference,
not pixel identity. A preliminary1200dp alignment experiment failed to locate
some lazy neighboring cards in large-text baseline fixtures and was discarded.
The final44fixture before/after runs use2400dp consistently. No production
source or styling was changed for either capture.

Physical Android vibration, actuator strength/latency, native system setting/OEM
behavior and device frame rate remain pending. Static screenshots do not prove them.
'''
for path in [ROOT/'review/COMPACT_SETTINGS_DESCRIPTION.md',OUTPUT/'COMPACT_SETTINGS_DESCRIPTION.md']:
    path.write_text(description,encoding='utf-8')
