"""Audit only the utility-menu transition against the saved entry working tree.

This deliberately compares against the task snapshot, not Git HEAD, so earlier
uncommitted spring and haptic work must remain intact.
"""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import re
import subprocess


ROOT = Path(__file__).resolve().parents[1]
EVIDENCE = ROOT / '.codex-review/home_menu_spring'
BASELINE = EVIDENCE / 'baseline'
HOME = 'lib/screens/home_screen.dart'
DEFAULT_ROUTE = 'lib/widgets/home_utility_menu_route.dart'
NEW_SUPPORT = {
    'docs/HOME_MENU_SPRING_IMPLEMENTATION_REPORT.md',
    'tool/audit_home_menu_protection.py',
    'tool/build_home_menu_spring_review_package.py',
    'tool/home_menu_spring_review_test.dart',
    'tool/package_home_menu_spring_evidence.py',
    'test/home_menu_spring_test.dart',
    'test/home_utility_menu_spring_test.dart',
    'test/home_utility_menu_route_test.dart',
}


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def source(path: Path) -> str:
    return path.read_text(encoding='utf-8')


def dart_tokens(text: str) -> list[str]:
    """Whitespace-insensitive Dart comparison, retaining exact string contents."""
    pattern = r"'(?:\\.|[^'\\])*'|\"(?:\\.|[^\"\\])*\"|[A-Za-z_$][\w$]*|\d+(?:\.\d+)?|[^\s]"
    return re.findall(pattern, text)


def call(text: str, marker: str, start: int = 0) -> str:
    first = text.index(marker, start)
    opening = text.index('(', first)
    depth = 0
    quote = None
    escaped = False
    for index in range(opening, len(text)):
        char = text[index]
        if quote:
            if escaped:
                escaped = False
            elif char == '\\':
                escaped = True
            elif char == quote:
                quote = None
            continue
        if char in "'\"":
            quote = char
        elif char == '(':
            depth += 1
        elif char == ')':
            depth -= 1
            if depth == 0:
                return text[first:index + 1]
    raise ValueError(f'Unbalanced Dart call: {marker}')


def action_switch(text: str) -> str:
    first = text.index('  switch (action) {')
    opening = text.index('{', first)
    depth = 0
    for index in range(opening, len(text)):
        if text[index] == '{':
            depth += 1
        elif text[index] == '}':
            depth -= 1
            if depth == 0:
                return text[first:index + 1]
    raise ValueError('Unbalanced menu action switch')


def original_callbacks(text: str) -> str:
    """Permit only the isCurrent-guarded equivalent of the two pop callbacks."""
    return text.replace(
        'onPressed: () => _dismissHomeMenu(context),',
        'onPressed: () => Navigator.of(context).pop(),',
    ).replace(
        'onTap: () => _dismissHomeMenu(context, action),',
        'onTap: () => Navigator.of(context).pop(action),',
    )


def section_comparison(label: str, before: str, after: str, tokens: bool = False) -> dict:
    if tokens:
        old = json.dumps(dart_tokens(before), ensure_ascii=False).encode()
        new = json.dumps(dart_tokens(after), ensure_ascii=False).encode()
    else:
        old = before.encode()
        new = after.encode()
    return {
        'feature': label,
        'normalization': 'Dart tokens; string contents retained' if tokens else 'UTF-8 decoded; CRLF normalized to LF',
        'baseline_sha256': sha(old), 'current_sha256': sha(new),
        'identical': old == new,
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--route-path', default=DEFAULT_ROUTE)
    args = parser.parse_args()
    route_rel = Path(args.route_path).as_posix()
    if not route_rel.startswith('lib/widgets/') or not route_rel.endswith('.dart'):
        raise SystemExit('The dedicated route must be an explicit lib/widgets Dart file.')
    manifest = json.loads((EVIDENCE / 'pre_menu_manifest.json').read_text())
    rows = []
    for name, expected in manifest['files'].items():
        path = ROOT / name
        actual = sha(path.read_bytes()) if path.is_file() else None
        rows.append({
            'file': name, 'baseline_sha256': expected['sha256'],
            'current_sha256': actual,
            'status': 'identical' if actual == expected['sha256'] else 'changed' if actual else 'missing',
            'approved_menu_update': name == HOME,
        })
    changed = [row['file'] for row in rows if row['status'] == 'changed']
    missing = [row['file'] for row in rows if row['status'] == 'missing']
    unexpected = [row['file'] for row in rows if row['status'] != 'identical' and row['file'] != HOME]
    current = subprocess.check_output(
        ['git', 'ls-files', '-z', '--cached', '--others', '--exclude-standard'], cwd=ROOT,
    ).decode().split('\0')
    added = sorted(name for name in set(current) if name and name not in manifest['files'] and (ROOT / name).is_file())
    unexpected_added = [name for name in added if name not in NEW_SUPPORT | {route_rel}]
    prior = source(BASELINE / HOME)
    after = source(ROOT / HOME)
    # A single menu-specific route import is the only permitted change before
    # the menu declarations. This covers Home/nav/rail/story actions verbatim.
    route_import = "import '../widgets/" + Path(route_rel).name + "';\n"
    old_prefix = prior.split('enum _HomeMenuAction')[0]
    new_prefix = after.split('enum _HomeMenuAction')[0].replace(route_import, '')
    old_switch = action_switch(prior)
    new_switch = action_switch(after)
    sections = [
        section_comparison('All Home screen/controller/nav/rail/story code before utility-menu declarations', old_prefix, new_prefix),
        section_comparison('Existing menu rows/language control; only current-route guard on pop callbacks allowed', prior[prior.index('class _MenuEntry'):], original_callbacks(after[after.index('class _MenuEntry'):])),
        section_comparison('Original awaited-result navigation destinations and callbacks', old_switch, new_switch),
        section_comparison('Original menu GlassSurface material/labels/icons/spacing; only close pop guard allowed', call(prior, 'GlassSurface.overlay', prior.index('enum _HomeMenuAction')), original_callbacks(call(after, 'GlassSurface.overlay', after.index('enum _HomeMenuAction'))), tokens=True),
    ]
    files_by_name = {row['file']: row for row in rows}
    groups = {
        'Entire Profile and profile switcher': ['lib/screens/profile_tab.dart', 'lib/widgets/profile_switcher_sheet.dart'],
        'Floating Home navigation and desktop navigation implementation': ['lib/widgets/glass_nav_cluster.dart'],
        'All existing press springs and Motion Lab': ['lib/widgets/spring_press_feedback.dart', 'lib/dev/motion_lab/lab_spring.dart', 'lib/dev/motion_lab/motion_lab.dart'],
        'Search/Settings/About and approved H2B integrations': ['lib/screens/search_tab.dart', 'lib/screens/settings_screen.dart', 'lib/screens/about_page.dart', 'lib/data/haptic_settings_translations.dart', 'lib/utils/request_accepted_haptic.dart'],
        'H1 haptic preference/service and registration': ['lib/services/balnadu_haptic_service.dart', 'lib/services/settings_service.dart', 'lib/main.dart'],
        'Page Curl and Vertical Flow': ['lib/widgets/page_flip_view.dart', 'lib/widgets/manuscript_page_view.dart'],
        'Compact page wheel and its direct haptics': ['lib/widgets/reader_page_wheel.dart'],
        'Reader engines, magnifier, zoom/pan, narration and progress': ['lib/screens/story_detail_screen.dart', 'lib/screens/story_reader_screen.dart', 'lib/screens/comic_reader_screen.dart', 'lib/widgets/comic_text_magnifier.dart', 'lib/widgets/comic_panel_view.dart', 'lib/services/progress_service.dart', 'lib/services/narration_configuration.dart'],
        'Authentication, parent security, cloud and backup': ['lib/services/auth_service.dart', 'lib/services/parent_service.dart', 'lib/services/cloud_sync_service.dart', 'lib/services/backup_service.dart'],
        'Shared glass materials, theme palettes, language and content': ['lib/widgets/glass.dart', 'lib/theme/app_theme.dart', 'lib/services/language_service.dart', 'lib/data/sample_stories.dart', 'lib/data/help_faq_translations.dart'],
    }
    protected = [{
        'feature': label,
        'all_byte_identical': all(name in files_by_name and files_by_name[name]['status'] == 'identical' for name in paths),
        'files': [files_by_name.get(name, {'file': name, 'status': 'not_in_baseline'}) for name in paths],
    } for label, paths in groups.items()]
    haptic_pattern = r'\b(?:requestAccepted\w*Haptic|HapticFeedback\.\w+|(?:Balnadu)?HapticService\.\w+|vibrate)\s*\('
    old_haptics = re.findall(haptic_pattern, prior)
    new_haptics = re.findall(haptic_pattern, after)
    route = ROOT / route_rel
    route_text = source(route) if route.is_file() else ''
    new_route_haptics = re.findall(haptic_pattern, route_text)
    all_lib_changes = [name for name in changed + added if name.startswith('lib/')]
    result = {
        'audited_utc': datetime.now(timezone.utc).isoformat(),
        'baseline_captured_utc': manifest['captured_utc'],
        'baseline_head': manifest['head'],
        'comparison_baseline': 'Actual entry working tree including all completed, uncommitted H2B and earlier work.',
        'baseline_file_count': len(rows),
        'identical_file_count': sum(row['status'] == 'identical' for row in rows),
        'changed_existing_files': changed, 'new_project_files': added,
        'new_file_hashes': {name: sha((ROOT / name).read_bytes()) for name in added},
        'missing_files': missing, 'unexpected_changes': unexpected,
        'unexpected_new_files': unexpected_added,
        'production_changes': all_lib_changes,
        'protected_sections': sections, 'protected_groups': protected,
        'haptic_calls': {'baseline_home': old_haptics, 'current_home': new_haptics, 'new_route': new_route_haptics, 'unchanged': old_haptics == new_haptics and not new_route_haptics},
        'files': rows,
        'limitations': [
            'Byte equality protects source; it does not prove pixel equality or hardware performance.',
            'Menu-only route lifecycle, focus, interruption and gesture correctness are validated separately by focused tests.',
            'No measured Android FPS or physical haptic claim follows from this audit.',
        ],
    }
    result['passed'] = (
        changed == [HOME] and not missing and not unexpected and not unexpected_added
        and route.is_file() and all(row['identical'] for row in sections)
        and all(row['all_byte_identical'] for row in protected)
        and result['haptic_calls']['unchanged']
        and set(all_lib_changes) == {HOME, route_rel}
    )
    output = EVIDENCE / 'review'
    output.mkdir(parents=True, exist_ok=True)
    (output / 'protected_source_comparison.json').write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding='utf-8')
    table = ['| Protected source | Exact entry bytes preserved? |', '| --- | --- |']
    table.extend(f'| {row["feature"]} | {row["all_byte_identical"]} |' for row in protected)
    table += ['', '| Shared Home source section | Identical? |', '| --- | --- |']
    table.extend(f'| {row["feature"]} | {row["identical"]} |' for row in sections)
    document = f'''# Home utility-menu protected features audit

Comparison uses the actual entry working tree captured at `{manifest['captured_utc']}`,
including prior uncommitted work. Git HEAD `{manifest['head']}` is context only.

All {len(rows):,} baseline files were rehashed: {result['identical_file_count']:,} remain
byte-identical; {len(changed)} changed, {len(missing)} missing, {len(unexpected)} unexpected.
Only the Home utility-menu route call and dedicated `{route_rel}` may change production behavior.
The Home content, controller, floating navigation/desktop rail, trigger spring, story
actions, original menu material/contents and menu action destination code are checked
as preserved source sections. The entire remaining production library is hashed.

''' + '\n'.join(table) + f'''

Existing Home haptic calls are unchanged: `{result['haptic_calls']['unchanged']}`.
The dedicated menu route adds {len(new_route_haptics)} haptic calls. H3 remains unimplemented.
The shared glass, theme, press springs, page wheel and H1/H2A/H2B services are unchanged.
No new package, Android channel, persistent preference, auth, backup or cloud behavior is required.

This is a source-integrity audit. Refer separately to visual pixel comparisons,
focus/gesture/route widget tests, analyzer/build logs and the Android checklist.
No physical-device or FPS claim is made from these hashes.

Audit passed: **{result['passed']}**. Full per-file and section hashes are in
`protected_source_comparison.json`.
'''
    (output / 'PROTECTED_FEATURES_AUDIT.md').write_text(document, encoding='utf-8')
    print(json.dumps({key: result[key] for key in ['passed', 'baseline_file_count', 'identical_file_count', 'changed_existing_files', 'new_project_files', 'missing_files', 'unexpected_changes', 'unexpected_new_files', 'haptic_calls']}, indent=2))
    if not result['passed']:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
