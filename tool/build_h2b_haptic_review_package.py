"""Package the limited H2B integration against its entry working-tree snapshot."""
from pathlib import Path
from html.parser import HTMLParser
from urllib.parse import urlsplit, unquote
import datetime
import difflib
import hashlib
import html
import json
import re
import shutil
import subprocess
import tempfile
import zipfile


ROOT = Path(__file__).resolve().parents[1]
EVIDENCE = ROOT / '.codex-review/h2b_haptic'
REVIEW = EVIDENCE / 'review'
SHARE = ROOT / '.codex-review/share'
ARCHIVE = SHARE / 'Balnadu_H2B_Haptic_Review.zip'
SOURCES = [
    'lib/screens/search_tab.dart', 'lib/screens/about_page.dart',
    'lib/screens/settings_screen.dart', 'lib/widgets/language_toggle_button.dart',
    'lib/widgets/reading_style_selector.dart', 'lib/widgets/theme_picker.dart',
    'lib/data/haptic_settings_translations.dart', 'lib/utils/request_accepted_haptic.dart',
]
ALLOWED_EXISTING = SOURCES + ['test/h2a_haptic_integration_test.dart']

REQUIRED = [
    'README_START_HERE.md', 'H2B_IMPLEMENTATION_REPORT.md',
    'HAPTIC_EVENT_TRACE.json', 'HAPTIC_CONTROLS_MATRIX.csv',
    'PROTECTED_FEATURES_AUDIT.md', 'CHANGED_FILES.txt',
    'VALIDATION_SUMMARY.json', 'ANDROID_TEST_CHECKLIST.md', 'COMPACT_SETTINGS_DESCRIPTION.md', 'index.html',
    'source/H2B_INTEGRATION.patch', 'MANIFEST_SHA256.json',
]


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def sanitize(text):
    text = text.replace(str(ROOT), '<project>').replace(ROOT.as_posix(), '<project>')
    text = re.sub(r'C:[/\\]Users[/\\][^\r\n]*?[/\\]flutter-sdk', '<flutter-sdk>', text)
    return re.sub(r'C:[/\\]Users[/\\][^/\\\s]+', '<user>', text)


def validate(root):
    for name in REQUIRED:
        assert (root/name).is_file(), name
    for name in ['screenshots', 'test_results']:
        assert any((root/name).iterdir()), name
    assert list((root/'screenshots').glob('*_before.png'))
    assert list((root/'screenshots').glob('*_after.png'))

    class Links(HTMLParser):
        def handle_starttag(self, tag, attrs):
            for key, value in attrs:
                if key not in ('src', 'href') or not value:
                    continue
                url = urlsplit(value)
                assert not url.scheme and not url.netloc, value
                if not url.path:
                    continue
                target = (self.page.parent/unquote(url.path)).resolve()
                assert target.is_relative_to(root.resolve()) and target.is_file(), value

    checked_links = 0
    for page in root.rglob('*.html'):
        parser = Links()
        parser.page = page
        parser.feed(page.read_text(encoding='utf-8'))
        checked_links += 1
    manifest = json.loads((root/'MANIFEST_SHA256.json').read_text(encoding='utf-8'))
    for name, expected in manifest.items():
        assert digest(root/name) == expected, name
    for path in root.rglob('*'):
        if path.is_file():
            assert path.name not in {'.env', 'google-services.json', 'GoogleService-Info.plist', 'key.properties'}
            assert path.suffix.lower() not in {'.apk', '.aab', '.jks', '.keystore', '.pem', '.p12'}
    return {'required_files': len(REQUIRED), 'hashed_files': len(manifest), 'offline_html_pages': checked_links}


def main():
    REVIEW.mkdir(parents=True, exist_ok=True)
    baseline = json.loads((EVIDENCE/'pre_h2b_manifest.json').read_text(encoding='utf-8'))
    current = subprocess.check_output(
        ['git', 'ls-files', '-z', '--cached', '--others', '--exclude-standard'], cwd=ROOT,
    ).decode().split('\0')
    current = sorted(set(p for p in current if p and (ROOT/p).is_file()))
    changed = [n for n, v in baseline['files'].items() if digest(ROOT/n) != v['sha256']]
    created = [n for n in current if n not in baseline['files']]
    assert sorted(changed) == sorted(ALLOWED_EXISTING), changed
    validation = json.loads((EVIDENCE/'validation_results.json').read_text(encoding='utf-8'))
    validation.update({
        'packaged_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
        'baseline_file_count': len(baseline['files']),
        'baseline_unchanged_file_count': len(baseline['files']) - len(changed),
        'changed_existing_files': changed, 'new_project_files': created,
        'baseline_commit': baseline['head'], 'baseline_git_status': baseline['git_status'],
        'comparison_baseline': 'Entry working tree including Steps 3–4, H1 and H2A, not Git HEAD.',
    })
    (REVIEW/'VALIDATION_SUMMARY.json').write_text(json.dumps(validation, indent=2), encoding='utf-8')
    shutil.copy2(ROOT/'docs/H2B_IMPLEMENTATION_REPORT.md', REVIEW/'H2B_IMPLEMENTATION_REPORT.md')
    shutil.copy2(EVIDENCE/'HAPTIC_EVENT_TRACE.json', REVIEW/'HAPTIC_EVENT_TRACE.json')
    for name in ['SCREENSHOT_COMPARISONS.json', 'EVIDENCE_QA_SUMMARY.json',
                 'protected_source_comparison.json',
                 'CAPTURE_SOURCE_PROVENANCE.json']:
        if (EVIDENCE/name).is_file():
            shutil.copy2(EVIDENCE/name, REVIEW/name)
        elif (EVIDENCE/'portable'/name).is_file():
            shutil.copy2(EVIDENCE/'portable'/name, REVIEW/name)
        assert (REVIEW/name).is_file(), name
    (REVIEW/'H2B_ENTRY_HASHES.json').write_text(json.dumps(baseline, indent=2), encoding='utf-8')
    source = REVIEW/'source'
    source.mkdir(exist_ok=True)
    patch = []
    for name in ALLOWED_EXISTING:
        prior = EVIDENCE/'baseline'/name
        before = prior.read_text(encoding='utf-8') if prior.is_file() else ''
        after = (ROOT/name).read_text(encoding='utf-8')
        patch.extend(difflib.unified_diff(before.splitlines(True), after.splitlines(True), fromfile='a/'+name, tofile='b/'+name))
        dest = source/name
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT/name, dest)
    (source/'H2B_INTEGRATION.patch').write_text(''.join(patch), encoding='utf-8')
    review_sources = [
        'test/h2b_search_about_haptic_test.dart', 'test/h2b_settings_haptic_test.dart',
        'test/h2a_haptic_integration_test.dart', 'tool/h2b_haptic_review_test.dart',
        'tool/package_h2b_haptic_evidence.py', 'tool/audit_h2b_protection.py',
        'tool/build_h2b_haptic_review_package.py',
        'lib/services/balnadu_haptic_service.dart',
        'lib/services/settings_service.dart', 'lib/screens/settings_screen.dart',
        'test/balnadu_haptic_service_test.dart', 'test/h1_haptic_settings_test.dart',
    ]
    for name in review_sources:
        dest = source/name
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT/name, dest)
    for name in ['H2B_EVENT_TRACE_SCHEMA.md', 'VISUAL_CAPTURE_NOTES.md', 'VISUAL_EVIDENCE.md']:
        if (EVIDENCE/name).is_file():
            shutil.copy2(EVIDENCE/name, REVIEW/name)
    shutil.copytree(EVIDENCE/'portable/screenshots', REVIEW/'screenshots', dirs_exist_ok=True)
    logs = REVIEW/'test_results'
    logs.mkdir(exist_ok=True)
    for path in sorted((EVIDENCE/'test_results').glob('*')):
        if path.is_file():
            (logs/path.name).write_text(sanitize(path.read_text(encoding='utf-8-sig', errors='replace')), encoding='utf-8')
    for path in sorted(EVIDENCE.glob('*.log')):
        (logs/path.name).write_text(sanitize(path.read_text(encoding='utf-8-sig', errors='replace')), encoding='utf-8')
    for path in sorted((EVIDENCE/'logs').glob('*.log')):
        (logs/path.name).write_text(sanitize(path.read_text(encoding='utf-8-sig', errors='replace')), encoding='utf-8')
    for path in sorted(EVIDENCE.glob('*_result.json')):
        (logs/path.name).write_text(sanitize(path.read_text(encoding='utf-8-sig')), encoding='utf-8')
    for name in ['search_about_trace.json', 'settings_trace.json', 'h2a_regression_trace.json']:
        assert (EVIDENCE/name).is_file(), name
        shutil.copy2(EVIDENCE/name, logs/name)
    lines = [
        'H2B EXISTING FILES MODIFIED (entry working-tree comparison)', *changed,
        '', 'H2B NEW PROJECT FILES', *created,
        '', 'PREVIOUS WORK',
        'All other 1,092 entry files remain byte-identical. Earlier uncommitted work is preserved.',
        'See H2B_ENTRY_HASHES.json for all entry hashes and the exact initial Git status.',
        '', 'GENERATED REVIEW OUTPUT (GIT-IGNORED)',
        '.codex-review/h2b_haptic/: baseline, actual captures, traces, audits, logs and portable review',
        '.codex-review/share/Balnadu_H2B_Haptic_Review.zip',
        '.codex-review/share/Balnadu_H2B_Haptic_Review_verification.json',
    ]
    (REVIEW/'CHANGED_FILES.txt').write_text('\n'.join(lines)+'\n', encoding='utf-8')
    (REVIEW/'README_START_HERE.md').write_text('''# Balnadu H2B review

Extract this ZIP, then open `index.html`. No development drive, server or Flutter installation is required to read the report and view screenshots.

H2B extends optional light activations and actual selection-change feedback to the approved Search, Settings and About/FAQ controls. Existing H2A story actions are preserved. Settings remains default Off. Host recording-driver tests do not prove physical phone vibration; Android hardware verification is pending.

- `H2B_IMPLEMENTATION_REPORT.md`: exact changes, validation and remaining limits.
- `HAPTIC_EVENT_TRACE.json`: actual focused-test observations; semantic attempts and physical-driver dispatches are separate.
- `HAPTIC_CONTROLS_MATRIX.csv`: exact ownership, cancellation, eligibility and verification level.
- `PROTECTED_FEATURES_AUDIT.md`: working-tree hashes and protected sections.
- `ANDROID_TEST_CHECKLIST.md`: practical device verification before any broader rollout.
- `source/H2B_INTEGRATION.patch`: H2B-only source diff against the entry working tree, including existing uncommitted work.
- The H1 haptic/Settings services and two H1 test files in `source/` are unchanged reference dependencies. Settings screen changes are part of the H2B patch.
- `screenshots/`: real Flutter host renders of production widgets using fixture data and original assets/fonts; no Android device or FPS claim.
- `test_results/`: final logs and clearly named preliminary runs. Consult `VALIDATION_SUMMARY.json` to identify the final run.
- `H2B_ENTRY_HASHES.json`: all 1,101 entry-file hashes, without source/user-data content.
- `MANIFEST_SHA256.json`: hashes for every packaged file except itself. The adjacent ZIP verification file records archive SHA-256, CRC and extraction verification.

No commit, push, deployment or H3 implementation was performed.
''', encoding='utf-8')
    links = [name for name in REQUIRED if name not in ('index.html', 'MANIFEST_SHA256.json')]
    links += ['SCREENSHOT_COMPARISONS.json', 'EVIDENCE_QA_SUMMARY.json', 'protected_source_comparison.json', 'H2B_ENTRY_HASHES.json']
    nav = ''.join(f'<li><a href="{html.escape(p)}">{html.escape(p)}</a></li>' for p in links)
    gallery = (EVIDENCE/'portable/evidence_index.html').read_text(encoding='utf-8')
    gallery = gallery.replace('<main>', '<main><nav><h2>Implementation and validation</h2><ul>'+nav+'</ul></nav>', 1)
    (REVIEW/'index.html').write_text(gallery, encoding='utf-8')
    manifests = {p.relative_to(REVIEW).as_posix(): digest(p) for p in sorted(REVIEW.rglob('*')) if p.is_file() and p.name != 'MANIFEST_SHA256.json'}
    (REVIEW/'MANIFEST_SHA256.json').write_text(json.dumps(manifests, indent=2), encoding='utf-8')
    check = validate(REVIEW)
    SHARE.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(ARCHIVE, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for path in sorted(REVIEW.rglob('*')):
            if path.is_file():
                archive.write(path, path.relative_to(REVIEW).as_posix())
    with zipfile.ZipFile(ARCHIVE) as archive:
        assert archive.testzip() is None
        assert len(archive.namelist()) == len(set(archive.namelist()))
        with tempfile.TemporaryDirectory(prefix='h2b_extract_') as extracted:
            archive.extractall(extracted)
            extracted_check = validate(Path(extracted))
            assert extracted_check == check
        entries = len(archive.namelist())
    result = {'archive': str(ARCHIVE), 'bytes': ARCHIVE.stat().st_size,
              'MiB': round(ARCHIVE.stat().st_size/(1024*1024), 3), 'sha256': digest(ARCHIVE),
              'entries': entries, 'crc': 'passed', 'extraction': 'passed',
              'required_files_and_offline_links': 'passed', 'file_hashes': 'passed', **check}
    assert result['bytes'] < 30*1024*1024
    (SHARE/'Balnadu_H2B_Haptic_Review_verification.json').write_text(json.dumps(result, indent=2), encoding='utf-8')
    print(json.dumps(result, indent=2))


if __name__ == '__main__':
    main()
