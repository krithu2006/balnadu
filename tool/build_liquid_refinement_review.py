"""Build a self-contained production-widget before/after review gallery."""
import hashlib
import html
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / '.codex-review/liquid_refinement'


def read_json(path):
    return json.loads(path.read_text(encoding='utf-8-sig')) if path.exists() else {}


def build():
    baseline = read_json(OUT / 'source_baseline.json')
    protected = []
    for item in baseline:
        if not item['protected']:
            continue
        target = ROOT / item['path']
        current = hashlib.sha256(target.read_bytes()).hexdigest().upper()
        protected.append({**item, 'currentSha256': current, 'unchanged': current == item['sha256']})
    (OUT / 'protected_verification.json').write_text(json.dumps(protected, indent=2), encoding='utf-8')
    sections = []
    def add_section(label, before, after):
        def digest(text):
            normalized = re.sub(r'\s+', '', text)
            normalized = re.sub(r',(?=[)\]}])', '', normalized)
            return hashlib.sha256(normalized.encode()).hexdigest()
        sections.append({'label': label, 'beforeSha256': digest(before), 'afterSha256': digest(after), 'unchanged': digest(before) == digest(after)})
    def call(source, name):
        start = source.index(name + '(')
        opening = start + len(name)
        depth = 0
        for pos in range(opening, len(source)):
            if source[pos] == '(':
                depth += 1
            elif source[pos] == ')':
                depth -= 1
                if depth == 0:
                    return source[start:pos + 1]
        raise ValueError('Unbalanced constructor ' + name)
    for path, names in [
        ('lib/screens/home_screen.dart', ['HomeContinuationCard', 'HomeSpotlightCard', 'HomeLandscapeStoryCard']),
        ('lib/screens/profile_tab.dart', ['ProfileOverview', 'WeeklyActivityCard', 'BadgeShelf', 'ProfileFeatureList']),
    ]:
        before = (OUT / 'baseline_sources' / path).read_text(encoding='utf-8')
        after = (ROOT / path).read_text(encoding='utf-8')
        for name in names:
            add_section(name + ' body arguments', call(before, name), call(after, name))
        add_section(path + ' protected child order', ','.join(sorted(names, key=before.index)), ','.join(sorted(names, key=after.index)))
        if 'home_screen' in path:
            add_section('HomeScreen root destinations and bottom dock', before[before.index('class HomeScreen'):before.index('/// Uses only saved')], after[after.index('class HomeScreen'):after.index('/// Uses only saved')])
            add_section('Home utility menu content and actions', before[before.index('enum _HomeMenuAction'):], after[after.index('enum _HomeMenuAction'):])
    (OUT / 'protected_sections_verification.json').write_text(json.dumps(sections, indent=2), encoding='utf-8')
    phases = {phase: read_json(OUT / 'geometry' / f'{phase}.json') for phase in ['before', 'after']}
    screen_order = {name: index for index, name in enumerate(['home', 'profile', 'auth', 'settings', 'about', 'family', 'detail', 'detail_short'])}
    state_order = {'expanded': 0, 'mid': 1, 'email': 1, 'collapsed': 2, 'keyboard': 2, 'body': 3, 'loading': 3, 'return': 4, 'error': 4, 'utility': 5}
    def capture_order(stem):
        info = phases['after'].get(stem) or phases['before'][stem]
        return (screen_order[info['screen']], -info['width'], info['brightness'] == 'dark', state_order[info['state']])
    stems = sorted(set(phases['before']) | set(phases['after']), key=capture_order)
    rows = []
    broken = []
    for stem in stems:
        info = phases['after'].get(stem) or phases['before'][stem]
        figures = []
        for phase in ['before', 'after']:
            path = f'screenshots/{phase}/{stem}.png'
            if (OUT / path).exists():
                warmup = phase == 'before' and info['screen'] == 'auth' and info['width'] == 390 and info['brightness'] == 'light' and info['state'] != 'expanded'
                note = '<p class="artifact-note">Before fixture: the Google G icon was still decoding. State-dependent images are fully awaited in the final after capture.</p>' if warmup else ''
                figures.append(f'<figure><figcaption>{phase.title()}</figcaption><a href="{path}"><img loading="lazy" src="{path}" alt="{html.escape(stem)} {phase}"></a>{note}</figure>')
            else:
                extra_short = phase == 'before' and info['screen'] == 'detail_short'
                caption = 'Extra short-viewport verification; no before capture' if extra_short else 'Pending capture'
                figures.append(f'<figure><figcaption>{phase.title()}</figcaption><p>{caption}</p></figure>')
                if not extra_short:
                    broken.append(path)
        attrs = f'data-width="{int(info["width"])}" data-mode="{info["brightness"]}" data-screen="{info["screen"]}"'
        scroll_note = f'{info["actualScroll"]:.0f}dp actual scroll / {info["maxScroll"]:.0f}dp available'
        if info['maxScroll'] == 0 and info['state'] in ['mid', 'collapsed', 'return']:
            scroll_note += ' · content fits, header remains expanded'
        detail = f'{info["locale"]} · {info["palette"]} · {int(info["width"])} × {int(info["height"])} · {scroll_note}'
        rows.append(f'<article {attrs}><h2>{html.escape(info["screen"].title())} · {html.escape(info["state"])}</h2><p>{detail}</p><div class="pair">{"".join(figures)}</div></article>')
    failures = [f'{stem}: {failure}' for stem, info in phases['after'].items() for failure in info['failures']]
    dock_comparisons = []
    for stem in set(phases['before']) & set(phases['after']):
        before_dock = phases['before'][stem]['geometry'].get('bottomNav')
        after_dock = phases['after'][stem]['geometry'].get('bottomNav')
        if before_dock is not None:
            dock_comparisons.append({'capture': stem, 'before': before_dock, 'after': after_dock, 'unchanged': before_dock == after_dock})
    (OUT / 'bottom_nav_geometry_comparison.json').write_text(json.dumps(dock_comparisons, indent=2), encoding='utf-8')
    title_lifts = []
    for stem in set(phases['before']) & set(phases['after']):
        before_info, after_info = phases['before'][stem], phases['after'][stem]
        if after_info['screen'] not in ['settings', 'about', 'family', 'detail'] or after_info['state'] != 'expanded':
            continue
        before_title = before_info['geometry'].get('title')
        after_title = after_info['geometry'].get('title')
        if before_title is not None and after_title is not None:
            title_lifts.append({'capture': stem, 'liftDp': before_title[1] - after_title[1]})
    summary = {'beforeCaptures': len(phases['before']), 'afterCaptures': len(phases['after']),
               'geometryFailures': failures, 'protectedSources': protected,
               'protectedBodySections': sections, 'bottomNavGeometry': dock_comparisons, 'expandedTitleLifts': title_lifts,
               'missingComparisons': broken,
               'notes': ['Real production widgets, bundled artwork and fonts. Fake authentication backend supplies deterministic loading/error states.',
                         'Live Google/email provider sign-in and native provider prompts were not exercised. Physical Android frame timing was not measured.',
                         'Keyboard screenshot uses a 280dp inset; OS keyboard rendering is outside Flutter widget captures.',
                         'Safe area: top 24dp / bottom 16dp. 320dp and 390dp widths; short Story Detail uses 600dp height.',
                         'Story Detail fits at 600dp height, so it has zero actual scroll there. Extra after-only 430dp captures verify its real mid/collapsed states; the gallery records actual scroll and extent for every frame.',
                         'Home/Profile presentation is intentionally changed. Protected body, bottom navigation, utility-menu behavior and readers are checked through source hashes and targeted functional tests.',
                         'The after header first clears the fixed controls horizontally while holding its expanded height for the initial 20% of collapse, then rises into the compact row. Mid captures show live 52dp scroll; compact captures use 150dp.',
                         'Protected body constructor signatures ignore whitespace and optional trailing commas introduced by Dart formatting; exact file hashes are recorded separately.']}
    summary['testVerification'] = read_json(OUT / 'DISTINCT_TEST_VERIFICATION.json')
    summary['readerGeometryValidation'] = read_json(OUT / 'reader_geometry_validation.json')
    analyze_log = OUT / 'final_analyze_clean.log'
    summary['analyzerStatus'] = 'No issues found' if analyze_log.exists() and 'No issues found' in analyze_log.read_text(encoding='utf-8-sig') else 'Pending'
    (OUT / 'review_summary.json').write_text(json.dumps(summary, indent=2), encoding='utf-8')
    protected_rows = ''.join(f'<tr><td>{html.escape(v.get("path", v.get("label")))}</td><td>{"Unchanged" if v["unchanged"] else "Changed — inspect"}</td></tr>' for v in protected + sections)
    screen_options = sorted({i['screen'] for values in phases.values() for i in values.values()}, key=screen_order.get)
    page = f'''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Balnadu · Liquid Glass refinement</title>
<style>*{{box-sizing:border-box}}body{{font:15px system-ui;margin:0;color:#16333a;background:#edf5f5}}header{{padding:32px max(20px,calc((100vw - 1100px)/2));background:#fff9;backdrop-filter:blur(20px)}}h1{{font-size:30px;letter-spacing:-1px;margin:0 0 10px}}p{{color:#536970}}nav{{display:flex;gap:10px;flex-wrap:wrap;position:sticky;top:0;background:#edf5f5e8;backdrop-filter:blur(20px);padding:15px 20px;z-index:2}}select{{padding:10px;border:1px solid #bbd0d0;border-radius:14px;background:white}}main{{max-width:1100px;margin:auto;padding:24px}}article{{border-top:1px solid #c5dada;padding:20px 0 32px}}h2{{margin:0;font-size:22px}}.pair{{display:grid;grid-template-columns:1fr 1fr;gap:18px;align-items:start}}figure{{margin:0;padding:12px;background:#fff9;border-radius:20px;text-align:center}}figcaption{{font-size:13px;text-transform:uppercase;letter-spacing:1px;font-weight:700;margin:0 0 10px}}img{{width:100%;max-width:390px;height:auto;border-radius:16px}}table{{border-collapse:collapse;width:100%;font-size:13px}}td{{padding:8px;border-bottom:1px solid #c5dada}}details{{padding:20px}}[hidden]{{display:none!important}}@media(max-width:600px){{.pair{{gap:7px}}figure{{padding:5px;border-radius:10px}}main{{padding:12px}}}}</style>
<header><h1>Balnadu · Liquid Glass refinement</h1><p>Production-widget evidence for Home, Profile, authentication, and inner navigation. Compare the same state before and after.</p><p>{len(phases['before'])} before / {len(phases['after'])} after captures · {len(failures)} geometry failures · {sum(v['unchanged'] for v in protected)}/{len(protected)} protected source files unchanged</p><p>{summary['testVerification'].get('distinct_passing_tests', 0)} distinct relevant tests passed · Analyzer: {summary['analyzerStatus']} · {summary['readerGeometryValidation'].get('cases', 0)} reader geometry cases matched</p><p><a href="review_summary.json">Evidence metadata</a> · <a href="REVIEW_REPORT.md">Plan and validation report</a> · <a href="DISTINCT_TEST_VERIFICATION.json">Deduplicated test manifest</a> · <a href="reader_geometry_validation.json">Reader geometry verification</a> · <a href="reader_geometry_verified.json">Reader geometry capture</a> · <a href="final_analyze_clean.log">Analyzer result</a> · <a href="video_contact_sheet.jpg">Android recording reference</a> · <a href="source_baseline.json">Baseline hashes</a> · <a href="protected_sections_verification.json">Body identity/order</a> · <a href="bottom_nav_geometry_comparison.json">Bottom nav geometry</a></p><details><summary>Rendering scope and protected source verification</summary><p>{'<br>'.join(summary['notes'])}</p><table>{protected_rows}</table></details></header>
<nav><select id="screen"><option value="">All screens</option>{''.join(f'<option>{s}</option>' for s in screen_options)}</select><select id="width"><option value="390">390dp typical</option><option value="320">320dp small</option><option value="">Both widths</option></select><select id="mode"><option value="light">Light</option><option value="dark">Dark</option><option value="">Both appearances</option></select></nav><main>{''.join(rows)}</main>
<script>function filter(){{document.querySelectorAll('article').forEach(e=>e.hidden=['screen','width','mode'].some(k=>document.getElementById(k).value&&e.dataset[k]!==document.getElementById(k).value))}}document.querySelectorAll('select').forEach(e=>e.onchange=filter);filter();</script></html>'''
    (OUT / 'index.html').write_text(page, encoding='utf-8')
    print(json.dumps({'before': len(phases['before']), 'after': len(phases['after']), 'failures': len(failures), 'protectedChanged': [p['path'] for p in protected if not p['unchanged']]}, indent=2))


if __name__ == '__main__':
    build()
