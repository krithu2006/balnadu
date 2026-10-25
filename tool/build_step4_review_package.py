"""Build the portable Step 4 review archive from recorded results and real renders.
Run after validation; never changes production or saved app data.
"""
from pathlib import Path, PurePosixPath
from html.parser import HTMLParser
from urllib.parse import urlsplit, unquote
import datetime
import hashlib
import json
import re
import shutil
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
EVIDENCE = ROOT / '.codex-review/about_help_spring'
SHARE = ROOT / '.codex-review/share'
ARCHIVE = SHARE / 'Balnadu_Step4_UI_Review.zip'


def relative_assets(html):
    class Assets(HTMLParser):
        def __init__(self):
            super().__init__(); self.paths = []
        def handle_starttag(self, tag, attrs):
            for name, value in attrs:
                if name in ('src', 'href') and value:
                    url = urlsplit(value)
                    if not url.scheme and not url.netloc and url.path:
                        self.paths.append(unquote(url.path))
                    elif name == 'src':
                        raise ValueError(f'External image/resource in offline gallery: {value}')
    parser = Assets(); parser.feed(html); return parser.paths


def validate_tree(root):
    required = ['README_START_HERE.md', 'STEP4_IMPLEMENTATION_REPORT.md',
        'HAPTIC_HANDOFF.md', 'REMAINING_BUTTONS_MATRIX.csv', 'VALIDATION_SUMMARY.json',
        'CHANGED_FILES.txt', 'index.html']
    for name in required:
        assert (root / name).is_file(), name
    for folder in ['screenshots', 'animations', 'test_results']:
        assert any((root / folder).iterdir()), folder
    for page in root.rglob('*.html'):
        for name in relative_assets(page.read_text(encoding='utf-8')):
            target = (page.parent / name).resolve()
            assert target.is_relative_to(root.resolve()), name
            assert target.is_file(), f'Missing gallery reference {name}'
    forbidden = {'.env', 'key.properties', 'google-services.json', 'GoogleService-Info.plist'}
    for path in root.rglob('*'):
        if path.is_file():
            assert path.name not in forbidden
            assert path.suffix.lower() not in {'.apk', '.jks', '.keystore', '.aab'}


def main():
    results = json.loads((EVIDENCE / 'validation_results.json').read_text(encoding='utf-8'))
    baseline = json.loads((EVIDENCE / 'step4_baseline.json').read_text(encoding='utf-8'))
    tracked = [p for p in baseline['hashes'] if p and (ROOT / p).is_file()
        and hashlib.sha256((ROOT / p).read_bytes()).hexdigest() != baseline['hashes'][p]]
    created = subprocess.check_output(['git', 'ls-files', '--others', '--exclude-standard', '-z'], cwd=ROOT).decode().split('\0')
    created = [p for p in created if p and p not in baseline['hashes']]
    results['current_git_commit'] = subprocess.check_output(['git','rev-parse','HEAD'],cwd=ROOT).decode().strip()
    results['git_branch'] = subprocess.check_output(['git','branch','--show-current'],cwd=ROOT).decode().strip()
    results['baseline_commit'] = baseline['commit']
    results['baseline_git_status'] = baseline['status']
    results['earlier_steps'] = 'Steps 1 and 2 are committed. Step 3 was already uncommitted at this task baseline and is preserved byte-for-byte; its five modified and seven new files are excluded from Step 4 changes.'
    results['packaged_at'] = datetime.datetime.now(datetime.timezone(datetime.timedelta(hours=5,minutes=30))).isoformat()
    results['changed_existing_files'] = tracked
    results['preexisting_untracked_files'] = baseline['preexisting_untracked']
    results['new_files'] = created
    SHARE.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='step4_package_', dir=SHARE) as working:
        package = Path(working)
        shutil.copy2(ROOT / 'docs/ABOUT_HELP_SPRING_STEP_4.md', package / 'STEP4_IMPLEMENTATION_REPORT.md')
        shutil.copy2(EVIDENCE / 'HAPTIC_HANDOFF.md', package / 'HAPTIC_HANDOFF.md')
        shutil.copy2(EVIDENCE / 'REMAINING_BUTTONS_MATRIX.csv', package / 'REMAINING_BUTTONS_MATRIX.csv')
        shutil.copy2(ROOT / 'docs/REMAINING_BUTTONS_STEP_4.md', package / 'REMAINING_BUTTONS_STEP_4.md')
        faq_source = (ROOT / 'lib/data/help_faq_translations.dart').read_text(encoding='utf-8')
        faq_content = {}
        for name, body in re.findall(r'const (helpFaq\w+) = <String, String>\{(.*?)\n\};', faq_source, re.S):
            faq_content[name] = dict(re.findall(r"'(settings_faq_[qa]\d+)':\s*'((?:\\.|[^'\\])*)'", body))
            assert len(faq_content[name]) == 16, name
        assert len(faq_content) == 3
        (package / 'FAQ_ADDITIONS.json').write_text(json.dumps(faq_content,indent=2,ensure_ascii=False),encoding='utf-8')
        (package / 'VALIDATION_SUMMARY.json').write_text(json.dumps(results,indent=2,ensure_ascii=False),encoding='utf-8')
        lines = ['STEP 4 BASELINE FILES MODIFIED', *tracked, '', 'STEP 4 NEW PROJECT FILES', *created,
            '', 'EARLIER WORK', results['earlier_steps'],
            '', 'GENERATED REVIEW ARTIFACTS (ignored by Git)',
            '.codex-review/about_help_spring/: baseline manifest, recorded logs, before/after images, real frames, comparisons, portable gallery',
            '.codex-review/share/Balnadu_Step4_UI_Review.zip',
            '.codex-review/share/Balnadu_Step4_UI_Review_verification.json']
        (package / 'CHANGED_FILES.txt').write_text('\n'.join(lines)+'\n',encoding='utf-8')
        portable = EVIDENCE / 'portable'
        for folder in ['screenshots','animations']:
            shutil.copytree(portable / folder, package / folder)
        gallery = (portable / 'evidence_index.html').read_text(encoding='utf-8')
        nav = '<nav style="padding:20px"><a href="README_START_HERE.md">Start here</a> · <a href="STEP4_IMPLEMENTATION_REPORT.md">Implementation report</a> · <a href="HAPTIC_HANDOFF.md">Haptic plan</a> · <a href="REMAINING_BUTTONS_MATRIX.csv">Controls matrix</a> · <a href="VALIDATION_SUMMARY.json">Validation</a> · <a href="CHANGED_FILES.txt">Changed files</a></nav>'
        if '<body>' in gallery:
            gallery = gallery.replace('<body>', '<body>'+nav, 1)
        else:
            gallery = gallery.replace('<main>', '<main>'+nav, 1)
        (package / 'index.html').write_text(gallery,encoding='utf-8')
        for name in ['SCREENSHOT_COMPARISONS.json', 'EVIDENCE_QA_SUMMARY.json', 'protected_source_comparison.json']:
            source = EVIDENCE / name
            if not source.exists(): source = portable / name
            if source.exists(): shutil.copy2(source, package / name)
        summaries = package / 'test_results'; summaries.mkdir()
        log_names = {'analyzer':'analyzer_final.log','focused':'focused.log','full_suite':'full_test.log',
            'web_build':'web_build_final.log','diff_check':'diff_check.log'}
        for label, name in log_names.items():
            source = EVIDENCE / name
            assert source.is_file(), f'Missing completed validation log: {name}'
            content = source.read_text(encoding='utf-8-sig',errors='replace')
            if label == 'full_suite':
                matches = list(re.finditer(r'^.*(?:\[E\]|Failing tests:|EXCEPTION|Some tests failed).*$', content, re.M))
                details=[]
                for match in matches:
                    details.append(content[max(0,match.start()-200):min(len(content),match.end()+1800)])
                content = 'Full-suite recorded summary\n'+ '\n'.join(content.splitlines()[-18:])+'\n\nFailure/exception details\n'+ ('\n'.join(details) if details else 'No failed tests reported.')
            content = content.replace(str(ROOT), '<project>').replace(ROOT.as_posix(), '<project>')
            content = re.sub(r'C:[/\\]Users[/\\][^\r\n]*?[/\\]flutter-sdk', '<flutter-sdk>', content)
            content = re.sub(r'C:[/\\]Users[/\\][^/\\\s]+', '<user>', content)
            (summaries / (label+'.txt')).write_text(content,encoding='utf-8')
        for extra in results.get('isolated_rechecks',[]):
            source=EVIDENCE/extra['log']
            if source.exists(): shutil.copy2(source,summaries/source.name)
        for name in results.get('preliminary_logs',[]):
            content=(EVIDENCE/name).read_text(encoding='utf-8-sig',errors='replace')
            content=content.replace(str(ROOT),'<project>').replace(ROOT.as_posix(),'<project>')
            content=re.sub(r'C:[/\\]Users[/\\][^\r\n]*?[/\\]flutter-sdk','<flutter-sdk>',content)
            content=re.sub(r'C:[/\\]Users[/\\][^/\\\s]+','<user>',content)
            (summaries/name).write_text(content,encoding='utf-8')
        (package / 'README_START_HERE.md').write_text(results['executive_summary']+'''

Open `index.html` after extracting this ZIP. It works without a local server or access to the original computer. Image and animation references are relative to this package.

- `STEP4_IMPLEMENTATION_REPORT.md`: exact controls, changes, added localized FAQs, exclusions, behavior and limitations.
- `HAPTIC_HANDOFF.md`: future centralized-service handoff. No H1–H4 implementation, setting/default decision or production haptic changes.
- `REMAINING_BUTTONS_MATRIX.csv`: app-wide remaining control families, exclusions, classifications and future risk.
- `VALIDATION_SUMMARY.json`: machine-readable actual results, Git identity, file lists and unresolved issues.
- `CHANGED_FILES.txt`: Step 4 changes distinguished from the baseline.
- `screenshots/` and `animations/`: actual Flutter host renders. Cancel-return animations keep the real screen visible; normal activation/navigation is tested separately.
- `test_results/`: analyzer, focused tests, full-suite summary/failures, release Web build and diff check.

No build directory, APK, credentials, signing keys, Firebase private keys, user backups or dependencies are included. Android physical-device performance and tactile behavior remain unverified unless validation explicitly says otherwise. Screenshot sampling is not a runtime FPS measurement.
''',encoding='utf-8')
        validate_tree(package)
        manifest={p.relative_to(package).as_posix():hashlib.sha256(p.read_bytes()).hexdigest() for p in package.rglob('*') if p.is_file()}
        (package/'PACKAGE_MANIFEST.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
        with zipfile.ZipFile(ARCHIVE,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as archive:
            for path in sorted(package.rglob('*')):
                if path.is_file(): archive.write(path,path.relative_to(package).as_posix())
        with zipfile.ZipFile(ARCHIVE) as archive:
            assert archive.testzip() is None
            for name in archive.namelist():
                posix=PurePosixPath(name)
                assert not posix.is_absolute() and '..' not in posix.parts and ':' not in name
            with tempfile.TemporaryDirectory(prefix='step4_verify_',dir=SHARE) as extracted:
                target=Path(extracted);archive.extractall(target);validate_tree(target)
                for name,digest in manifest.items(): assert hashlib.sha256((target/name).read_bytes()).hexdigest()==digest,name
            count=len(archive.namelist())
        verification={'archive':str(ARCHIVE),'bytes':ARCHIVE.stat().st_size,'mib':round(ARCHIVE.stat().st_size/1024**2,2),
            'entries':count,'zip_crc':'passed','extract_and_hash_check':'passed','all_relative_html_assets_resolve':True,
            'required_deliverables_present':True,'under_30_mib':ARCHIVE.stat().st_size<30*1024**2,
            'sha256':hashlib.sha256(ARCHIVE.read_bytes()).hexdigest()}
        (SHARE/'Balnadu_Step4_UI_Review_verification.json').write_text(json.dumps(verification,indent=2),encoding='utf-8')
        print(json.dumps(verification,indent=2))

if __name__ == '__main__': main()
