"""Build and verify the compact offline Apple Liquid Glass task review."""
from __future__ import annotations
from datetime import datetime, timezone
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote,urlsplit
import difflib,hashlib,json,re,shutil,subprocess,tempfile,zipfile
ROOT=Path(__file__).resolve().parents[1];E=ROOT/'.codex-review/apple_liquid_glass';REVIEW=E/'review';PORTABLE=E/'portable'
ARCHIVE=ROOT/'.codex-review/share/Balnadu_Apple_Liquid_Glass_Home_Settings_Review.zip'
LIMIT=30*1024*1024
REPORTS=['IMPLEMENTATION_REPORT.md','SKILLS_APPLIED.md','HOME_LIQUID_GLASS_REPORT.md','SETTINGS_SEGMENTED_TOGGLE_REPORT.md','SETTINGS_LIQUID_GLASS_SWITCH_REPORT.md','PROTECTED_FEATURES_AUDIT.md','ANDROID_TEST_CHECKLIST.md']
REQUIRED=REPORTS+['README_START_HERE.md','CHANGED_FILES.txt','VALIDATION_SUMMARY.json','index.html','MANIFEST_SHA256.json','source/APPLE_LIQUID_GLASS.patch','HOME_VISUAL_RESULTS.json','SETTINGS_VISUAL_RESULTS.json','BEFORE_CAPTURE_PROVENANCE.json','protected_source_comparison.json','HOME_CAPTURE_SOURCE_EQUIVALENCE.json','CAPTURE_HARNESS_OPTIMIZATION_PROVENANCE.json','FINAL_RENDER_PROVENANCE.json','FINAL_CAPTURE_SOURCE_HASHES.json','INITIAL_CORE_CAPTURE_SOURCE_HASHES.json','VALIDATED_SOURCE_HASHES.json']
BLOCKED={'.apk','.aab','.jks','.keystore','.pem','.p12','.pfx'}
def load(p):return json.loads(p.read_text(encoding='utf-8-sig'))
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def save(p,v):p.write_text(json.dumps(v,indent=2),encoding='utf-8')
def clean(s):
 s=s.replace(str(ROOT),'<project>').replace(ROOT.as_posix(),'<project>')
 s=re.sub(r'C:[/\\]Users[/\\][^\r\n]*?[/\\]flutter-sdk','<flutter-sdk>',s)
 return re.sub(r'C:[/\\]Users[/\\][^/\\\s]+','<user>',s)
def textcopy(source,target):
 target.parent.mkdir(parents=True,exist_ok=True);target.write_text(clean(source.read_text(encoding='utf-8-sig',errors='replace')),encoding='utf-8')
def verify(folder):
 for name in REQUIRED:assert(folder/name).is_file(),f'Missing {name}'
 h=load(folder/'HOME_VISUAL_RESULTS.json');s=load(folder/'SETTINGS_VISUAL_RESULTS.json')
 assert load(folder/'VALIDATED_SOURCE_HASHES.json')['source_unchanged_through_validation'] is True
 assert load(folder/'HOME_CAPTURE_SOURCE_EQUIVALENCE.json')['passed'] is True
 assert load(folder/'FINAL_RENDER_PROVENANCE.json')['source_hashes_unchanged_across_final_settings_capture_runs'] is True
 assert load(folder/'CAPTURE_HARNESS_OPTIMIZATION_PROVENANCE.json')['recapture_completion_verified'] is True
 assert len(h['same_offset'])==10 and len(h['geometry_paths'])==4
 assert all(r['navigation']['identical'] and r['logo']['identical'] for r in h['same_offset'])
 assert all(r['full_raster']['identical'] for r in h['same_offset'] if r['state'] in ['top','return_top'])
 assert all(r['max_rect_or_radius_error_dp']<1e-7 for r in h['geometry_paths'])
 assert len(h['tablet_desktop_navigation_pixel_comparisons'])==12 and all(r['identical'] for r in h['tablet_desktop_navigation_pixel_comparisons'])
 assert all(r['max_geometry_jump_dp']<1e-7 for r in s['rapid_reversals']) and len(s['rapid_reversals'])==4
 assert len(s['matrix'])>=54 and len(h['matrix'])>=26
 assert len(s['segments'])>=12 and len(s['switches'])>=6
 assert all(r['rendered_element_count']==1 for r in s['segments']+s['switches'])
 for movement in s['segments']+s['switches']:
  if 'rapid' in movement['action']:continue
  assert abs(movement['travel_x_dp'])>10,(movement['mode'],movement['action'],'Insufficient rendered travel')
  assert [sample['requested_fraction'] for sample in movement['samples']]==[.25,.5,.75]
  assert all(abs(sample['requested_fraction']-sample['observed_fraction'])<.015 for sample in movement['samples']),(movement['mode'],movement['action'],'Quarter geometry mismatch')
 expected_gifs={f'home_menu_{mode}_{direction}.gif' for mode in ['light','dark'] for direction in ['opening','closing']}
 expected_gifs|={f'settings_{mode}_{action}.gif' for mode in ['light','dark'] for action in ['appearance_light_dark','appearance_dark_system','appearance_system_light','appearance_rapid_reversal','text_size','line_spacing','theme_picker_light_dark','switch_off_on','switch_on_off','switch_rapid_reversal']}
 assert {p.name for p in (folder/'animations').glob('*.gif')}==expected_gifs,'Required real-time animation set differs'
 assert len(list((folder/'screenshots').glob('*percent.png')))==48,'Missing exact natural quarter screenshots'
 assert len(list((folder/'test_results').glob('*.log')))>=4
 checked=0
 class Links(HTMLParser):
  def handle_starttag(self,tag,attrs):
   nonlocal checked
   for key,val in attrs:
    if key not in {'href','src','poster'} or not val:continue
    parsed=urlsplit(val);assert not parsed.scheme and not parsed.netloc,f'External asset {val}'
    if not parsed.path:continue
    target=(self.page.parent/unquote(parsed.path)).resolve();assert target.is_relative_to(folder.resolve()) and target.is_file(),f'Broken offline link {val}';checked+=1
 for page in folder.rglob('*.html'):
  p=Links();p.page=page;p.feed(page.read_text(encoding='utf-8'))
 manifest=load(folder/'MANIFEST_SHA256.json');actual={p.relative_to(folder).as_posix() for p in folder.rglob('*') if p.is_file() and p.name!='MANIFEST_SHA256.json'}
 assert actual==set(manifest),'Manifest list drift'
 for name,expected in manifest.items():assert digest(folder/name)==expected,f'Hash mismatch {name}'
 for p in folder.rglob('*'):
  if not p.is_file():continue
  assert p.suffix.lower() not in BLOCKED and p.name not in {'.env','key.properties','google-services.json','GoogleService-Info.plist'} and not p.is_symlink(),p
 return {'hashed_files':len(manifest),'offline_links_checked':checked,'gif_count':len(list(folder.rglob('*.gif'))),'png_count':len(list(folder.rglob('*.png')))}
def gallery():
 def card(path,title):return f'<article><h3>{title}</h3><a href="{path}"><img loading="lazy" src="{path}" alt="{title}"></a></article>'
 home=''.join(card(f'animations/home_menu_{mode}_{d}.gif',f'{mode.title()} menu {d}') for mode in ['light','dark'] for d in ['opening','closing'])
 protected=''.join(card(p.relative_to(REVIEW).as_posix(),p.stem.replace('_',' ')) for p in sorted((REVIEW/'comparisons').glob('protected_nav_*.png')))
 scroll=''.join(card(f'comparisons/home_header_{mode}_{state}.png',f'{mode.title()} Home {state.replace("_"," ")}') for mode in ['light','dark'] for state in ['top','slight','under_logo','deep','return_top'])
 segment=''.join(card(p.relative_to(REVIEW).as_posix(),p.stem.replace('_',' ')) for p in sorted((REVIEW/'animations').glob('settings_*appearance*.gif')))
 segment+=''.join(card(p.relative_to(REVIEW).as_posix(),p.stem.replace('_',' ')) for pattern in ['settings_*text_size.gif','settings_*line_spacing.gif','settings_*theme_picker*.gif'] for p in sorted((REVIEW/'animations').glob(pattern)))
 switches=''.join(card(p.relative_to(REVIEW).as_posix(),p.stem.replace('_',' ')) for p in sorted((REVIEW/'animations').glob('settings_*switch*.gif')))
 comparison=''.join(card(p.relative_to(REVIEW).as_posix(),p.stem.replace('_',' ')) for p in sorted((REVIEW/'comparisons').glob('settings_*.png')))
 quarter=''.join(card(p.relative_to(REVIEW).as_posix(),p.stem.replace('_',' ')) for p in sorted((REVIEW/'screenshots').glob('*percent.png')))
 matrix=''.join(f'<a href="{p.relative_to(REVIEW).as_posix()}">{p.stem.replace("_"," ")}</a>' for p in sorted((REVIEW/'matrix').glob('*.png')))
 docs=REPORTS+['VALIDATION_SUMMARY.json','CHANGED_FILES.txt','HOME_VISUAL_RESULTS.json','SETTINGS_VISUAL_RESULTS.json','source/APPLE_LIQUID_GLASS.patch','BEFORE_CAPTURE_PROVENANCE.json']
 links=''.join(f'<li><a href="{p}">{p}</a></li>' for p in docs)
 page='''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Balnadu Apple Liquid Glass Review</title><style>body{margin:0;background:#f6f1e8;color:#302821;font:16px/1.55 system-ui,sans-serif}main{max-width:1200px;margin:auto;padding:24px}h1{line-height:1.15}h2{margin-top:44px}a{color:#70521d}img{max-width:100%;height:auto;display:block}article{border:1px solid #dfd3c1;background:#fffcf6;border-radius:14px;padding:14px;margin:10px 0}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(320px,1fr));gap:14px}.matrix{display:flex;gap:12px;flex-wrap:wrap}.note{padding:14px;background:#fffcf6;border-left:3px solid #a2762c}</style><main><h1>Balnadu · Apple Liquid Glass</h1><p>Home separation, one moving Settings selection capsule, and spring-driven Settings switch material. Actual production Flutter widgets and task-entry comparison renders.</p><p class="note">Settings GIFs replay actual captured frames at normal speed. Natural 25%, 50% and 75% spring timestamps are included; no synthetic tweened UI. Home GIFs retain real-time samples, cropped to the top 390 x 480 original pixels containing the full menu and trigger. Full Home PNGs remain included. Device switch feel and FPS remain pending Android hardware verification.</p><h2>One continuously moving selection capsule</h2><div class="grid">'''+segment+'''</div><h2>Settings glass switches · press, travel and reversal</h2><div class="grid">'''+switches+'''</div><h2>Measured movement quarters</h2><div class="grid">'''+quarter+'''</div><h2>Settings · Before | After</h2><div class="grid">'''+comparison+'''</div><h2>Home · Same scroll offsets</h2><div class="grid">'''+scroll+'''</div><h2>Tablet navigation and desktop rail · measured original pixels</h2><div class="grid">'''+protected+'''</div><h2>Original bidirectional menu morph preserved</h2><div class="grid">'''+home+'''</div><h2>All palettes, appearances, locales and accessibility</h2><p>Matrix images are previews scaled to at most 160 pixels wide and encoded as 256-color PNGs for this compact archive. Geometry and pixel comparisons use the original full-resolution captures.</p><div class="matrix">'''+matrix+'''</div><h2>Reports and verification</h2><ul>'''+links+'''</ul></main></html>'''
 (REVIEW/'index.html').write_text(page,encoding='utf-8')
def main():
 REVIEW.mkdir(parents=True,exist_ok=True)
 report=ROOT/'docs/APPLE_LIQUID_GLASS_HOME_SETTINGS_REPORT.md'
 if report.is_file():shutil.copy2(report,REVIEW/'IMPLEMENTATION_REPORT.md')
 entry=load(E/'entry_manifest.json');protection=load(REVIEW/'protected_source_comparison.json');assert protection['passed'] is True
 validation=load(E/'validation_results.json');assert validation.get('software_validation_passed') is True,'Software validation incomplete'
 validated=load(E/'VALIDATED_SOURCE_HASHES.json');assert validated['source_unchanged_through_validation'] is True,'Validation source freeze was not verified'
 for name,expected in validated['files'].items():assert digest(ROOT/name)==expected,f'Post-validation source drift: {name}'
 capture=load(E/'FINAL_CAPTURE_SOURCE_HASHES.json')['files']
 for name,expected in capture.items():assert digest(ROOT/name)==expected,f'Post-render source drift: {name}'
 for name in ['lib/widgets/settings_liquid_glass_controls.dart','lib/widgets/theme_picker.dart','tool/apple_liquid_glass_review_test.dart']:
  assert validated['files'][name]==capture[name],f'Rendered and tested source differ: {name}'
 for name in REPORTS:
  assert (REVIEW/name).is_file(),name
  text=(REVIEW/name).read_text(encoding='utf-8');assert 'PENDING_FINAL' not in text and 'VALIDATION_RESULT_PENDING' not in text,name
 for name in ['screenshots','comparisons','animations','geometry_traces','matrix']:shutil.copytree(PORTABLE/name,REVIEW/name,dirs_exist_ok=True)
 for name in ['HOME_VISUAL_RESULTS.json','SETTINGS_VISUAL_RESULTS.json','BEFORE_CAPTURE_PROVENANCE.json']:textcopy(E/name,REVIEW/name)
 for p in E.glob('*SOURCE_HASHES.json'):textcopy(p,REVIEW/p.name)
 for p in E.glob('*PROVENANCE.json'):textcopy(p,REVIEW/p.name)
 textcopy(E/'HOME_CAPTURE_SOURCE_EQUIVALENCE.json',REVIEW/'HOME_CAPTURE_SOURCE_EQUIVALENCE.json')
 current=subprocess.check_output(['git','ls-files','-z','--cached','--others','--exclude-standard'],cwd=ROOT).decode().split('\0');current=sorted(set(n for n in current if n and(ROOT/n).is_file()))
 changed=sorted(n for n,row in entry['files'].items() if not(ROOT/n).is_file() or digest(ROOT/n)!=row['sha256']);created=sorted(n for n in current if n not in entry['files'])
 assert all((ROOT/n).is_file() for n in entry['files']),'Missing saved task-entry file'
 assert changed==sorted(protection['changed_existing_files']) and created==sorted(protection['new_project_files']),'Audit/filelist drift'
 for row in protection['files']:assert digest(ROOT/row['file'])==row['current_sha256'],row['file']
 for name,expected in protection['new_file_hashes'].items():assert digest(ROOT/name)==expected,name
 source=REVIEW/'source';source.mkdir(exist_ok=True);patch=[]
 for name in changed+created:
  before=E/'baseline'/name;old=before.read_text(encoding='utf-8') if before.is_file() else '';new=(ROOT/name).read_text(encoding='utf-8');patch.extend(difflib.unified_diff(old.splitlines(True),new.splitlines(True),fromfile='a/'+name if before.is_file() else '/dev/null',tofile='b/'+name));target=source/name;target.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(ROOT/name,target)
 (source/'APPLE_LIQUID_GLASS.patch').write_text(''.join(patch),encoding='utf-8')
 (REVIEW/'CHANGED_FILES.txt').write_text('\n'.join(['MODIFIED FROM TASK ENTRY',*changed,'','NEW TASK FILES',*created,'',f'Task-entry files byte-preserved: {len(entry["files"])-len(changed)}','No Git reset, commit, push or deployment.'])+'\n',encoding='utf-8')
 validation.update({'packaged_utc':datetime.now(timezone.utc).isoformat(),'changed_existing_files':changed,'new_project_files':created,'maximum_zip_bytes':LIMIT});save(REVIEW/'VALIDATION_SUMMARY.json',validation)
 save(REVIEW/'ENTRY_WORKING_TREE_HASHES.json',entry)
 logs=REVIEW/'test_results';logs.mkdir(exist_ok=True)
 for p in E.glob('*_result.json'):
  result=load(p)
  if result.get('exit_code')!=0 or any(x in p.name for x in ['attempt','failed','interrupted']):continue
  textcopy(p,logs/p.name);log=E/result.get('log',p.name.replace('_result.json','.log'))
  if log.is_file():textcopy(log,logs/log.name)
 (REVIEW/'README_START_HERE.md').write_text('''# Balnadu Apple Liquid Glass Home + Settings\n\nExtract this ZIP and open `index.html`; all content works offline.\n\nRead IMPLEMENTATION_REPORT.md for the final implementation and validation.\n\nSettings movement GIFs consist of actual Flutter-rendered production-widget\nframes at natural spring-clock times. GIFs replay at normal speed;\nno interpolated/mock frames are generated. Home menu GIFs retain real-time\n16 ms samples and demonstrate the original reversible geometry. Home GIFs\ncrop the original raster to its top 390 x 480 pixels, retaining the full menu,\ntrigger and morph path at original scale; unrelated lower artwork is omitted.\nHome GIF encoding uses one shared 128-color palette per animation; Settings GIFs use 256 colors. Full-color Home PNGs remain included. Quarter\nimages and geometry_traces/ record measured capsule/thumb and menu bounds.\n\nBefore images are fresh renders of an isolated copy of the exact saved\ntask-entry production library, with original asset/font fixtures. The working\nproduction library was never swapped. Same-offset Home comparisons retain\nthe original raster pixels. Matrix previews are intentionally reduced to at most 160 pixels wide and encoded\nas 256-color PNGs for a\ncompact archive; their full captures and complete raw sequences remain locally\nunder .codex-review/apple_liquid_glass/screenshots/.\n\nNative switch input, semantics and service ownership are retained. Software\nhaptic tests do not prove a physical vibration. Android hardware switch feel\nand FPS remain pending unless the implementation report records measurement.\n\nNo APKs, secrets, keys or build outputs are included.\n''',encoding='utf-8')
 gallery();manifest={p.relative_to(REVIEW).as_posix():digest(p) for p in sorted(REVIEW.rglob('*')) if p.is_file() and p.name!='MANIFEST_SHA256.json'};save(REVIEW/'MANIFEST_SHA256.json',manifest);verified=verify(REVIEW)
 ARCHIVE.parent.mkdir(exist_ok=True)
 with zipfile.ZipFile(ARCHIVE,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9) as z:
  for p in sorted(REVIEW.rglob('*')):
   if p.is_file():z.write(p,p.relative_to(REVIEW).as_posix())
 assert ARCHIVE.stat().st_size<LIMIT,f'ZIP too large {ARCHIVE.stat().st_size}'
 with zipfile.ZipFile(ARCHIVE) as z:
  assert z.testzip() is None,'ZIP CRC failure'
  with tempfile.TemporaryDirectory(prefix='balnadu-apple-glass-',dir=E) as temporary:
   target=Path(temporary).resolve()
   for info in z.infolist():assert(target/info.filename).resolve().is_relative_to(target),'Unsafe archive path'
   z.extractall(target);assert verify(target)==verified
 result={'zip':str(ARCHIVE),'bytes':ARCHIVE.stat().st_size,'mib':round(ARCHIVE.stat().st_size/1048576,3),'sha256':digest(ARCHIVE),'under_30_mib':True,'crc_verified':True,'safe_extraction_verified':True,**verified};save(E/'PACKAGE_VERIFICATION.json',result);print(json.dumps(result,indent=2))
if __name__=='__main__':main()
