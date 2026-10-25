"""Preserve the actual entry working tree while allowing only the three fixes."""
from pathlib import Path
from datetime import datetime, timezone
import hashlib,json,re,subprocess

ROOT=Path(__file__).resolve().parents[1]
E=ROOT/'.codex-review/final_ui_h3'
ALLOWED_EXISTING={
 'lib/screens/home_screen.dart','lib/widgets/home_utility_menu_route.dart',
 'lib/services/balnadu_haptic_service.dart','lib/main.dart',
 'lib/screens/quiz_screen.dart','lib/screens/interactive_quiz_screen.dart',
 'lib/screens/settings_screen.dart',
}
ALLOWED_NEW={
 'lib/widgets/home_scroll_under_header.dart','lib/utils/verified_haptic_operation.dart',
 'test/home_morph_glass_continuity_test.dart','test/home_scroll_under_header_test.dart',
 'test/h3_haptic_policy_test.dart','test/h3_event_owner_test.dart',
 'tool/final_ui_h3_review_test.dart','tool/audit_final_ui_h3.py',
 'tool/build_final_ui_h3_review_package.py','docs/H3_EVENT_ALLOWLIST.md',
 'docs/FINAL_UI_H3_IMPLEMENTATION_REPORT.md',
}
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest() if p.is_file() else None
def text(p): return p.read_text(encoding='utf-8')
def tokens(s):
 parts=re.findall(r"//[^\n]*|/\*[\s\S]*?\*/|'(?:\\.|[^'\\])*'|\"(?:\\.|[^\"\\])*\"|[A-Za-z_$][\w$]*|\d+(?:\.\d+)?|[^\s]",s)
 parts=[p for p in parts if not p.startswith(('//','/*'))]
 return [p for i,p in enumerate(parts) if not(p==',' and i+1<len(parts) and parts[i+1] in [')',']','}'])]
def call(s,marker,start=0):
 first=s.index(marker,start); opening=s.index('(',first); depth=0; quote=None; escaped=False
 for i in range(opening,len(s)):
  c=s[i]
  if quote:
   if escaped: escaped=False
   elif c=='\\': escaped=True
   elif c==quote: quote=None
   continue
  if c in "'\"": quote=c
  elif c=='(': depth+=1
  elif c==')':
   depth-=1
   if depth==0:return s[first:i+1]
 raise ValueError(marker)
def compare(label,a,b,tokenize=False):
 aa=json.dumps(tokens(a)).encode() if tokenize else a.encode()
 bb=json.dumps(tokens(b)).encode() if tokenize else b.encode()
 return {'feature':label,'identical':aa==bb,'baseline_sha256':hashlib.sha256(aa).hexdigest(),
  'current_sha256':hashlib.sha256(bb).hexdigest(),'normalization':'Dart tokens except comments/whitespace/optional argument, list and map trailing commas' if tokenize else 'UTF-8 text, normalized newlines'}
def main():
 baseline=json.loads((E/'entry_manifest.json').read_text())
 rows=[{'file':name,'baseline_sha256':row['sha256'],'current_sha256':sha(ROOT/name)} for name,row in baseline['files'].items()]
 for row in rows:row['status']='identical' if row['baseline_sha256']==row['current_sha256'] else 'changed' if row['current_sha256'] else 'missing'
 changed=sorted(r['file'] for r in rows if r['status']=='changed')
 missing=[r['file'] for r in rows if r['status']=='missing']
 names=subprocess.check_output(['git','ls-files','-z','--cached','--others','--exclude-standard'],cwd=ROOT).decode().split('\0')
 created=sorted(n for n in set(names) if n and n not in baseline['files'] and (ROOT/n).is_file())
 byname={r['file']:r for r in rows}
 groups={
  'Entire Profile and profile switch workflow':['lib/screens/profile_tab.dart','lib/widgets/profile_switcher_sheet.dart'],
  'Floating navigation animations and gestures':['lib/widgets/glass_nav_cluster.dart'],
  'Shared springs, artwork and original Motion Lab':['lib/widgets/spring_press_feedback.dart','lib/widgets/balnadu_wordmark.dart','lib/dev/motion_lab/lab_widgets.dart','lib/dev/motion_lab/lab_spring.dart','lib/dev/motion_lab/motion_lab.dart'],
  'Page Curl, Vertical Flow, independent page-wheel haptics':['lib/widgets/page_flip_view.dart','lib/widgets/manuscript_page_view.dart','lib/widgets/reader_page_wheel.dart'],
  'Readers, magnifier, narration and saved progress':['lib/screens/story_detail_screen.dart','lib/screens/story_reader_screen.dart','lib/screens/comic_reader_screen.dart','lib/widgets/comic_text_magnifier.dart','lib/widgets/comic_panel_view.dart','lib/services/progress_service.dart','lib/services/narration_configuration.dart'],
  'H2A/H2B controls and existing request helpers':['lib/screens/search_tab.dart','lib/screens/about_page.dart','lib/widgets/language_toggle_button.dart','lib/widgets/reading_style_selector.dart','lib/widgets/theme_picker.dart','lib/utils/request_accepted_haptic.dart'],
  'Device-local feedback preference/translations':['lib/services/settings_service.dart','lib/data/haptic_settings_translations.dart','lib/data/help_faq_translations.dart'],
  'Backup transaction/schema, cloud/auth/PIN/notifications':['lib/services/backup_service.dart','lib/services/cloud_sync_service.dart','lib/services/auth_service.dart','lib/services/parent_service.dart','lib/services/local_notification_service.dart'],
  'Themes, language and story sources':['lib/theme/app_theme.dart','lib/services/language_service.dart','lib/data/sample_stories.dart','lib/data/sample_quiz.dart','lib/models/interactive_quiz.dart','lib/models/story_progress.dart','lib/widgets/glass.dart'],
 }
 protected=[{'feature':label,'all_byte_identical':all(n in byname and byname[n]['status']=='identical' for n in paths),'files':[byname.get(n,{'file':n,'status':'not_in_entry'}) for n in paths]} for label,paths in groups.items()]
 home='lib/screens/home_screen.dart';old=text(E/'baseline'/home);new=text(ROOT/home)
 def header(s):
  key=s.index("key: const ValueKey('home_brand_header')")
  return call(s,'Row(',s.rfind('Row(',0,key))
 sections=[
  compare('Home controller, floating navigation and desktop rail',old[old.index('class HomeController'):old.index('class _HomeTab')],new[new.index('class HomeController'):new.index('class _HomeTab')]),
  compare('Original Home ListView padding, contents, story layout and callbacks',call(old,'ListView(',old.index('class _HomeTab')),call(new,'ListView(',new.index('class _HomeTab')),True),
  compare('Original pinned header Row, wordmark and menu trigger',header(old),header(new),True),
  compare('Original Home headings, menu contents, native callbacks and destinations',old[old.index('class _FloatingHeading'):],new[new.index('class _FloatingHeading'):]),
 ]
 morph='lib/widgets/home_utility_menu_route.dart';old_m=text(E/'baseline'/morph);new_m=text(ROOT/morph)
 fill_declaration=re.search(r'final fillProgress\s*=\s*const Cubic\([^;]+;',new_m)
 fill_expected='final fillProgress = const Cubic(.23, 1, .32, 1).transform(t);'
 fill_valid=fill_declaration is not None and tokens(fill_declaration.group())==tokens(fill_expected)
 normalized_m=new_m
 if fill_valid:
  normalized_m=new_m[:fill_declaration.start()]+new_m[fill_declaration.end():]
  normalized_m=normalized_m.replace('fillProgress','t')
 sections.append(compare('Exact morph geometry, spring, material endpoints and lifecycle; only documented fill progression normalized',old_m,normalized_m,True))
 sections.append({'feature':'Intermediate fill uses exactly the reviewed endpoint-preserving curve','identical':fill_valid})
 old_main=text(E/'baseline/lib/main.dart');new_main=text(ROOT/'lib/main.dart')
 new_main=new_main.replace('      mapping: HapticEventMapping.confirmedActions,\n','')
 sections.append(compare('Application registration, authentication and startup; only named H3 mapping normalized',old_main,new_main,True))
 service='lib/services/balnadu_haptic_service.dart';old_s=text(E/'baseline'/service);new_s=text(ROOT/service)
 sections.append(compare('Central haptic guards, cooldowns, dedup, lifecycle and request/driver logic',old_s[old_s.index('class HapticEventPolicy'):],new_s[new_s.index('class HapticEventPolicy'):]))
 sections.append(compare('Android driver and physical signal set',old_s[:old_s.index('class HapticEventMapping')],new_s[:new_s.index('class HapticEventMapping')]))
 sections.append(compare('H1 default mapping constructor remains unchanged',call(old_s,'const HapticEventMapping('),call(new_s,'const HapticEventMapping('),True))
 settings='lib/screens/settings_screen.dart';old_s=text(E/'baseline'/settings);new_s=text(ROOT/settings)
 sections.append(compare('Settings controls, H2B feedback and preference UI',old_s[old_s.index('class SettingsScreen'):old_s.index('Future<void> _importData')],new_s[new_s.index('class SettingsScreen'):new_s.index('Future<void> _importData')]))
 sections.append(compare('Settings progress dialog, messages and other actions',old_s[old_s.index('Future<void> _showDataProgress'):],new_s[new_s.index('Future<void> _showDataProgress'):]))
 for name in ['lib/screens/quiz_screen.dart','lib/screens/interactive_quiz_screen.dart']:
  a=text(E/'baseline'/name);b=text(ROOT/name)
  marker='_progressService.recordQuizResult' if name.endswith('/quiz_screen.dart') else 'Get.find<ProgressService>().recordQuizResult'
  sections.append(compare(name+' original result acceptance/scoring call',call(a,marker),call(b,marker),True))
 head=subprocess.check_output(['git','rev-parse','HEAD'],cwd=ROOT).decode().strip()
 staged=subprocess.check_output(['git','diff','--cached','--name-only'],cwd=ROOT).decode().splitlines()
 unexpected=[n for n in changed if n not in ALLOWED_EXISTING];unexpected_new=[n for n in created if n not in ALLOWED_NEW]
 result={'audited_utc':datetime.now(timezone.utc).isoformat(),'baseline_head':baseline['head'],'current_head':head,
  'head_unchanged':head==baseline['head'],'staged_files':staged,'comparison_baseline':'Actual entry working tree, preserving all previous uncommitted work',
  'baseline_file_count':len(rows),'identical_file_count':sum(r['status']=='identical' for r in rows),
  'changed_existing_files':changed,'new_project_files':created,'new_file_hashes':{n:sha(ROOT/n) for n in created},
  'missing_files':missing,'unexpected_changes':unexpected,'unexpected_new_files':unexpected_new,
  'protected_groups':protected,'protected_sections':sections,'files':rows,
  'limitations':['Source equality is separate from measured pixels, physical haptics and frame-rate verification.','Authorized event-owner additions are reviewed as presentation-only diff and covered by real owner tests.']}
 result['passed']=bool(not missing and not unexpected and not unexpected_new and result['head_unchanged'] and not staged and all(g['all_byte_identical'] for g in protected) and all(s['identical'] for s in sections))
 review=E/'review';review.mkdir(exist_ok=True,parents=True)
 (review/'protected_source_comparison.json').write_text(json.dumps(result,indent=2),encoding='utf-8')
 lines=['# Protected features audit','',f"All {len(rows):,} task-entry files rehashed; {result['identical_file_count']:,} byte-identical. No missing files: {not missing}.",'','| Protected feature | Entry bytes preserved? |','| --- | --- |']
 lines += [f"| {r['feature']} | {r['all_byte_identical']} |" for r in protected]
 lines += ['','| Shared source section | Identical? |','| --- | --- |']
 lines += [f"| {r['feature']} | {r['identical']} |" for r in sections]
 lines += ['',f"Changed existing files: `{', '.join(changed)}`.",f"Audit passed: **{result['passed']}**. All earlier uncommitted work retained; HEAD unchanged and index empty.",'Source equality does not establish Android feel or FPS; see independent rendered and driver-trace evidence.']
 (review/'PROTECTED_FEATURES_AUDIT.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
 print(json.dumps({k:result[k] for k in ['passed','baseline_file_count','identical_file_count','changed_existing_files','new_project_files','missing_files','unexpected_changes','unexpected_new_files']},indent=2))
 if not result['passed']: raise SystemExit(1)
if __name__=='__main__':main()
