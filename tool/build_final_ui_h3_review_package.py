"""Package only task-specific UI/H3 evidence; verify offline review and <30MiB."""
from __future__ import annotations
from datetime import datetime, timezone
import difflib
import hashlib
from html.parser import HTMLParser
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from urllib.parse import unquote, urlsplit
import zipfile

ROOT = Path(__file__).resolve().parents[1]
E = ROOT / '.codex-review/final_ui_h3'
REVIEW = E / 'review'
P = E / 'portable'
ARCHIVE = ROOT / '.codex-review/share/Balnadu_Final_UI_H3_Review.zip'
REPORT = ROOT / 'docs/FINAL_UI_H3_IMPLEMENTATION_REPORT.md'
LIMIT = 30*1024*1024
REQUIRED = ['README_START_HERE.md','IMPLEMENTATION_REPORT.md','FIX1_MORPH_GLASS_REPORT.md',
            'FIX2_HOME_HEADER_REPORT.md','FIX3_H3_HAPTIC_REPORT.md','H3_EVENT_ALLOWLIST.md',
            'CHANGED_FILES.txt','VALIDATION_SUMMARY.json','PROTECTED_FEATURES_AUDIT.md',
            'ANDROID_TEST_CHECKLIST.md','index.html','MANIFEST_SHA256.json',
            'source/FINAL_UI_H3.patch','BEFORE_CAPTURE_PROVENANCE.json',
            'FIX1_VISUAL_RESULTS.json','FIX2_VISUAL_RESULTS.json',
            'protected_source_comparison.json','STAGE_A_CAPTURE_SOURCE_HASHES.json',
            'STAGE_B_CAPTURE_SOURCE_HASHES.json','FINAL_CAPTURE_SOURCE_HASHES.json',
            'MATRIX_FINAL_SOURCE_EQUIVALENCE.json',
            'FINAL_CORE_RENDER_EQUIVALENCE.json','VALIDATED_SOURCE_HASHES.json',
            'ANALYZER_CLEANUP_EQUIVALENCE.json',
            'haptic_test_traces/h3_policy_trace.json',
            'haptic_test_traces/h3_event_owner_trace.json']
BLOCKED = {'.apk','.aab','.jks','.keystore','.pem','.p12','.pfx'}

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def load(path):
    return json.loads(path.read_text(encoding='utf-8-sig'))

def clean(text):
    text=text.replace(str(ROOT),'<project>').replace(ROOT.as_posix(),'<project>')
    text=re.sub(r'C:[/\\]Users[/\\][^\r\n]*?[/\\]flutter-sdk','<flutter-sdk>',text)
    return re.sub(r'C:[/\\]Users[/\\][^/\\\s]+','<user>',text)

def textcopy(source,target):
    target.parent.mkdir(parents=True,exist_ok=True)
    target.write_text(clean(source.read_text(encoding='utf-8-sig',errors='replace')),encoding='utf-8')

def verify(folder):
    for name in REQUIRED:
        assert (folder/name).is_file(),f'Missing {name}'
    expected={f'fix1_{mode}_{direction}.gif' for mode in ['light','dark'] for direction in ['opening','closing']}
    assert {f.name for f in (folder/'animations').glob('*.gif')}==expected
    assert len(list((folder/'comparisons').glob('fix1_*percent.png')))==12
    assert len(list((folder/'comparisons').glob('fix2_header_*.png')))==10
    assert len(list((folder/'haptic_test_traces').glob('*')))>=1
    policy=load(folder/'haptic_test_traces/h3_policy_trace.json')
    assert policy['physicalVibrationVerified'] is False
    scenarios={row['scenario']:row for row in policy['scenarios']}
    assert scenarios['enabled confirmation']['driverSignalCount']==1
    assert scenarios['enabled warning']['driverSignalCount']==1
    assert scenarios['preference disabled']['driverSignalCount']==0
    assert all(row.get('mockedPlatformCallCount',0)==0
               for row in policy['scenarios'] if row['scenario']=='production driver guarded physical no-op')
    assert len(list((folder/'test_results').glob('*.log')))>=4
    assert len(load(folder/'FIX2_VISUAL_RESULTS.json')['matrix'])>=26
    checked=0
    class Links(HTMLParser):
        def handle_starttag(self,tag,attrs):
            nonlocal checked
            for key,value in attrs:
                if key not in {'href','src','poster'} or not value:continue
                parsed=urlsplit(value)
                assert not parsed.scheme and not parsed.netloc,f'External asset {value}'
                if not parsed.path:continue
                target=(self.page.parent/unquote(parsed.path)).resolve()
                assert target.is_relative_to(folder.resolve()) and target.is_file(),f'Broken offline asset {value}'
                checked+=1
    for page in folder.rglob('*.html'):
        parser=Links();parser.page=page;parser.feed(page.read_text(encoding='utf-8'))
    manifest=load(folder/'MANIFEST_SHA256.json')
    actual={f.relative_to(folder).as_posix() for f in folder.rglob('*') if f.is_file() and f.name!='MANIFEST_SHA256.json'}
    assert actual==set(manifest),'Manifest file list drift'
    for name,value in manifest.items():
        assert digest(folder/name)==value,f'Hash mismatch {name}'
    for path in folder.rglob('*'):
        if not path.is_file():continue
        assert path.suffix.lower() not in BLOCKED
        assert path.name not in {'.env','key.properties','google-services.json','GoogleService-Info.plist'}
        assert not path.is_symlink()
    return {'hashed_files':len(manifest),'offline_links_checked':checked,'gif_count':4,
            'png_count':len(list(folder.rglob('*.png')))}

def gallery():
    cards=[]
    for mode in ['light','dark']:
        for direction in ['opening','closing']:
            gif=f'animations/fix1_{mode}_{direction}.gif'
            sheet=f'comparisons/fix1_{mode}_{direction}_stages.png'
            cards.append(f'<article><h3>{mode.title()} {direction}</h3><img src="{gif}" alt="Actual Flutter {mode} {direction} morph"><img src="{sheet}" alt="Measured morph stages"></article>')
    stages=[]
    for mode in ['light','dark']:
        for direction in ['opening','closing']:
            for p in [25,50,75]:
                name=f'comparisons/fix1_{mode}_{direction}_{p}percent.png'
                stages.append(f'<a href="{name}"><img loading="lazy" src="{name}" alt="Before and after {mode} {direction} p={p}%"></a>')
    scroll=[]
    for mode in ['light','dark']:
        for state in ['top','slight','under_logo','deep','return_top']:
            name=f'comparisons/fix2_header_{mode}_{state}.png'
            full=f'comparisons/fix2_{mode}_{state}.png'
            scroll.append(f'<article><h3>{mode.title()} {state.replace("_"," ")}</h3><a href="{full}"><img loading="lazy" src="{name}" alt="Same offset before and after header"></a></article>')
    matrix=[]
    for path in sorted((REVIEW/'screenshots').glob('matrix_*_under_logo.png')):
        name=path.relative_to(REVIEW).as_posix()
        matrix.append(f'<a href="{name}">{path.stem.removeprefix("matrix_").replace("_"," ")}</a>')
    docs=['IMPLEMENTATION_REPORT.md','FIX1_MORPH_GLASS_REPORT.md','FIX2_HOME_HEADER_REPORT.md',
          'FIX3_H3_HAPTIC_REPORT.md','H3_EVENT_ALLOWLIST.md','PROTECTED_FEATURES_AUDIT.md',
          'ANDROID_TEST_CHECKLIST.md','VALIDATION_SUMMARY.json','CHANGED_FILES.txt',
          'FIX1_VISUAL_RESULTS.json','FIX2_VISUAL_RESULTS.json','source/FINAL_UI_H3.patch']
    traces=[f'<li><a href="{p.relative_to(REVIEW).as_posix()}">{p.name}</a></li>'
            for p in sorted((REVIEW/'haptic_test_traces').glob('*')) if p.is_file()]
    links=''.join(f'<li><a href="{name}">{name}</a></li>' for name in docs)
    page='''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Balnadu Final UI + H3 Review</title><style>body{margin:0;background:#f5f1e8;color:#332b27;font:16px/1.6 system-ui,sans-serif}main{max-width:1250px;margin:auto;padding:24px}h1{line-height:1.15}h2{margin-top:48px}a{color:#675020}img{max-width:100%;height:auto;display:block}article{background:#fffcf5;border:1px solid #ded4c4;border-radius:14px;padding:16px;margin:12px 0}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(300px,1fr));gap:16px}.stages{display:grid;gap:16px}.matrix{display:flex;gap:12px;flex-wrap:wrap}.note{border-left:3px solid #a57821;padding:12px;background:#fffcf5}</style><main><h1>Balnadu · Final Home UI + H3</h1><p>Three bounded improvements with actual Flutter raster evidence, measured geometry, same-offset comparisons and injected haptic-driver traces.</p><p class="note">GIFs use real 16 ms Flutter clock samples, 192 colors and a final hold. No synthetic intermediate UI. The 25%, 50% and 75% screenshots render at natural spring timestamps and measure the real production surface. Widget-driver requests are software evidence; Android physical feedback and device frame profiling remain explicitly pending unless the implementation report records hardware results.</p><h2>Fix 1 · One visible glass object</h2><div class="grid">'''+''.join(cards)+'''</div><h3>Exact geometry progress · Before | After</h3><div class="stages">'''+''.join(stages)+'''</div><h2>Fix 2 · Pinned logo, same scroll offsets</h2><p>Click each header comparison for the full before-and-after screen. Logo, trigger and navigation bounds are measured independently.</p><div class="grid">'''+''.join(scroll)+'''</div><h3>Palette, locale, text-size and viewport coverage</h3><div class="matrix">'''+''.join(matrix)+'''</div><h2>Fix 3 · Recorded haptic test-driver events</h2><ul>'''+''.join(traces)+'''</ul><h2>Reports and verification</h2><ul>'''+links+'''</ul></main></html>'''
    (REVIEW/'index.html').write_text(page,encoding='utf-8')

def main():
    REVIEW.mkdir(parents=True,exist_ok=True)
    entry=load(E/'entry_manifest.json')
    protection=load(REVIEW/'protected_source_comparison.json')
    assert protection['passed'] is True,'Protected source audit failed'
    validation=load(E/'validation_results.json')
    assert validation.get('software_validation_passed') is True
    a=load(E/'FIX1_VISUAL_RESULTS.json');b=load(E/'FIX2_VISUAL_RESULTS.json')
    assert a['all_paths_passed'] and a['before_after_all_sample_geometry_identical']
    assert b['top_and_return_pixels_identical'] and b['all_pinned_geometry_identical'] and b['all_navigation_pixels_identical']
    assert all(x['strictly_more_visible_authored_tint'] for x in a['intermediate_materials'])
    assert len(a['compact_endpoint_handoffs'])==4 and all(x['identical'] for x in a['compact_endpoint_handoffs'])
    assert all(x['after_logo_region_different_underlying_content']['identical'] for x in b['opaque_header_occlusion_check'])
    text=REPORT.read_text(encoding='utf-8')
    assert 'PENDING_FINAL' not in text and 'VALIDATION_RESULT_PENDING' not in text
    shutil.copy2(REPORT,REVIEW/'IMPLEMENTATION_REPORT.md')
    for folder in ['screenshots','comparisons','geometry','animations']:
        shutil.copytree(P/folder,REVIEW/folder,dirs_exist_ok=True)
    shutil.copytree(E/'haptic_test_traces',REVIEW/'haptic_test_traces',dirs_exist_ok=True)
    for name in ['BEFORE_CAPTURE_PROVENANCE.json','FIX1_VISUAL_RESULTS.json','FIX2_VISUAL_RESULTS.json']:
        textcopy(E/name,REVIEW/name)
    for path in E.glob('*SOURCE_HASHES.json'):
        textcopy(path,REVIEW/path.name)
    textcopy(E/'MATRIX_FINAL_SOURCE_EQUIVALENCE.json',REVIEW/'MATRIX_FINAL_SOURCE_EQUIVALENCE.json')
    textcopy(E/'FINAL_CORE_RENDER_EQUIVALENCE.json',REVIEW/'FINAL_CORE_RENDER_EQUIVALENCE.json')
    textcopy(E/'ANALYZER_CLEANUP_EQUIVALENCE.json',REVIEW/'ANALYZER_CLEANUP_EQUIVALENCE.json')
    (REVIEW/'ENTRY_WORKING_TREE_HASHES.json').write_text(json.dumps(entry,indent=2),encoding='utf-8')
    current=subprocess.check_output(['git','ls-files','-z','--cached','--others','--exclude-standard'],cwd=ROOT).decode().split('\0')
    current=sorted(set(n for n in current if n and (ROOT/n).is_file()))
    changed=sorted(n for n,row in entry['files'].items() if not (ROOT/n).is_file() or digest(ROOT/n)!=row['sha256'])
    created=sorted(n for n in current if n not in entry['files'])
    assert all((ROOT/n).is_file() for n in entry['files']),'Missing original task-entry file'
    assert changed==sorted(protection['changed_existing_files']),'Change list drifted after source audit'
    assert created==sorted(protection['new_project_files']),'New file list drifted after source audit'
    for row in protection['files']:
        assert digest(ROOT/row['file'])==row['current_sha256'],row['file']
    for name,expected in protection['new_file_hashes'].items():
        assert digest(ROOT/name)==expected,name
    source=REVIEW/'source';source.mkdir(exist_ok=True);patch=[]
    for name in changed+created:
        before=E/'baseline'/name
        old=before.read_text(encoding='utf-8') if before.is_file() else ''
        new=(ROOT/name).read_text(encoding='utf-8')
        patch.extend(difflib.unified_diff(old.splitlines(True),new.splitlines(True),fromfile='a/'+name if before.is_file() else '/dev/null',tofile='b/'+name))
        target=source/name;target.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(ROOT/name,target)
    (source/'FINAL_UI_H3.patch').write_text(''.join(patch),encoding='utf-8')
    (REVIEW/'CHANGED_FILES.txt').write_text('\n'.join(['MODIFIED FROM TASK ENTRY',*changed,'','NEW TASK FILES',*created,'',f'Task-entry files preserved unchanged: {len(entry["files"])-len(changed)}','No Git reset, commit, push or deployment.'])+'\n')
    validation.update({'packaged_utc':datetime.now(timezone.utc).isoformat(),'changed_existing_files':changed,'new_project_files':created,'maximum_zip_bytes':LIMIT})
    (REVIEW/'VALIDATION_SUMMARY.json').write_text(json.dumps(validation,indent=2),encoding='utf-8')
    logs=REVIEW/'test_results';logs.mkdir(exist_ok=True)
    for path in E.glob('*'):
        if path.is_file() and (path.suffix=='.log' or path.name.endswith('_result.json')):
            if ('_final' in path.stem or path.name.startswith(('stage_a_','stage_b_','visual_'))) and not any(s in path.name for s in ['attempt','failed','interrupted']):
                textcopy(path,logs/path.name)
    (REVIEW/'README_START_HERE.md').write_text('''# Balnadu Final Home UI + H3

Extract the ZIP and open `index.html`. All links and evidence work offline.

Fix 1 refines intermediate glass material while preserving the exact existing
bidirectional geometry and spring. Fix 2 adds a Home-only pinned scroll-under
treatment. Fix 3 integrates only the documented verified success/warning events.

Four GIFs show real Flutter opening/closing frames in light and dark. Exact
25%, 50%, and 75% comparisons are captured at natural spring times with the
actual production RenderBox and material properties recorded in geometry/.
No image-tweened or recreated UI is used. GIFs use a compact 192-color palette
and 10 ms presentation clock; raw PNG pixel comparisons precede quantization.

Before images are fresh renders of a separate project containing the exact
saved task-entry library. No working production sources were swapped. Scroll
before/after images use the same offsets and fixture fonts/assets. Matrix images
cover eight palettes, both appearances, three locales, large text and compact,
tablet and desktop widths. Matrix full-screen previews are 195 pixels wide;
their header crops retain original pixels. Core before/after comparisons retain
the original 390-pixel-wide raster. Full raw capture sequences remain locally available
under `.codex-review/final_ui_h3/screenshots/` and are omitted from this archive.

Haptic traces show injectable driver invocations, not invented physical vibration.
Read the implementation report and Android checklist for actual hardware status.
''',encoding='utf-8')
    gallery()
    manifest={p.relative_to(REVIEW).as_posix():digest(p) for p in sorted(REVIEW.rglob('*')) if p.is_file() and p.name!='MANIFEST_SHA256.json'}
    (REVIEW/'MANIFEST_SHA256.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
    verified=verify(REVIEW)
    ARCHIVE.parent.mkdir(exist_ok=True)
    with zipfile.ZipFile(ARCHIVE,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9) as z:
        for path in sorted(REVIEW.rglob('*')):
            if path.is_file():z.write(path,path.relative_to(REVIEW).as_posix())
    assert ARCHIVE.stat().st_size<LIMIT,f'Archive too large: {ARCHIVE.stat().st_size}'
    with zipfile.ZipFile(ARCHIVE) as z:
        assert z.testzip() is None,'ZIP CRC failure'
        with tempfile.TemporaryDirectory(prefix='balnadu-final-h3-',dir=E) as temporary:
            target=Path(temporary).resolve()
            for info in z.infolist():
                assert (target/info.filename).resolve().is_relative_to(target),'Unsafe ZIP path'
            z.extractall(target)
            extracted=verify(target)
            assert extracted==verified
    result={'zip':str(ARCHIVE),'bytes':ARCHIVE.stat().st_size,'mib':round(ARCHIVE.stat().st_size/1024**2,3),
            'sha256':digest(ARCHIVE),'under_30_mib':True,'crc_verified':True,
            'safe_extraction_verified':True,**verified}
    (E/'PACKAGE_VERIFICATION.json').write_text(json.dumps(result,indent=2),encoding='utf-8')
    print(json.dumps(result,indent=2))

if __name__=='__main__':main()
