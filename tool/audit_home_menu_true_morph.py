"""Hash the entry working tree and enforce the Home utility-menu-only scope.

The baseline includes all prior uncommitted work. Git HEAD is deliberately not
the comparison source. This audit neither builds nor changes application code.
"""
from __future__ import annotations

from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import re
import subprocess


ROOT = Path(__file__).resolve().parents[1]
EVIDENCE = ROOT / '.codex-review/home_menu_true_morph'
BASELINE = EVIDENCE / 'baseline'
HOME = 'lib/screens/home_screen.dart'
ROUTE = 'lib/widgets/home_utility_menu_route.dart'
ALLOWED_EXISTING = {HOME, ROUTE, 'test/home_utility_menu_spring_test.dart'}
ALLOWED_NEW = {
    'docs/HOME_MENU_TRUE_MORPH_REPORT.md',
    'test/home_utility_menu_true_morph_test.dart',
    'tool/audit_home_menu_true_morph.py',
    'tool/home_menu_true_morph_review_test.dart',
    'tool/package_home_menu_true_morph_evidence.py',
    'tool/build_home_menu_true_morph_review_package.py',
}


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def source(path: Path) -> str:
    return path.read_text(encoding='utf-8')


def tokens(text: str) -> list[str]:
    pattern = r"'(?:\\.|[^'\\])*'|\"(?:\\.|[^\"\\])*\"|[A-Za-z_$][\w$]*|\d+(?:\.\d+)?|[^\s]"
    parts = re.findall(pattern, text)
    # Dart format can add a trailing argument comma when the added wrapper
    # makes a constructor call wrap. None of these checked sections use records.
    return [part for index, part in enumerate(parts) if not (part == ',' and index + 1 < len(parts) and parts[index + 1] == ')')]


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
    raise ValueError('Unbalanced action switch')


def dismiss_helper(text: str) -> str:
    return text[text.index('void _dismissHomeMenu('):text.index('Future<void> _showHomeMenu(')]


def compare(label: str, old: str, new: str, *, tokenize: bool = False) -> dict:
    before = json.dumps(tokens(old), ensure_ascii=False).encode() if tokenize else old.encode()
    after = json.dumps(tokens(new), ensure_ascii=False).encode() if tokenize else new.encode()
    return {
        'feature': label, 'identical': before == after,
        'normalization': 'Dart tokens retaining string contents; optional trailing argument comma normalized' if tokenize else 'UTF-8 text; newline normalization only',
        'baseline_sha256': sha(before), 'current_sha256': sha(after),
    }


def home_tab_without_anchor(text: str) -> str:
    """Permit only a layout-neutral wrapper around the existing press builder.

    The wrapper owns the captured rectangle and source-surface visibility. Its
    nested trigger still has to match the old spring/glass/icon/tooltip exactly,
    after normalizing only the new anchor argument to the opening function.
    """
    tab = text[text.index('class _HomeTab'):text.index('class _FloatingHeading')]
    header = tab.index("key: const ValueKey('home_brand_header')")
    if 'HomeUtilityMenuAnchor(' in tab[header:]:
        wrapper = call(tab, 'HomeUtilityMenuAnchor', header)
        trigger = call(wrapper, 'SpringPressFeedback.builder')
        opening = call(trigger, '_showHomeMenu')
        trigger = trigger.replace(opening, '_showHomeMenu(context)', 1)
        tab = tab.replace(wrapper, trigger, 1)
    return tab


def main() -> None:
    manifest = json.loads((EVIDENCE / 'entry_manifest.json').read_text())
    rows = []
    for name, expected in manifest['files'].items():
        path = ROOT / name
        actual = sha(path.read_bytes()) if path.is_file() else None
        rows.append({
            'file': name, 'baseline_sha256': expected['sha256'], 'current_sha256': actual,
            'status': 'identical' if actual == expected['sha256'] else 'changed' if actual else 'missing',
        })
    changed = [row['file'] for row in rows if row['status'] == 'changed']
    missing = [row['file'] for row in rows if row['status'] == 'missing']
    unexpected = [name for name in changed if name not in ALLOWED_EXISTING]
    tracked = subprocess.check_output(
        ['git', 'ls-files', '-z', '--cached', '--others', '--exclude-standard'], cwd=ROOT,
    ).decode().split('\0')
    added = sorted(name for name in set(tracked) if name and name not in manifest['files'] and (ROOT / name).is_file())
    unexpected_new = [name for name in added if name not in ALLOWED_NEW]
    prior = source(BASELINE / HOME)
    after = source(ROOT / HOME)
    # Shared controllers, floating navigation and desktop rail live before
    # _HomeTab; utility-menu presentation changes have no reason to edit them.
    sections = [
        compare('Home controller, screen, floating navigation and desktop rail', prior.split('class _HomeTab')[0], after.split('class _HomeTab')[0]),
        compare('Entire Home tab including trigger spring/style; only anchor wrapper and opening anchor argument normalized', home_tab_without_anchor(prior), home_tab_without_anchor(after), tokenize=True),
        compare('Home heading typography and layout', prior[prior.index('class _FloatingHeading'):prior.index('enum _HomeMenuAction')], after[after.index('class _FloatingHeading'):after.index('enum _HomeMenuAction')]),
        compare('Existing menu rows, language control, labels, icons and callbacks', prior[prior.index('class _MenuEntry'):], after[after.index('class _MenuEntry'):]),
        compare('Original awaited-result navigation destinations', action_switch(prior), action_switch(after)),
        compare('Approved expanded menu glass, spacing, contents and Close callback', call(prior, 'GlassSurface.overlay', prior.index('enum _HomeMenuAction')), call(after, 'GlassSurface.overlay', after.index('enum _HomeMenuAction')), tokenize=True),
        compare(
            'Menu dismissal delegates only to the dedicated current-route idempotent close method',
            '''void _dismissHomeMenu(BuildContext context, [_HomeMenuAction? action]) {
  if (!context.mounted) return;
  final route = ModalRoute.of(context);
  if (route is HomeUtilityMenuRoute<_HomeMenuAction>) route.dismiss(action);
}
''',
            dismiss_helper(after), tokenize=True,
        ),
    ]
    by_name = {row['file']: row for row in rows}
    groups = {
        'Entire Profile and profile switcher': ['lib/screens/profile_tab.dart', 'lib/widgets/profile_switcher_sheet.dart'],
        'Floating Home navigation implementation': ['lib/widgets/glass_nav_cluster.dart'],
        'Press spring physics and original Motion Lab': ['lib/widgets/spring_press_feedback.dart', 'lib/dev/motion_lab/lab_spring.dart', 'lib/dev/motion_lab/lab_widgets.dart', 'lib/dev/motion_lab/motion_lab.dart'],
        'Approved H2B screens and compact feedback translations': ['lib/screens/search_tab.dart', 'lib/screens/settings_screen.dart', 'lib/screens/about_page.dart', 'lib/data/haptic_settings_translations.dart', 'lib/utils/request_accepted_haptic.dart'],
        'Haptic service, preference and registration': ['lib/services/balnadu_haptic_service.dart', 'lib/services/settings_service.dart', 'lib/main.dart'],
        'Page Curl and Vertical Flow': ['lib/widgets/page_flip_view.dart', 'lib/widgets/manuscript_page_view.dart'],
        'Compact page wheel and its direct haptics': ['lib/widgets/reader_page_wheel.dart'],
        'Reader engines, magnifier, narration and saved progress': ['lib/screens/story_detail_screen.dart', 'lib/screens/story_reader_screen.dart', 'lib/screens/comic_reader_screen.dart', 'lib/widgets/comic_text_magnifier.dart', 'lib/widgets/comic_panel_view.dart', 'lib/services/progress_service.dart', 'lib/services/narration_configuration.dart'],
        'Authentication, parent security, cloud and backup': ['lib/services/auth_service.dart', 'lib/services/parent_service.dart', 'lib/services/cloud_sync_service.dart', 'lib/services/backup_service.dart'],
        'Shared glass, themes, language and story content': ['lib/widgets/glass.dart', 'lib/theme/app_theme.dart', 'lib/services/language_service.dart', 'lib/data/sample_stories.dart', 'lib/data/help_faq_translations.dart'],
    }
    protected = [{
        'feature': label,
        'all_byte_identical': all(name in by_name and by_name[name]['status'] == 'identical' for name in paths),
        'files': [by_name.get(name, {'file': name, 'status': 'not_in_baseline'}) for name in paths],
    } for label, paths in groups.items()]
    haptic_pattern = r'\b(?:requestAccepted\w*Haptic|HapticFeedback\.\w+|(?:Balnadu)?HapticService\.\w+|vibrate)\s*\('
    old_haptics = re.findall(haptic_pattern, prior)
    new_haptics = re.findall(haptic_pattern, after)
    route_haptics = re.findall(haptic_pattern, source(ROOT / ROUTE))
    production_changes = sorted(name for name in changed + added if name.startswith('lib/'))
    current_head = subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT).decode().strip()
    staged_files = subprocess.check_output(['git', 'diff', '--cached', '--name-only'], cwd=ROOT).decode().splitlines()
    result = {
        'audited_utc': datetime.now(timezone.utc).isoformat(),
        'baseline_captured_utc': manifest['captured_utc'], 'baseline_head': manifest['head'],
        'current_head': current_head, 'head_unchanged': current_head == manifest['head'], 'staged_files': staged_files,
        'comparison_baseline': 'Actual entry working tree including all completed uncommitted work.',
        'baseline_file_count': len(rows), 'identical_file_count': sum(row['status'] == 'identical' for row in rows),
        'changed_existing_files': changed, 'new_project_files': added,
        'new_file_hashes': {name: sha((ROOT / name).read_bytes()) for name in added},
        'missing_files': missing, 'unexpected_changes': unexpected, 'unexpected_new_files': unexpected_new,
        'production_changes': production_changes,
        'protected_sections': sections, 'protected_groups': protected,
        'haptic_calls': {'baseline_home': old_haptics, 'current_home': new_haptics, 'dedicated_route': route_haptics, 'unchanged': old_haptics == new_haptics and not route_haptics},
        'files': rows,
        'limitations': [
            'Source equality does not prove pixel equality, hardware vibration or frame rate.',
            'Only dedicated menu presentation and its anchor can change Home source; row callbacks and navigation destinations must stay identical.',
            'Geometry, route lifecycle, interruption, focus and gestures require separate rendered and interaction evidence.',
        ],
    }
    result['passed'] = (
        not missing and not unexpected and not unexpected_new
        and set(production_changes) == {HOME, ROUTE}
        and all(row['identical'] for row in sections)
        and all(row['all_byte_identical'] for row in protected)
        and result['haptic_calls']['unchanged']
        and result['head_unchanged'] and not staged_files
    )
    review = EVIDENCE / 'review'
    review.mkdir(parents=True, exist_ok=True)
    (review / 'protected_source_comparison.json').write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding='utf-8')
    lines = [
        '# Protected component audit', '',
        f"Baseline: actual entry working tree captured `{manifest['captured_utc']}`, including earlier uncommitted work.",
        f"All {len(rows):,} entry files rehashed; {result['identical_file_count']:,} byte-identical, {len(changed)} changed, {len(missing)} missing.",
        '', '| Protected source | Exact entry bytes preserved? |', '| --- | --- |',
    ]
    lines.extend(f"| {row['feature']} | {row['all_byte_identical']} |" for row in protected)
    lines += ['', '| Shared Home source section | Identical? |', '| --- | --- |']
    lines.extend(f"| {row['feature']} | {row['identical']} |" for row in sections)
    lines += [
        '', f"Home haptic call sites unchanged: **{result['haptic_calls']['unchanged']}**. No haptic calls in the dedicated route.",
        f"Production files changed: `{', '.join(production_changes)}`.",
        '', 'Earlier H2B, Profile, navigation, reader, page-wheel, spring, story and saved-data source is preserved.',
        'Hash equality does not establish visual equality or Android performance; see separate rendered comparisons and regression logs.',
        '', f"Audit passed: **{result['passed']}**. Per-file hashes and full scope results: `protected_source_comparison.json`.",
    ]
    (review / 'PROTECTED_FEATURES_AUDIT.md').write_text('\n'.join(lines) + '\n', encoding='utf-8')
    print(json.dumps({key: result[key] for key in ['passed', 'baseline_file_count', 'identical_file_count', 'changed_existing_files', 'new_project_files', 'missing_files', 'unexpected_changes', 'unexpected_new_files', 'haptic_calls']}, indent=2))
    if not result['passed']:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
