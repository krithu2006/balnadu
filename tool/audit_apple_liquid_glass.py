"""Audit the three local glass refinements against the actual task-entry tree."""
from datetime import datetime, timezone
from pathlib import Path
import hashlib
import json
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
E = ROOT / '.codex-review/apple_liquid_glass'
ALLOWED_EXISTING = {
    'lib/screens/settings_screen.dart',
    'lib/widgets/theme_picker.dart',
    'lib/widgets/home_scroll_under_header.dart',
}
ALLOWED_NEW = {
    'lib/widgets/settings_liquid_glass_controls.dart',
    'test/settings_liquid_glass_controls_test.dart',
    'test/settings_liquid_glass_integration_test.dart',
    'test/home_liquid_glass_header_test.dart',
    'tool/audit_apple_liquid_glass.py',
    'tool/apple_liquid_glass_review_test.dart',
    'tool/build_apple_liquid_glass_review_package.py',
    'docs/APPLE_LIQUID_GLASS_HOME_SETTINGS_REPORT.md',
}


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest() if path.is_file() else None


def read(path):
    return path.read_text(encoding='utf-8')


def tokens(source):
    parts = re.findall(
        r"//[^\n]*|/\*[\s\S]*?\*/|'(?:\\.|[^'\\])*'|\"(?:\\.|[^\"\\])*\"|[A-Za-z_$][\w$]*|\d+(?:\.\d+)?|[^\s]",
        source,
    )
    parts = [part for part in parts if not part.startswith(('//', '/*'))]
    return [
        part for i, part in enumerate(parts)
        if not (part == ',' and i + 1 < len(parts) and parts[i + 1] in [')', ']', '}'])
    ]


def invocation(source, marker, start=0):
    first = source.index(marker, start)
    opening = source.index('(', first)
    depth = 0
    quote = None
    escaped = False
    for i in range(opening, len(source)):
        char = source[i]
        if quote:
            if escaped:
                escaped = False
            elif char == '\\':
                escaped = True
            elif char == quote:
                quote = None
        elif char in "'\"":
            quote = char
        elif char == '(':
            depth += 1
        elif char == ')':
            depth -= 1
            if depth == 0:
                return source[first:i + 1]
    raise ValueError(f'Unclosed invocation: {marker}')


def comparison(label, old, new, normalize=False):
    a = json.dumps(tokens(old)).encode() if normalize else old.encode()
    b = json.dumps(tokens(new)).encode() if normalize else new.encode()
    return {
        'feature': label,
        'identical': a == b,
        'baseline_sha256': hashlib.sha256(a).hexdigest(),
        'current_sha256': hashlib.sha256(b).hexdigest(),
        'normalization': 'Dart tokens excluding comments, whitespace and optional trailing commas' if normalize else 'UTF-8 text with normalized newlines',
    }


def replace_once(source, old, new):
    if source.count(old) != 1:
        raise ValueError(f'Expected one reviewed visual change: {old[:100]!r}')
    return source.replace(old, new, 1)


def normalized_settings(old, new):
    """Reverse only the named, reviewed visual substitutions, then compare ALL tokens."""
    new = replace_once(new, "import '../widgets/settings_liquid_glass_controls.dart';", '')
    new = replace_once(new, '                                        enableLiquidControls: true,\n', '')
    for key in [
        'settings_daily_reminder_switch', 'settings_streak_warning_switch',
        'settings_badge_alerts_switch', 'settings_new_story_alerts_switch',
    ]:
        new = replace_once(new, f"        keyPrefix: '{key}',\n", '')
    cell_start = new.index('class _NotificationCell')
    cell_end = new.index('class _NarrationSettingsControls', cell_start)
    cell = new[cell_start:cell_end]
    cell = replace_once(cell, '  final String keyPrefix;\n', '')
    cell = replace_once(cell, '    required this.keyPrefix,\n', '')
    new = new[:cell_start] + cell + new[cell_end:]

    replacements = [
        ('class _NotificationCell', 'Transform.scale(', 'SettingsLiquidGlassSwitch('),
        ('class _AppTouchFeedbackRow', 'Switch(', 'SettingsLiquidGlassSwitch('),
        ('class _SwitchRow', 'Switch(', 'SettingsLiquidGlassSwitch('),
    ]
    for owner, before_marker, after_marker in replacements:
        before = invocation(old, before_marker, old.index(owner))
        after = invocation(new, after_marker, new.index(owner))
        new = replace_once(new, after, before)
    before = invocation(old, 'Container(', old.index('final segments ='))
    after = invocation(new, 'SettingsGlassSegmentedControl(', new.index('final segments ='))
    return replace_once(new, after, before)


def theme_picker_checks(old, new):
    old_selector = invocation(old, 'SegmentedButton<bool>(')
    selector = invocation(new, 'SegmentedButton<bool>(')
    compact = ''.join(tokens(selector))
    # Evaluate only the explicit opt-in presentation properties in their false
    # branch; the original native SegmentedButton must otherwise be identical.
    for before, after in [
        ('expandedInsets:widget.enableLiquidControls?EdgeInsets.zero:null,', ''),
        ('side:widget.enableLiquidControls?constWidgetStatePropertyAll(BorderSide.none):null,', ''),
        ('widget.enableLiquidControls?Colors.transparent:', ''),
        ('(widget.enableLiquidControls?palette.secondaryAccent:palette.onButton)', 'palette.onButton'),
    ]:
        compact = replace_once(compact, before, after)
    result = [comparison('Theme picker opt-out native segmented control, values, labels and callback', ''.join(tokens(old_selector)), compact)]
    normalized = replace_once(new, "import 'settings_liquid_glass_controls.dart';", '')
    normalized = replace_once(normalized, '    this.enableLiquidControls = false,\n', '')
    normalized = replace_once(normalized, '  final bool enableLiquidControls;\n', '')
    wrapper = invocation(normalized, 'Builder(', normalized.index("'theme_preview_hint'.tr"))
    normalized = replace_once(normalized, wrapper, old_selector)
    result.append(comparison('Theme gallery, selection haptic, persistence callback and all other theme picker code', old, normalized, True))
    result.append({'feature': 'Liquid theme preview remains explicitly opt-in and defaults false', 'identical': 'this.enableLiquidControls = false,' in new})
    return result


def main():
    baseline = json.loads(read(E / 'entry_manifest.json'))
    rows = []
    for name, entry in baseline['files'].items():
        current = sha(ROOT / name)
        rows.append({
            'file': name, 'baseline_sha256': entry['sha256'], 'current_sha256': current,
            'status': 'missing' if current is None else 'identical' if current == entry['sha256'] else 'changed',
        })
    by_name = {row['file']: row for row in rows}
    changed = sorted(row['file'] for row in rows if row['status'] == 'changed')
    missing = sorted(row['file'] for row in rows if row['status'] == 'missing')
    names = subprocess.check_output(
        ['git', 'ls-files', '-z', '--cached', '--others', '--exclude-standard'], cwd=ROOT,
    ).decode().split('\0')
    created = sorted(name for name in set(names) if name and name not in baseline['files'] and (ROOT / name).is_file())

    group_rules = {
        'All pre-existing production sources outside the three authorized visual files': lambda name: name.startswith('lib/') and name not in ALLOWED_EXISTING,
        'All existing services, H1-H3 semantics, storage, narration, notifications, auth and cloud': lambda name: name.startswith(('lib/services/', 'lib/utils/', 'lib/auth/')) or name == 'lib/main.dart',
        'Profile, avatar, family dashboard, parent controls and authentication': lambda name: name.startswith('lib/') and any(word in name for word in ['profile', 'avatar', 'family_dashboard', 'parent', 'auth']),
        'Home layout, stories, artwork, wordmark, floating navigation and desktop rail': lambda name: name in ['lib/screens/home_screen.dart', 'lib/widgets/home_story_cards.dart', 'lib/widgets/balnadu_wordmark.dart', 'lib/widgets/glass_nav_cluster.dart'],
        'Approved true menu morph geometry, material, springs and dismissal': lambda name: name == 'lib/widgets/home_utility_menu_route.dart',
        'Shared spring, shared GlassSurface, Motion Lab and theme definitions': lambda name: name in ['lib/widgets/spring_press_feedback.dart', 'lib/widgets/glass.dart'] or name.startswith(('lib/dev/motion_lab/', 'lib/theme/')),
        'Readers, page curl, vertical flow, independent wheel haptics, magnifier and zoom': lambda name: name.startswith('lib/') and any(word in name for word in ['reader', 'page_flip', 'manuscript_page', 'comic_panel', 'comic_text_magnifier']),
        'Stories, translations, illustrations, fonts and all other asset bytes': lambda name: name.startswith(('assets/', 'lib/data/', 'lib/models/')) or name == 'lib/services/language_service.dart',
        'All existing tests, previous evidence tools, docs and design skills': lambda name: name.startswith(('test/', 'tool/', 'docs/', '.agents/')),
        'Dependency lockfiles, platform projects and build configuration': lambda name: name in ['pubspec.yaml', 'pubspec.lock', 'analysis_options.yaml'] or name.startswith(('android/', 'ios/', 'linux/', 'macos/', 'windows/', 'web/')),
    }
    groups = []
    for label, predicate in group_rules.items():
        members = [row for row in rows if predicate(row['file'])]
        groups.append({'feature': label, 'file_count': len(members), 'all_byte_identical': bool(members) and all(row['status'] == 'identical' for row in members), 'files': members})

    old_s = read(E / 'baseline/lib/screens/settings_screen.dart')
    new_s = read(ROOT / 'lib/screens/settings_screen.dart')
    sections = [comparison('Entire Settings code after reversing only the reviewed visual substitutions', old_s, normalized_settings(old_s, new_s), True)]
    for label, start, end in [
        ('Cache, backup, export, import, restore, reset and H3 event ownership', 'Future<void> _clearCache(', 'class _NotificationSettingsControls'),
        ('Notification authorization, scheduling, rollback and all toggle methods', '  Future<bool> _authorize(', '  @override\n  Widget build(BuildContext context)'),
        ('App Touch Feedback async save, failure handling and silent H1 ownership', '  Future<void> _save(', '  @override\n  Widget build(BuildContext context)'),
        ('Narration controls, preview and voice/rate/pitch behavior', 'class _NarrationSettingsControls', 'class _SettingsHeader'),
    ]:
        def section(source):
            begin = source.index(start)
            return source[begin:source.index(end, begin)]
        sections.append(comparison(label, section(old_s), section(new_s)))
    sections += theme_picker_checks(read(E / 'baseline/lib/widgets/theme_picker.dart'), read(ROOT / 'lib/widgets/theme_picker.dart'))

    old_h = read(E / 'baseline/lib/widgets/home_scroll_under_header.dart')
    new_h = read(ROOT / 'lib/widgets/home_scroll_under_header.dart')
    begin = new_h.index('    final feather = Rect.fromLTRB(0, 64, size.width, size.height);')
    end = new_h.index('    canvas.restore();', begin) + len('    canvas.restore();')
    normalized_h = new_h[:begin] + new_h[end:]
    sections.append(comparison('Home opaque guard, original fade, scroll math, layout, notifications, touch and first-paint restoration', old_h, normalized_h, True))
    sections.append({'feature': 'New Home paint clipped to the existing 64–88 dp feather', 'identical': 'canvas.clipRect(feather);' in new_h[begin:end] and 'BackdropFilter' not in new_h[begin:end]})
    controls = ''.join(tokens(read(ROOT / 'lib/widgets/settings_liquid_glass_controls.dart')))
    forbidden = ['HapticFeedback', 'requestAccepted', 'SharedPreferences', 'Firebase', 'BackupService', 'LocalNotificationService', 'ProgressService', 'Get.find']
    sections.append({'feature': 'New visual controls introduce no haptic, storage, cloud, backup or business-service ownership', 'identical': not any(word in controls for word in forbidden)})

    head = subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT).decode().strip()
    staged = subprocess.check_output(['git', 'diff', '--cached', '--name-only'], cwd=ROOT).decode().splitlines()
    unexpected = sorted(set(changed) - ALLOWED_EXISTING)
    unexpected_new = sorted(set(created) - ALLOWED_NEW)
    result = {
        'audited_utc': datetime.now(timezone.utc).isoformat(),
        'comparison_baseline': 'Actual task-entry working tree, including every previous uncommitted change',
        'baseline_head': baseline['head'], 'current_head': head, 'head_unchanged': head == baseline['head'],
        'staged_files': staged, 'baseline_file_count': len(rows),
        'identical_file_count': sum(row['status'] == 'identical' for row in rows),
        'changed_existing_files': changed, 'new_project_files': created,
        'new_file_hashes': {name: sha(ROOT / name) for name in created},
        'missing_files': missing, 'unexpected_changes': unexpected, 'unexpected_new_files': unexpected_new,
        'protected_groups': groups, 'protected_sections': sections, 'files': rows,
        'limitations': [
            'Source equality does not establish pixel equality, physical switch feel or Android FPS.',
            'The bounded Home feather intentionally changes scrolled pixels; separate actual Flutter comparisons measure logo, top, navigation and rail protection.',
            'Only Settings and its explicitly opted-in theme preview use the new visual controls; existing native input semantics are covered by interaction tests.',
        ],
    }
    result['passed'] = bool(
        not missing and not unexpected and not unexpected_new and result['head_unchanged'] and not staged
        and all(group['all_byte_identical'] for group in groups)
        and all(section['identical'] for section in sections)
    )
    review = E / 'review'
    review.mkdir(exist_ok=True, parents=True)
    (review / 'protected_source_comparison.json').write_text(json.dumps(result, indent=2), encoding='utf-8')
    lines = [
        '# Protected features audit', '',
        f"All {len(rows):,} actual task-entry files were rehashed. **{result['identical_file_count']:,} remain byte-identical**; {len(changed)} authorized existing files changed. No missing files: {not missing}.", '',
        '| Protected feature | Files | Entry bytes preserved? |', '| --- | ---: | --- |',
    ]
    lines += [f"| {group['feature']} | {group['file_count']} | {group['all_byte_identical']} |" for group in groups]
    lines += ['', '| Source section | Identical? |', '| --- | --- |']
    lines += [f"| {section['feature']} | {section['identical']} |" for section in sections]
    lines += [
        '', f"Existing files changed: `{', '.join(changed)}`.",
        f"Audit passed: **{result['passed']}**. HEAD unchanged: {result['head_unchanged']}. Index empty: {not staged}. All earlier work remains preserved.",
        '', 'The full JSON includes every entry hash, changed/new file list and section hash. Token comparison only normalizes comments, formatting and optional trailing commas after explicitly reversing the reviewed visual substitutions. Protected business methods additionally receive exact text comparisons.',
        '', 'Source equality is separate from actual measured screenshots, gesture tests, haptic traces and pending hardware feel/FPS verification. See the independent visual and validation reports.',
    ]
    (review / 'PROTECTED_FEATURES_AUDIT.md').write_text('\n'.join(lines) + '\n', encoding='utf-8')
    print(json.dumps({key: result[key] for key in ['passed', 'baseline_file_count', 'identical_file_count', 'changed_existing_files', 'new_project_files', 'missing_files', 'unexpected_changes', 'unexpected_new_files']}, indent=2))
    if not result['passed']:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
