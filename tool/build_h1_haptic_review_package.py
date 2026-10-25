"""Package completed H1 validation, source review and actual Flutter evidence."""
from pathlib import Path, PurePosixPath
from html.parser import HTMLParser
from urllib.parse import urlsplit, unquote
import contextlib
import datetime
import difflib
import hashlib
import io
import json
import re
import runpy
import shutil
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
EVIDENCE = ROOT / '.codex-review/h1_haptic_foundation'
SHARE = ROOT / '.codex-review/share'
ARCHIVE = SHARE / 'Balnadu_H1_Haptic_Foundation_Review.zip'
DOCS = {
    'H1_IMPLEMENTATION_REPORT.md': 'docs/H1_IMPLEMENTATION_REPORT.md',
    'HAPTIC_SERVICE_ARCHITECTURE.md': 'docs/H1_HAPTIC_SERVICE_ARCHITECTURE.md',
    'HAPTIC_EVENT_POLICY.md': 'docs/H1_HAPTIC_EVENT_POLICY.md',
    'SETTINGS_PREFERENCE_SPEC.md': 'docs/H1_SETTINGS_PREFERENCE_SPEC.md',
    'H2_INTEGRATION_PROPOSAL.md': 'docs/H2_INTEGRATION_PROPOSAL.md',
    'PROTECTED_FEATURES_AUDIT.md': 'docs/H1_PROTECTED_FEATURES_AUDIT.md',
}
REQUIRED = [*DOCS, 'README_START_HERE.md', 'CHANGED_FILES.txt',
            'VALIDATION_SUMMARY.json', 'index.html', 'source/H1_INTEGRATION.patch',
            'source/balnadu_haptic_service.dart', 'source/haptic_settings_translations.dart']


def relative_assets(text):
    class Assets(HTMLParser):
        def __init__(self):
            super().__init__()
            self.paths = []

        def handle_starttag(self, tag, attrs):
            for name, value in attrs:
                if name not in ('src', 'href') or not value:
                    continue
                url = urlsplit(value)
                if not url.scheme and not url.netloc and url.path:
                    self.paths.append(unquote(url.path))
                elif name == 'src':
                    raise ValueError(f'External offline resource: {value}')
    parser = Assets()
    parser.feed(text)
    return parser.paths


def validate_tree(root):
    for name in REQUIRED:
        assert (root/name).is_file(), name
    for name in ['screenshots', 'test_results']:
        assert any((root/name).iterdir()), name
    for page in root.rglob('*.html'):
        for name in relative_assets(page.read_text(encoding='utf-8')):
            path = (page.parent/name).resolve()
            assert path.is_relative_to(root.resolve()) and path.is_file(), name
    for path in root.rglob('*'):
        if path.is_file():
            assert path.name not in {'.env', 'google-services.json', 'GoogleService-Info.plist', 'key.properties'}
            assert path.suffix.lower() not in {'.apk', '.aab', '.jks', '.keystore', '.pem', '.p12'}


def sanitize(text):
    text = text.replace(str(ROOT), '<project>').replace(ROOT.as_posix(), '<project>')
    text = re.sub(r'C:[/\\]Users[/\\][^\r\n]*?[/\\]flutter-sdk', '<flutter-sdk>', text)
    return re.sub(r'C:[/\\]Users[/\\][^/\\\s]+', '<user>', text)


def source_review(package):
    # The audit reconstructs all four entry files from exact additive-only edits
    # and asserts their original hashes before this diff is produced.
    with contextlib.redirect_stdout(io.StringIO()):
        audit = runpy.run_path(str(EVIDENCE/'audit_protected_sources.py'))
    assert audit['result']['passed']
    before = {
        'lib/main.dart': audit['main_without_h1'],
        'lib/services/settings_service.dart': audit['settings_without_h1'],
        'lib/services/language_service.dart': audit['language_without_h1'],
        'lib/screens/settings_screen.dart': audit['screen_without_h1'],
        'lib/services/balnadu_haptic_service.dart': '',
        'lib/data/haptic_settings_translations.dart': '',
    }
    source = package/'source'
    source.mkdir()
    patch = []
    for name, original in before.items():
        current = (ROOT/name).read_text(encoding='utf-8')
        patch.extend(difflib.unified_diff(original.splitlines(True), current.splitlines(True),
                                         fromfile='a/'+name, tofile='b/'+name))
    (source/'H1_INTEGRATION.patch').write_text(''.join(patch), encoding='utf-8')
    for name in ['lib/services/balnadu_haptic_service.dart', 'lib/data/haptic_settings_translations.dart']:
        shutil.copy2(ROOT/name, source/Path(name).name)
    (source/'tests').mkdir()
    for name in ['test/balnadu_haptic_service_test.dart', 'test/h1_haptic_settings_test.dart']:
        shutil.copy2(ROOT/name, source/'tests'/Path(name).name)


def main():
    results = json.loads((EVIDENCE/'validation_results.json').read_text(encoding='utf-8'))
    baseline = json.loads((EVIDENCE/'h1_baseline.json').read_text(encoding='utf-8'))
    changed = [name for name, digest in baseline['hashes'].items()
               if (ROOT/name).is_file() and hashlib.sha256((ROOT/name).read_bytes()).hexdigest() != digest]
    created = subprocess.check_output(['git','ls-files','--others','--exclude-standard','-z'], cwd=ROOT).decode().split('\0')
    created = [name for name in created if name and name not in baseline['hashes']]
    results.update({
        'current_git_commit': subprocess.check_output(['git','rev-parse','HEAD'],cwd=ROOT).decode().strip(),
        'git_branch': subprocess.check_output(['git','branch','--show-current'],cwd=ROOT).decode().strip(),
        'baseline_commit': baseline['commit'],
        'baseline_git_status': baseline['status'],
        'changed_existing_files': changed,
        'new_files': created,
        'preexisting_untracked_files_preserved': baseline['preexisting_untracked'],
        'earlier_work': 'Steps 1–2 committed; Steps 3–4 were already uncommitted at H1 entry. H1 differences compare against that complete working-tree snapshot.',
        'packaged_at': datetime.datetime.now(datetime.timezone(datetime.timedelta(hours=5,minutes=30))).isoformat(),
    })
    SHARE.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='h1_package_', dir=SHARE) as staging:
        package = Path(staging)
        for destination, original in DOCS.items():
            shutil.copy2(ROOT/original, package/destination)
        source_review(package)
        (package/'VALIDATION_SUMMARY.json').write_text(json.dumps(results,indent=2,ensure_ascii=False),encoding='utf-8')
        lines = ['H1 EXISTING FILES MODIFIED', *changed, '', 'H1 NEW PROJECT FILES', *created,
                 '', 'EARLIER WORK', results['earlier_work'], '', 'PREEXISTING UNTRACKED FILES (PRESERVED)',
                 *baseline['preexisting_untracked'], '', 'GENERATED REVIEW OUTPUT (GIT-IGNORED)',
                 '.codex-review/h1_haptic_foundation/: entry hashes, captures, comparisons, validation logs and portable gallery',
                 '.codex-review/share/Balnadu_H1_Haptic_Foundation_Review.zip',
                 '.codex-review/share/Balnadu_H1_Haptic_Foundation_Review_verification.json']
        (package/'CHANGED_FILES.txt').write_text('\n'.join(lines)+'\n',encoding='utf-8')
        shutil.copytree(EVIDENCE/'portable/screenshots',package/'screenshots')
        for name in ['SCREENSHOT_COMPARISONS.json','EVIDENCE_QA_SUMMARY.json','protected_source_comparison.json']:
            shutil.copy2(EVIDENCE/name,package/name)
        gallery = (EVIDENCE/'portable/evidence_index.html').read_text(encoding='utf-8')
        links = ['README_START_HERE.md', *DOCS, 'CHANGED_FILES.txt', 'VALIDATION_SUMMARY.json', 'source/H1_INTEGRATION.patch']
        nav = '<nav style="padding:20px;display:flex;gap:15px;flex-wrap:wrap">'+''.join(f'<a href="{p}">{p.replace("_"," ")}</a>' for p in links)+'</nav>'
        gallery = gallery.replace('<main>', '<main>'+nav, 1)
        (package/'index.html').write_text(gallery,encoding='utf-8')
        logs = package/'test_results'
        logs.mkdir()
        inputs = {'analyzer.txt':'analyzer_final.log','service_focused.txt':'service_focused.log',
                  'settings_focused.txt':'settings_focused.log','full_suite.txt':'full_test.log',
                  'focused_final.txt':'focused_final.log',
                  'web_build.txt':'web_build_final.log','diff_check.txt':'diff_check.log','devices.txt':'devices.log'}
        for destination, original in inputs.items():
            content=(EVIDENCE/original).read_text(encoding='utf-8-sig',errors='replace')
            if destination == 'full_suite.txt':
                failures=[]
                for match in re.finditer(r'^.*(?:\[E\]|Failing tests:|EXCEPTION|Some tests failed).*$',content,re.M):
                    failures.append(content[max(0,match.start()-200):min(len(content),match.end()+1800)])
                content='Recorded full-suite summary\n'+'\n'.join(content.splitlines()[-18:])+'\n\nFailure/exception details\n'+('\n'.join(failures) if failures else 'No failed tests in final run.')
            (logs/destination).write_text(sanitize(content),encoding='utf-8')
        for original in results.get('preliminary_logs',[]):
            (logs/original).write_text(sanitize((EVIDENCE/original).read_text(encoding='utf-8-sig',errors='replace')),encoding='utf-8')
        for item in results.get('isolated_rechecks',[]):
            original=item['log']
            (logs/original).write_text(sanitize((EVIDENCE/original).read_text(encoding='utf-8-sig',errors='replace')),encoding='utf-8')
        (package/'README_START_HERE.md').write_text(results['executive_summary']+'''

Extract the ZIP, then open `index.html`. All gallery references resolve locally without a server or access to the development machine.

- `H1_IMPLEMENTATION_REPORT.md`: exact source/UI changes, scope, visual comparisons, tests and limits.
- `HAPTIC_SERVICE_ARCHITECTURE.md`, `HAPTIC_EVENT_POLICY.md`, `SETTINGS_PREFERENCE_SPEC.md`: driver/policy/storage contracts.
- `H2_INTEGRATION_PROPOSAL.md`: separately reviewable future targets. No H2 hooks were implemented.
- `PROTECTED_FEATURES_AUDIT.md` and `protected_source_comparison.json`: baseline preservation evidence.
- `source/`: exact new production sources, focused test sources and additive-only integration diff against the H1-entry tree. These are review snapshots; running tests requires the original Flutter project and existing dependencies.
- `VALIDATION_SUMMARY.json`, `CHANGED_FILES.txt`, `test_results/`: actual results and file ownership.
- `screenshots/`, comparison and image-QA JSON: real host Flutter renders, not physical Android recordings.

No APK/build directory, credentials, keystore, cloud secrets, personal user backup, cache or dependency bundle is included. No demonstration vibration or new spring was added to the native switch. Physical Android feel and TalkBack still require device verification.
''',encoding='utf-8')
        validate_tree(package)
        manifest = {p.relative_to(package).as_posix():hashlib.sha256(p.read_bytes()).hexdigest()
                    for p in package.rglob('*') if p.is_file()}
        (package/'PACKAGE_MANIFEST.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
        with zipfile.ZipFile(ARCHIVE,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as archive:
            for path in sorted(package.rglob('*')):
                if path.is_file(): archive.write(path,path.relative_to(package).as_posix())
        with zipfile.ZipFile(ARCHIVE) as archive:
            assert archive.testzip() is None
            for name in archive.namelist():
                path=PurePosixPath(name)
                assert not path.is_absolute() and '..' not in path.parts and ':' not in name
            with tempfile.TemporaryDirectory(prefix='h1_verify_',dir=SHARE) as extracted:
                target=Path(extracted)
                archive.extractall(target)
                validate_tree(target)
                for name,digest in manifest.items():
                    assert hashlib.sha256((target/name).read_bytes()).hexdigest()==digest,name
            count=len(archive.namelist())
        verification={'archive':str(ARCHIVE),'bytes':ARCHIVE.stat().st_size,
                      'mib':round(ARCHIVE.stat().st_size/1024**2,2),'entries':count,
                      'zip_crc':'passed','extract_and_hash_check':'passed',
                      'all_relative_html_assets_resolve':True,'required_deliverables_present':True,
                      'under_30_mib':ARCHIVE.stat().st_size<30*1024**2,
                      'sha256':hashlib.sha256(ARCHIVE.read_bytes()).hexdigest()}
        (SHARE/'Balnadu_H1_Haptic_Foundation_Review_verification.json').write_text(json.dumps(verification,indent=2),encoding='utf-8')
        print(json.dumps(verification,indent=2))


if __name__ == '__main__':
    main()
