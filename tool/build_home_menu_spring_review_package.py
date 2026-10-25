"""Build and independently verify the offline Home utility-menu review archive.

Run after final validation_results.json, report and actual Flutter evidence exist.
No tests, builds, Git mutations, APKs or private device data are included here.
"""
from __future__ import annotations

from datetime import datetime, timezone
import difflib
import hashlib
import html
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
EVIDENCE = ROOT / '.codex-review/home_menu_spring'
PORTABLE = EVIDENCE / 'portable'
REVIEW = EVIDENCE / 'review'
SHARE = ROOT / '.codex-review/share'
ARCHIVE = SHARE / 'Balnadu_Home_Menu_Spring_Review.zip'
REQUIRED = [
    'README_START_HERE.md', 'IMPLEMENTATION_REPORT.md',
    'ANIMATION_SPECIFICATIONS.md', 'CHANGED_FILES.txt',
    'VALIDATION_SUMMARY.json', 'PROTECTED_FEATURES_AUDIT.md',
    'ANDROID_TEST_CHECKLIST.md', 'protected_source_comparison.json',
    'ENTRY_WORKING_TREE_HASHES.json', 'source/HOME_MENU_SPRING.patch',
    'index.html', 'MANIFEST_SHA256.json',
]
BLOCKED_NAMES = {'.env', 'google-services.json', 'GoogleService-Info.plist', 'key.properties'}
BLOCKED_SUFFIXES = {'.apk', '.aab', '.jks', '.keystore', '.pem', '.p12', '.pfx'}


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def sanitize(text: str) -> str:
    text = text.replace(str(ROOT), '<project>').replace(ROOT.as_posix(), '<project>')
    text = re.sub(r'C:[/\\]Users[/\\][^\r\n]*?[/\\]flutter-sdk', '<flutter-sdk>', text)
    return re.sub(r'C:[/\\]Users[/\\][^/\\\s]+', '<user>', text)


def copy_text(source: Path, destination: Path) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(sanitize(source.read_text(encoding='utf-8-sig', errors='replace')), encoding='utf-8')


def verify(root: Path) -> dict:
    for name in REQUIRED:
        assert (root / name).is_file(), f'Missing required file: {name}'
    for name, suffix in [('screenshots', '.png'), ('animations', '.gif')]:
        assert list((root / name).rglob('*' + suffix)), f'No {name}'
    assert any(path.is_file() for path in (root / 'test_results').rglob('*')), 'No test results'

    class Links(HTMLParser):
        def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
            for key, value in attrs:
                if key not in {'src', 'href', 'poster'} or not value:
                    continue
                parsed = urlsplit(value)
                assert not parsed.scheme and not parsed.netloc, f'External/nonportable asset: {value}'
                if not parsed.path:
                    continue
                target = (self.page.parent / unquote(parsed.path)).resolve()
                assert target.is_relative_to(root.resolve()) and target.is_file(), f'Broken offline link: {value}'
                self.checked += 1

    links = 0
    pages = 0
    for page in root.rglob('*.html'):
        parser = Links()
        parser.page = page
        parser.checked = 0
        parser.feed(page.read_text(encoding='utf-8'))
        links += parser.checked
        pages += 1
    manifest = json.loads((root / 'MANIFEST_SHA256.json').read_text(encoding='utf-8'))
    actual_files = {path.relative_to(root).as_posix() for path in root.rglob('*') if path.is_file() and path.name != 'MANIFEST_SHA256.json'}
    assert actual_files == set(manifest), 'Hash manifest is incomplete or contains stale files.'
    for name, expected in manifest.items():
        assert digest(root / name) == expected, f'Hash mismatch: {name}'
    for path in root.rglob('*'):
        if path.is_file():
            assert path.name not in BLOCKED_NAMES, f'Forbidden file: {path}'
            assert path.suffix.lower() not in BLOCKED_SUFFIXES, f'Forbidden binary: {path}'
            assert not path.is_symlink(), f'Symlink is not portable: {path}'
    return {
        'required_files': len(REQUIRED), 'hashed_files': len(manifest),
        'offline_html_pages': pages, 'checked_offline_links': links,
        'png_frames': len(list((root / 'screenshots').rglob('*.png'))),
        'gif_animations': len(list((root / 'animations').rglob('*.gif'))),
    }


def main() -> None:
    REVIEW.mkdir(parents=True, exist_ok=True)
    baseline = json.loads((EVIDENCE / 'pre_menu_manifest.json').read_text(encoding='utf-8'))
    protection = json.loads((REVIEW / 'protected_source_comparison.json').read_text(encoding='utf-8'))
    assert protection['passed'] is True, 'Protected-source audit must pass first.'
    validation = json.loads((EVIDENCE / 'validation_results.json').read_text(encoding='utf-8'))
    assert validation.get('software_validation_passed') is True, 'Final software validation must be explicitly marked passed.'
    report = ROOT / 'docs/HOME_MENU_SPRING_IMPLEMENTATION_REPORT.md'
    report_text = report.read_text(encoding='utf-8')
    assert 'PENDING_FINAL' not in report_text and 'VALIDATION_RESULT_PENDING' not in report_text, 'Complete the report before packaging.'
    shutil.copy2(report, REVIEW / 'IMPLEMENTATION_REPORT.md')
    for name in ['ANIMATION_SPECIFICATIONS.md', 'ANDROID_TEST_CHECKLIST.md']:
        assert (REVIEW / name).is_file(), name

    current = subprocess.check_output(['git', 'ls-files', '-z', '--cached', '--others', '--exclude-standard'], cwd=ROOT).decode().split('\0')
    current = sorted({name for name in current if name and (ROOT / name).is_file()})
    changed = [name for name, entry in baseline['files'].items() if not (ROOT / name).is_file() or digest(ROOT / name) != entry['sha256']]
    created = [name for name in current if name not in baseline['files']]
    assert changed == protection['changed_existing_files'], 'Source changed after protection audit.'
    assert created == protection['new_project_files'], 'New files changed after protection audit.'
    for row in protection['files']:
        path = ROOT / row['file']
        assert path.is_file() and digest(path) == row['current_sha256'], f'Entry source changed after audit: {path}'
    for name, expected in protection['new_file_hashes'].items():
        assert digest(ROOT / name) == expected, f'New task source changed after audit: {name}'
    validation.update({
        'packaged_utc': datetime.now(timezone.utc).isoformat(),
        'comparison_baseline': 'Actual task-entry working tree, including prior uncommitted work; not Git HEAD.',
        'baseline_head': baseline['head'], 'baseline_captured_utc': baseline['captured_utc'],
        'baseline_file_count': len(baseline['files']),
        'baseline_unchanged_file_count': protection['identical_file_count'],
        'changed_existing_files': changed, 'new_project_files': created,
    })
    (REVIEW / 'VALIDATION_SUMMARY.json').write_text(json.dumps(validation, ensure_ascii=False, indent=2), encoding='utf-8')
    (REVIEW / 'ENTRY_WORKING_TREE_HASHES.json').write_text(json.dumps(baseline, ensure_ascii=False, indent=2), encoding='utf-8')
    source = REVIEW / 'source'
    source.mkdir(exist_ok=True)
    patch = []
    for name in changed + created:
        before_path = EVIDENCE / 'baseline' / name
        before = before_path.read_text(encoding='utf-8') if before_path.is_file() else ''
        after = (ROOT / name).read_text(encoding='utf-8')
        patch.extend(difflib.unified_diff(before.splitlines(True), after.splitlines(True), fromfile='a/' + name if before_path.is_file() else '/dev/null', tofile='b/' + name))
        destination = source / name
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT / name, destination)
    (source / 'HOME_MENU_SPRING.patch').write_text(''.join(patch), encoding='utf-8')
    for directory in ['screenshots', 'animations', 'comparisons']:
        origin = PORTABLE / directory if (PORTABLE / directory).is_dir() else EVIDENCE / directory
        assert origin.is_dir(), f'Missing actual evidence: {directory}'
        shutil.copytree(origin, REVIEW / directory, dirs_exist_ok=True)
    for folder in [EVIDENCE, PORTABLE]:
        for path in sorted(folder.glob('*.json')):
            if path.name not in {'pre_menu_manifest.json', 'validation_results.json'}:
                copy_text(path, REVIEW / path.name)
        for path in sorted(folder.glob('VISUAL*.md')):
            copy_text(path, REVIEW / path.name)
    results = REVIEW / 'test_results'
    results.mkdir(exist_ok=True)
    for folder in [EVIDENCE, EVIDENCE / 'logs', EVIDENCE / 'test_results']:
        if folder.is_dir():
            for path in sorted(folder.iterdir()):
                if path.is_file() and (path.suffix == '.log' or path.name.endswith('_result.json')):
                    copy_text(path, results / path.name)
    (REVIEW / 'CHANGED_FILES.txt').write_text('\n'.join([
        'EXISTING FILES MODIFIED (task-entry working-tree comparison)', *changed,
        '', 'NEW TASK FILES', *created,
        '', f'All other {protection["identical_file_count"]:,} captured entry files remain byte-identical.',
        'Earlier uncommitted Steps 1-4 and H1/H2A/H2B work is preserved.',
        '', 'GENERATED REVIEW OUTPUT (GIT-IGNORED)',
        '.codex-review/home_menu_spring/: captures, logs, audit and portable review',
        '.codex-review/share/Balnadu_Home_Menu_Spring_Review.zip',
        '.codex-review/share/Balnadu_Home_Menu_Spring_Review_verification.json',
    ]) + '\n', encoding='utf-8')
    (REVIEW / 'README_START_HERE.md').write_text('''# Balnadu Home utility-menu spring review

Extract this archive, then open `index.html`. All screenshots and GIFs work offline.

This task changes only the opening/closing transition of the existing Home utility
menu. The floating Home navigation bar, desktop navigation rail, Profile, existing
button springs and H1/H2A/H2B haptic behavior are protected. H3 remains unimplemented.

- `IMPLEMENTATION_REPORT.md`: exact scope, behavior, validation and limitations.
- `ANIMATION_SPECIFICATIONS.md`: native route/physics parameters and interruption policy.
- `PROTECTED_FEATURES_AUDIT.md`: working-tree hashes and protected Home sections.
- `VALIDATION_SUMMARY.json` and `test_results/`: actual final validation records.
- `screenshots/` and `animations/`: actual production Flutter widget frames, not mockups.
- `ANDROID_TEST_CHECKLIST.md`: remaining physical-device and performance checks.
- `source/HOME_MENU_SPRING.patch`: task-only changes against the saved entry tree.
- `ENTRY_WORKING_TREE_HASHES.json`: complete entry hashes, preserving earlier work.
- `MANIFEST_SHA256.json`: every packaged file hash except this manifest itself.

The adjacent ZIP verification JSON records archive bytes/SHA-256, CRC, extraction,
offline-link and extracted-file hash verification. A widget capture does not prove
physical Android performance; no measured FPS is claimed without device profiling.

No APKs, secrets, signing keys, private user data, commit, push or deployment are included.
''', encoding='utf-8')
    links = [name for name in REQUIRED if name not in {'index.html', 'MANIFEST_SHA256.json'}]
    links += sorted(path.name for path in REVIEW.glob('*.json') if path.name not in links and path.name != 'MANIFEST_SHA256.json')
    navigation = '<nav><h2>Implementation and validation</h2><ul>' + ''.join(f'<li><a href="{html.escape(name)}">{html.escape(name)}</a></li>' for name in links) + '</ul></nav>'
    visual_index = PORTABLE / 'evidence_index.html'
    if visual_index.is_file():
        page = visual_index.read_text(encoding='utf-8')
        if '<main>' in page:
            page = page.replace('<main>', '<main>' + navigation, 1)
        else:
            page = page.replace('<body>', '<body>' + navigation, 1)
    else:
        gallery = []
        for folder, suffix in [('animations', '.gif'), ('screenshots', '.png')]:
            gallery.append('<h2>' + folder.title() + '</h2>')
            for path in sorted((REVIEW / folder).rglob('*' + suffix)):
                relative = path.relative_to(REVIEW).as_posix()
                gallery.append(f'<figure><img loading="lazy" src="{html.escape(relative)}" alt="{html.escape(path.stem)}"><figcaption>{html.escape(path.name)}</figcaption></figure>')
        page = '<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Balnadu Home menu spring review</title><style>body{font:16px system-ui;max-width:1100px;margin:auto;padding:24px;background:#f7f4ef;color:#30282b}img{max-width:100%;height:auto}figure{display:inline-block;vertical-align:top;max-width:380px;margin:12px}a{color:#792f45}</style><body><main><h1>Balnadu Home utility-menu spring</h1>' + navigation + ''.join(gallery) + '</main></body></html>'
    (REVIEW / 'index.html').write_text(page, encoding='utf-8')
    hashes = {path.relative_to(REVIEW).as_posix(): digest(path) for path in sorted(REVIEW.rglob('*')) if path.is_file() and path.name != 'MANIFEST_SHA256.json'}
    (REVIEW / 'MANIFEST_SHA256.json').write_text(json.dumps(hashes, indent=2), encoding='utf-8')
    check = verify(REVIEW)
    SHARE.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(ARCHIVE, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for path in sorted(REVIEW.rglob('*')):
            if path.is_file():
                archive.write(path, path.relative_to(REVIEW).as_posix())
    with zipfile.ZipFile(ARCHIVE) as archive:
        assert archive.testzip() is None, 'Archive CRC failed.'
        names = archive.namelist()
        assert len(names) == len(set(names)), 'Duplicate archive paths.'
        for name in names:
            assert not Path(name).is_absolute() and '..' not in Path(name).parts, 'Unsafe extraction path.'
        with tempfile.TemporaryDirectory(prefix='balnadu_home_menu_extract_') as extracted:
            archive.extractall(extracted)
            assert verify(Path(extracted)) == check, 'Extracted review validation mismatch.'
    result = {
        'archive': str(ARCHIVE), 'bytes': ARCHIVE.stat().st_size,
        'MiB': round(ARCHIVE.stat().st_size / 1024 / 1024, 3),
        'sha256': digest(ARCHIVE), 'entries': len(names),
        'crc': 'passed', 'extraction': 'passed',
        'offline_assets': 'passed', 'per_file_sha256': 'passed', **check,
    }
    (SHARE / 'Balnadu_Home_Menu_Spring_Review_verification.json').write_text(json.dumps(result, indent=2), encoding='utf-8')
    print(json.dumps(result, indent=2))


if __name__ == '__main__':
    main()
