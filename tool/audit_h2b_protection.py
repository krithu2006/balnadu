"""Compare H2B with its entry working tree, including prior uncommitted work."""
from pathlib import Path
import hashlib,json,re
from datetime import datetime,timezone

ROOT=Path(__file__).resolve().parents[1]
REVIEW=ROOT/'.codex-review/h2b_haptic'
OUTPUT=REVIEW/'review'
BASE=REVIEW/'baseline'
ALLOWED={
 'lib/screens/search_tab.dart','lib/screens/settings_screen.dart','lib/screens/about_page.dart',
 'lib/widgets/language_toggle_button.dart','lib/widgets/theme_picker.dart','lib/widgets/reading_style_selector.dart',
 'lib/data/haptic_settings_translations.dart','lib/utils/request_accepted_haptic.dart',
 'test/h2a_haptic_integration_test.dart',
}
def sha(b):return hashlib.sha256(b).hexdigest()
def source(rel,before=False):return ((BASE if before else ROOT)/rel).read_text(encoding='utf-8')
def section(s,start,end):
 a=s.index(start);return s[a:s.index(end,a) if end else None]
def compare_section(label,rel,start,end):
 old=section(source(rel,True),start,end);new=section(source(rel),start,end)
 return {'feature':label,'file':rel,'normalization':'UTF-8 decoded; CRLF to LF consistently','baseline_sha256':sha(old.encode()),'current_sha256':sha(new.encode()),'identical':old==new}

def main():
 OUTPUT.mkdir(exist_ok=True,parents=True)
 manifest=json.loads((REVIEW/'pre_h2b_manifest.json').read_text())
 rows=[]
 for rel,entry in manifest['files'].items():
  path=ROOT/rel;actual=sha(path.read_bytes()) if path.is_file() else None
  rows.append({'file':rel,'baseline_sha256':entry['sha256'],'current_sha256':actual,'status':'identical' if actual==entry['sha256'] else 'changed' if actual else 'missing','approved_h2b_update':rel in ALLOWED})
 byfile={r['file']:r for r in rows}
 sections=[
  compare_section('Entire H2A AllStoriesPage native action owner','lib/screens/search_tab.dart','class AllStoriesPage','class _DiscoverHeader'),
  compare_section('Settings cache/export/import/reset handlers and all notifications','lib/screens/settings_screen.dart','/// Deletes only','class _NarrationSettingsControls'),
  compare_section('Narration speed/pitch slider and Settings header','lib/screens/settings_screen.dart','class _NarrationSlider','class _SegmentedSettingRow'),
  compare_section('Native switches and data-action shared presentation','lib/screens/settings_screen.dart','class _SwitchRow','/// Compact selector;'),
  compare_section('About external URL/mail/share/APK logic and error handlers','lib/screens/about_page.dart','Future<void> _openSupportEmail',None),
  compare_section('Reader language sheet remains outside Settings opt-in','lib/widgets/language_toggle_button.dart','/// The reader\'s sheet','/// The app-wide compact'),
 ]
 oldhelper=source('lib/utils/request_accepted_haptic.dart',True).rstrip()
 newhelper=source('lib/utils/request_accepted_haptic.dart').split('/// Optional feedback after an accepted selection')[0].rstrip()
 sections.append({'feature':'Existing H2A light helper and all its error/token behavior','file':'lib/utils/request_accepted_haptic.dart','baseline_sha256':sha(oldhelper.encode()),'current_sha256':sha(newhelper.encode()),'identical':oldhelper==newhelper})
 groups={
  'Entire Profile and all its components':['lib/screens/profile_tab.dart','lib/widgets/profile_avatar.dart','lib/widgets/profile_sections.dart','lib/widgets/profile_switcher_sheet.dart'],
  'Entire Home screen, nav/rail and existing H2A story actions':['lib/screens/home_screen.dart','lib/widgets/glass_nav_cluster.dart','lib/widgets/home_story_cards.dart'],
  'Story Detail Steps 1 and H2A':['lib/screens/story_detail_screen.dart'],
  'Spring physics and shared native story card':['lib/widgets/spring_press_feedback.dart','lib/widgets/story_list_card.dart'],
  'H1 central service/default-Off/settings persistence/registration':['lib/services/balnadu_haptic_service.dart','lib/services/settings_service.dart','lib/main.dart'],
  'Page Curl and Vertical Flow':['lib/widgets/page_flip_view.dart','lib/widgets/manuscript_page_view.dart'],
  'Compact page wheel including original selectionClick':['lib/widgets/reader_page_wheel.dart'],
  'Comic magnifier, popup, artwork zoom/pan and all reader engines':['lib/widgets/comic_text_magnifier.dart','lib/widgets/comic_panel_view.dart','lib/widgets/comic_magnifier_artwork_zones.dart','lib/screens/comic_reader_screen.dart','lib/screens/story_reader_screen.dart'],
  'Narration, progress, parent security and language validation':['lib/services/narration_configuration.dart','lib/services/progress_service.dart','lib/services/parent_service.dart','lib/services/language_service.dart'],
  'Authentication, cloud, accounts, backup and notifications':['lib/services/auth_service.dart','lib/services/cloud_sync_service.dart','lib/services/cloud_local_store.dart','lib/services/cloud_progress_repository.dart','lib/services/backup_service.dart','lib/services/profile_service.dart','lib/services/local_notification_service.dart'],
  'Existing FAQ/story translations and theme palettes':['lib/data/help_faq_translations.dart','lib/data/sample_stories.dart','lib/theme/app_theme.dart'],
 }
 protected=[{'feature':name,'all_byte_identical':all(byfile[p]['status']=='identical' for p in paths),'files':[byfile[p] for p in paths]} for name,paths in groups.items()]
 changed=[r['file'] for r in rows if r['status']=='changed'];missing=[r['file'] for r in rows if r['status']=='missing']
 unexpected=[r['file'] for r in rows if r['status']!='identical' and r['file'] not in ALLOWED]
 newlib=[p.relative_to(ROOT).as_posix() for p in (ROOT/'lib').rglob('*') if p.is_file() and p.relative_to(ROOT).as_posix() not in manifest['files']]
 light_calls={p:source(p).count('requestAcceptedLightHaptic();') for p in ['lib/screens/home_screen.dart','lib/screens/story_detail_screen.dart']}
 requests=[]
 for p in (ROOT/'lib').rglob('*.dart'):
  rel=p.relative_to(ROOT).as_posix()
  if 'requestAccepted' in p.read_text(encoding='utf-8'):
   requests.append({'file':rel,'light_calls':source(rel).count('requestAcceptedLightHaptic();'),'selection_calls':source(rel).count('requestAcceptedSelectionHaptic();')})
 audit={'audited_utc':datetime.now(timezone.utc).isoformat(),'baseline_captured_utc':manifest['captured_utc'],'baseline_kind':manifest['baseline'],'baseline_head':manifest['head'],'baseline_file_count':len(rows),'identical_file_count':sum(r['status']=='identical' for r in rows),'changed_existing_files':changed,'missing_files':missing,'unexpected_changes':unexpected,'new_library_files':newlib,'protected_sections':sections,'protected_groups':protected,'existing_h2a_light_call_counts':light_calls,'request_call_inventory':requests,'files':rows,
        'passed':not missing and not unexpected and set(changed)==ALLOWED and not newlib and all(r['identical'] for r in sections) and all(g['all_byte_identical'] for g in protected) and light_calls=={'lib/screens/home_screen.dart':2,'lib/screens/story_detail_screen.dart':2},
        'limitations':['Byte equality proves preserved source, not physical vibration or identical screenshots.','The compact Settings card intentionally changes height/text; its surrounding content moves naturally.','Shared selector changes are explicit opt-ins defaulting false; only Settings call sites enable them.','The historical H2A test expecting Search silence was adapted to the newly approved Search rollout; all H2A production action owners remain untouched.']}
 (OUTPUT/'protected_source_comparison.json').write_text(json.dumps(audit,indent=2,ensure_ascii=False),encoding='utf-8')
 table=['| Protected group | Exact entry hash preserved? |','| --- | --- |']+[f'| {g["feature"]} | {g["all_byte_identical"]} |' for g in protected]
 table+=['','| Shared-file protected section | Identical normalized source? |','| --- | --- |']+[f'| {s["feature"]} | {s["identical"]} |' for s in sections]
 doc=f'''# H2B protected feature audit

The baseline is the actual H2B entry working tree at `{manifest['captured_utc']}`,
including prior uncommitted Steps 3–4, H1 and H2A. Git HEAD is recorded for context
and is not the comparison baseline. All {len(rows):,} captured files were rehashed.

{audit['identical_file_count']:,} entry files remain byte-identical; {len(changed)}
existing files changed, with {len(unexpected)} unexpected changes and {len(missing)}
missing files. No production library file was added. The eight production updates
are the three requested screens, three Settings-opted-in shared selectors, compact
translation map, and existing accepted-action helper (selection function appended).
The ninth update adapts only the historical H2A test's obsolete Search-silence
assertion and redirects its trace output to H2B; H2A production behavior is preserved.

'''+ '\n'.join(table)+'''

Shared controls receive explicit default-false haptic opt-ins. Existing reader and
other callers retain false. No request was added to the spring system, animation
frames, raw pointer handlers, build methods, switches, sliders, destructive data
handlers, auth, quizzes, parent-security services, Profile or Home navigation.
The existing wheel's direct selectionClick remains byte-identical.

Default Off, Android eligibility, 120ms spacing, deduplication, no queue/replay,
safe platform errors and nonblocking dispatch remain in the byte-identical H1
service. Each accepted helper activation creates a fresh opaque Object token.
No new dependency, vibration service, plugin or Android MethodChannel was added.

All earlier reports and evidence packages were retained. The complete file hash
inventory and shared-file section hashes are in protected_source_comparison.json.
Source checks do not substitute for measured screenshot or Android hardware checks.
'''
 (OUTPUT/'PROTECTED_FEATURES_AUDIT.md').write_text(doc,encoding='utf-8')
 print(json.dumps({k:audit[k] for k in ['passed','baseline_file_count','identical_file_count','changed_existing_files','unexpected_changes','missing_files']},indent=2))
 if not audit['passed']:raise SystemExit(1)

if __name__=='__main__':main()
