"""Create a self-contained, verified Home true-morph review below 30 MiB.

Only final evidence, four real Flutter GIFs, selected production screenshots,
source, reports and regression logs are packaged. Full raw capture sequences
remain locally available and are explicitly listed in the review report.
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
EVIDENCE = ROOT / '.codex-review/home_menu_true_morph'
PORTABLE = EVIDENCE / 'portable'
REVIEW = EVIDENCE / 'review'
SHARE = ROOT / '.codex-review/share'
ARCHIVE = SHARE / 'Balnadu_Home_Menu_True_Morph_Review.zip'
REPORT = ROOT / 'docs/HOME_MENU_TRUE_MORPH_REPORT.md'
REQUIRED = ['README_START_HERE.md', 'IMPLEMENTATION_REPORT.md',
            'ANIMATION_SPECIFICATIONS.md', 'ANDROID_TEST_CHECKLIST.md',
            'CHANGED_FILES.txt', 'VALIDATION_SUMMARY.json',
            'PROTECTED_FEATURES_AUDIT.md', 'protected_source_comparison.json',
            'ENTRY_WORKING_TREE_HASHES.json', 'BEFORE_CAPTURE_SOURCE_PROVENANCE.json',
            'AFTER_CAPTURE_SOURCE_PROVENANCE.json', 'VISUAL_COMPARISON_RESULTS.json',
            'VALIDATED_SOURCE_HASHES.json',
            'FULL_SUITE_SOURCE_HASHES.json', 'ANALYZER_CLEANUP_EQUIVALENCE.json',
            'ANALYZER_CLEANUP_RENDER_COMPARISON.json',
            'validation_inputs/home_utility_menu_route_before_analyzer_cleanup.dart',
            'validation_tools/check_analyzer_cleanup_equivalence.py',
            'source/HOME_MENU_TRUE_MORPH.patch', 'index.html', 'MANIFEST_SHA256.json']
LIMIT_BYTES = 30 * 1024 * 1024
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
        assert (root / name).is_file(), f'Missing required review file: {name}'
    expected_gifs = {f'{mode}_{direction}.gif' for mode in ['light', 'dark']
                     for direction in ['opening', 'closing']}
    assert {p.name for p in (root / 'animations').glob('*.gif')} == expected_gifs
    assert len(list((root / 'screenshots').glob('*.png'))) >= 16
    assert len(list((root / 'geometry').glob('*_trace.json'))) == 2
    assert any((root / 'test_results').glob('*.log'))
    cleanup = json.loads((root / 'ANALYZER_CLEANUP_EQUIVALENCE.json').read_text())
    assert cleanup['passed'] and cleanup['normalized_tokens_identical']
    assert digest(root / 'validation_inputs/home_utility_menu_route_before_analyzer_cleanup.dart') == cleanup['before_sha256']
    assert digest(root / 'source/lib/widgets/home_utility_menu_route.dart') == cleanup['after_sha256']
    full_inputs = json.loads((root / 'FULL_SUITE_SOURCE_HASHES.json').read_text())
    final_inputs = json.loads((root / 'VALIDATED_SOURCE_HASHES.json').read_text())
    assert full_inputs['files']['lib/widgets/home_utility_menu_route.dart'] == cleanup['before_sha256']
    assert final_inputs['files']['lib/widgets/home_utility_menu_route.dart'] == cleanup['after_sha256']
    assert all(final_inputs['files'][name] == expected for name, expected in full_inputs['files'].items()
               if name != 'lib/widgets/home_utility_menu_route.dart')
    rendered = json.loads((root / 'ANALYZER_CLEANUP_RENDER_COMPARISON.json').read_text())
    assert rendered['all_four_gif_bytes_identical']
    for name, expected in rendered['after_cleanup_gif_sha256'].items():
        assert digest(root / name) == expected

    class Links(HTMLParser):
        def handle_starttag(self, tag, attrs):
            for key, value in attrs:
                if key not in {'src', 'href', 'poster'} or not value:
                    continue
                parsed = urlsplit(value)
                assert not parsed.scheme and not parsed.netloc, f'External asset: {value}'
                if not parsed.path:
                    continue
                target = (self.page.parent / unquote(parsed.path)).resolve()
                assert target.is_relative_to(root.resolve()) and target.is_file(), f'Broken offline asset: {value}'
                self.checked += 1

    links = 0
    for page in root.rglob('*.html'):
        parser = Links(); parser.page = page; parser.checked = 0
        parser.feed(page.read_text(encoding='utf-8')); links += parser.checked
    manifest = json.loads((root / 'MANIFEST_SHA256.json').read_text())
    actual_files = {p.relative_to(root).as_posix() for p in root.rglob('*')
                    if p.is_file() and p.name != 'MANIFEST_SHA256.json'}
    assert actual_files == set(manifest), 'Incomplete/stale file manifest'
    for name, expected in manifest.items():
        assert digest(root / name) == expected, f'Packaged SHA-256 mismatch: {name}'
    for path in root.rglob('*'):
        if path.is_file():
            assert path.name not in BLOCKED_NAMES and path.suffix.lower() not in BLOCKED_SUFFIXES
            assert not path.is_symlink(), 'Nonportable symlink'
    return {'hashed_files': len(manifest), 'checked_offline_links': links,
            'gif_animations': 4,
            'png_screenshots': len(list((root / 'screenshots').glob('*.png'))),
            'png_comparisons': len(list((root / 'comparisons').glob('*.png')))}


def main():
    REVIEW.mkdir(parents=True, exist_ok=True)
    baseline = json.loads((EVIDENCE / 'entry_manifest.json').read_text())
    protection = json.loads((REVIEW / 'protected_source_comparison.json').read_text())
    validation = json.loads((EVIDENCE / 'validation_results.json').read_text())
    visual = json.loads((EVIDENCE / 'VISUAL_COMPARISON_RESULTS.json').read_text())
    assert protection['passed'] is True
    assert validation.get('software_validation_passed') is True
    assert visual['all_bidirectional_geometry_paths_passed'] is True
    handoffs = visual['compact_endpoint_pixel_handoffs']
    assert len(handoffs) == 4 and all(
        row['actual_overlay_compact_endpoint_captured'] and row['identical']
        for row in handoffs
    ), 'Every opening/closing compact endpoint must match the real trigger pixels'
    assert all(row['menu_bounds_identical'] for row in visual['resting_geometry'])
    assert all(row['identical'] for row in visual['crop_comparisons']
               if row['area'] in {'floating_home_navigation', 'desktop_rail'})
    assert 'PENDING_FINAL' not in REPORT.read_text() and 'VALIDATION_RESULT_PENDING' not in REPORT.read_text()

    current = subprocess.check_output(['git', 'ls-files', '-z', '--cached', '--others', '--exclude-standard'], cwd=ROOT).decode().split('\0')
    current = sorted({n for n in current if n and (ROOT / n).is_file()})
    changed = sorted(n for n, entry in baseline['files'].items()
                     if not (ROOT / n).is_file() or digest(ROOT / n) != entry['sha256'])
    created = sorted(n for n in current if n not in baseline['files'])
    assert changed == sorted(protection['changed_existing_files']), 'Change list drifted after protection audit'
    assert created == sorted(protection['new_project_files']), 'New file list drifted after protection audit'
    for row in protection['files']:
        assert digest(ROOT / row['file']) == row['current_sha256'], row['file']
    for name, expected in protection['new_file_hashes'].items():
        assert digest(ROOT / name) == expected, name

    shutil.copy2(REPORT, REVIEW / 'IMPLEMENTATION_REPORT.md')
    for folder in ['screenshots', 'comparisons', 'animations', 'geometry']:
        shutil.copytree(PORTABLE / folder, REVIEW / folder, dirs_exist_ok=True)
    for name in ['BEFORE_CAPTURE_SOURCE_PROVENANCE.json', 'AFTER_CAPTURE_SOURCE_PROVENANCE.json',
                 'VISUAL_COMPARISON_RESULTS.json', 'VALIDATED_SOURCE_HASHES.json',
                 'FULL_SUITE_SOURCE_HASHES.json', 'ANALYZER_CLEANUP_EQUIVALENCE.json']:
        copy_text(EVIDENCE / name, REVIEW / name)
    copy_text(EVIDENCE / 'ANALYZER_CLEANUP_RENDER_COMPARISON.json',
              REVIEW / 'ANALYZER_CLEANUP_RENDER_COMPARISON.json')
    (REVIEW / 'ENTRY_WORKING_TREE_HASHES.json').write_text(json.dumps(baseline, indent=2), encoding='utf-8')
    validation.update({'packaged_utc': datetime.now(timezone.utc).isoformat(),
                       'comparison_baseline': 'Actual saved task-entry tree, including all prior uncommitted work.',
                       'baseline_head': baseline['head'], 'changed_existing_files': changed,
                       'new_project_files': created, 'maximum_archive_bytes': LIMIT_BYTES})
    (REVIEW / 'VALIDATION_SUMMARY.json').write_text(json.dumps(validation, indent=2), encoding='utf-8')
    source = REVIEW / 'source'; source.mkdir(exist_ok=True)
    frozen_helper = REVIEW / 'validation_inputs/home_utility_menu_route_before_analyzer_cleanup.dart'
    frozen_helper.parent.mkdir(exist_ok=True)
    shutil.copy2(EVIDENCE / 'full_suite_helper_before_analyzer_cleanup.dart', frozen_helper)
    copy_text(EVIDENCE / 'check_analyzer_cleanup_equivalence.py',
              REVIEW / 'validation_tools/check_analyzer_cleanup_equivalence.py')
    patch = []
    for name in changed + created:
        before = EVIDENCE / 'baseline' / name
        old = before.read_text(encoding='utf-8') if before.is_file() else ''
        new = (ROOT / name).read_text(encoding='utf-8')
        patch.extend(difflib.unified_diff(old.splitlines(True), new.splitlines(True),
                     fromfile='a/' + name if before.is_file() else '/dev/null', tofile='b/' + name))
        target = source / name; target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT / name, target)
    (source / 'HOME_MENU_TRUE_MORPH.patch').write_text(''.join(patch), encoding='utf-8')
    (REVIEW / 'CHANGED_FILES.txt').write_text('\n'.join([
        'EXISTING FILES MODIFIED FROM TASK ENTRY', *changed, '', 'NEW TASK FILES', *created,
        '', f'Other entry files byte-identical: {protection["identical_file_count"]}',
        'All earlier uncommitted work retained. No commit, push, installation or deployment.']) + '\n')
    logs = REVIEW / 'test_results'; logs.mkdir(exist_ok=True)
    for path in sorted(EVIDENCE.glob('*')):
        if path.is_file() and (path.suffix == '.log' or path.name.endswith('_result.json')):
            # Record final runs only; abandoned attempts are not presented as final validation.
            if '_final' in path.stem and 'attempt' not in path.name and 'interrupted' not in path.name:
                copy_text(path, logs / path.name)
    (REVIEW / 'README_START_HERE.md').write_text('''# Balnadu Home menu true morph

Extract the ZIP and open `index.html`. All evidence and report links work offline.

Opening and closing share one reversible progress and the same rectangle, radius
and glass interpolation. Four GIFs show real production Flutter renders in light
and dark. Geometry traces measure the live surface RenderBox at 16 ms intervals;
the path audit compares both directions against the same trigger-to-menu equation.

Before images are original production Flutter renders from the prior approved
capture, reused only after 147 library files and all four deterministic fixture,
font and setup helper files match task-entry SHA-256 hashes. No recreated UI.

PNG comparisons use original raster pixels. GIFs are 192-color presentation with
10 ms timestamp resolution and a 700 ms final hold. Selected stage thumbnails are
half size; resting comparison PNGs and geometry traces preserve their full data.
Full raw 390×844 capture sequences remain in the local evidence directory and
are excluded from this compact review archive. No synthetic intermediate frame.

Read IMPLEMENTATION_REPORT.md for scope, exact physics, regressions and limits.
Read PROTECTED_FEATURES_AUDIT.md for source preservation. Android hardware/FPS
verification is pending if no device was connected; no such claim is inferred
from desktop widget renders. No APK, credentials, signing keys or user data.
''', encoding='utf-8')
    figures = []
    for mode in ['light', 'dark']:
        figures.append('<h2>' + mode.title() + ' · real bidirectional Flutter morph</h2>')
        for direction in ['opening', 'closing']:
            name = f'{mode}_{direction}.gif'
            figures.append(f'<figure><img src="animations/{name}" alt="{mode} {direction}"><figcaption>{direction.title()} · actual Flutter · original clock</figcaption></figure>')
        figures.append(f'<p><a href="geometry/{mode}_trace.json">{mode.title()} measured geometry trace</a></p>')
    figures.append('<h2>Measured stages and resting comparisons</h2>')
    for path in sorted((REVIEW / 'comparisons').glob('*.png')):
        name = path.name
        figures.append(f'<details><summary>{html.escape(path.stem.replace("_", " "))}</summary><img loading="lazy" src="comparisons/{name}" alt="{html.escape(path.stem)}"></details>')
    links = [n for n in REQUIRED if n not in {'index.html', 'MANIFEST_SHA256.json'}]
    navigation = '<nav><ul>' + ''.join(f'<li><a href="{n}">{html.escape(n)}</a></li>' for n in links) + '</ul></nav>'
    page = '<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Balnadu Home menu true morph</title><style>body{font:16px system-ui;max-width:1080px;padding:24px;margin:auto;background:#f7f4ef;color:#30282b}img{max-width:100%;height:auto}figure{display:inline-block;max-width:390px;vertical-align:top;margin:12px}details{margin:16px 0}a{color:#792f45}figcaption{font-size:14px}</style><body><h1>Button → menu → same button</h1><p>One reversible spring, one geometry path. Real Flutter evidence; no recreated interface.</p>' + navigation + ''.join(figures) + '</body></html>'
    (REVIEW / 'index.html').write_text(page, encoding='utf-8')
    hashes = {p.relative_to(REVIEW).as_posix(): digest(p) for p in sorted(REVIEW.rglob('*')) if p.is_file() and p.name != 'MANIFEST_SHA256.json'}
    (REVIEW / 'MANIFEST_SHA256.json').write_text(json.dumps(hashes, indent=2))
    check = verify(REVIEW)
    SHARE.mkdir(exist_ok=True)
    with zipfile.ZipFile(ARCHIVE, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for path in sorted(REVIEW.rglob('*')):
            if path.is_file():
                archive.write(path, path.relative_to(REVIEW).as_posix())
    assert ARCHIVE.stat().st_size < LIMIT_BYTES, 'Review archive exceeds strict 30 MiB limit'
    with zipfile.ZipFile(ARCHIVE) as archive:
        assert archive.testzip() is None
        names = archive.namelist(); assert len(names) == len(set(names))
        for name in names:
            assert not Path(name).is_absolute() and '..' not in Path(name).parts
        with tempfile.TemporaryDirectory(prefix='balnadu_true_morph_extract_') as extracted:
            archive.extractall(extracted)
            assert verify(Path(extracted)) == check
    result = {'archive': str(ARCHIVE), 'bytes': ARCHIVE.stat().st_size,
              'MiB': round(ARCHIVE.stat().st_size / 1024 / 1024, 3),
              'sha256': digest(ARCHIVE), 'entries': len(names),
              'under_30_MiB': True, 'crc': 'passed', 'extraction': 'passed',
              'offline_assets': 'passed', 'per_file_sha256': 'passed', **check}
    (SHARE / 'Balnadu_Home_Menu_True_Morph_Review_verification.json').write_text(json.dumps(result, indent=2))
    print(json.dumps(result, indent=2))


if __name__ == '__main__':
    main()
