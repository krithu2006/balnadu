"""Compare H2A to its entry working tree, including previous uncommitted work.

Run after the final production edits. This reads source only and emits review
evidence under the already-ignored .codex-review directory.
"""

from __future__ import annotations

import hashlib
import json
from datetime import datetime, timezone
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
REVIEW_ROOT = ROOT / ".codex-review/h2a_haptic_integration"
OUTPUT = REVIEW_ROOT / "review"
BASELINE = REVIEW_ROOT / "baseline"
ALLOWED_EXISTING = {
    "lib/screens/story_detail_screen.dart",
    "lib/screens/home_screen.dart",
    "lib/screens/search_tab.dart",
    "lib/data/haptic_settings_translations.dart",
}


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def text(relative: str, *, before: bool = False) -> str:
    return ((BASELINE if before else ROOT) / relative).read_text(encoding="utf-8")


def section(source: str, start: str, end: str | None) -> str:
    start_at = source.index(start)
    return source[start_at : source.index(end, start_at) if end else None]


def section_result(name: str, relative: str, start: str, end: str | None) -> dict:
    old = section(text(relative, before=True), start, end).encode()
    new = section(text(relative), start, end).encode()
    return {
        "feature": name,
        "file": relative,
        "normalization": "UTF-8; CRLF decoded to LF consistently on both sides",
        "baseline_sha256": sha(old),
        "current_sha256": sha(new),
        "identical": old == new,
        "bytes_after_line_ending_normalization": len(new),
    }


def restore_once(source: str, current: str, original: str, label: str) -> str:
    count = source.count(current)
    if count != 1:
        raise ValueError(f"{label}: expected one exact approved edit; found {count}")
    return source.replace(current, original, 1)


def reconstructed_results() -> list[dict]:
    """Filled with exact final integration replacements before sign-off."""
    replacements_path = REVIEW_ROOT / "approved_source_replacements.json"
    replacements = json.loads(replacements_path.read_text(encoding="utf-8"))
    if set(replacements) != ALLOWED_EXISTING:
        raise ValueError("Reconstruction evidence must cover all four allowed existing files")
    results = []
    for relative, edits in replacements.items():
        reconstructed = text(relative)
        for edit in edits:
            reconstructed = restore_once(
                reconstructed, edit["after"], edit["before"], edit["label"]
            )
        before = (BASELINE / relative).read_bytes()
        candidates = {
            "LF": reconstructed.encode("utf-8"),
            "CRLF": reconstructed.replace("\n", "\r\n").encode("utf-8"),
        }
        matched = [style for style, data in candidates.items() if data == before]
        results.append(
            {
                "file": relative,
                "approved_edits_removed": [edit["label"] for edit in edits],
                "baseline_sha256": sha(before),
                "reconstructed_sha256": sha(candidates[matched[0]]) if matched else None,
                "line_ending_style_matching_baseline": matched,
                "entire_previous_file_reconstructed_exactly": bool(matched),
            }
        )
    return results


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    manifest = json.loads((REVIEW_ROOT / "pre_h2a_manifest.json").read_text(encoding="utf-8"))
    files = []
    for relative, entry in manifest["files"].items():
        current = ROOT / relative
        current_hash = sha(current.read_bytes()) if current.is_file() else None
        files.append(
            {
                "file": relative,
                "baseline_sha256": entry["sha256"],
                "current_sha256": current_hash,
                "status": "identical" if current_hash == entry["sha256"] else "changed" if current_hash else "missing",
                "allowed_h2a_existing_file": relative in ALLOWED_EXISTING,
            }
        )
    changed = [entry["file"] for entry in files if entry["status"] == "changed"]
    missing = [entry["file"] for entry in files if entry["status"] == "missing"]
    unexpected = [entry["file"] for entry in files if entry["status"] != "identical" and not entry["allowed_h2a_existing_file"]]
    sections = [
        section_result("Entire HomeController + HomeScreen navigation tree / rail", "lib/screens/home_screen.dart", "class HomeController", "/// Uses only saved"),
        section_result("Home utility-menu surface and all menu implementation", "lib/screens/home_screen.dart", "                      Positioned(\n                        top: 14,", None),
        section_result("SearchTabController and complete SearchTab, including View All", "lib/screens/search_tab.dart", "/// Registered once", "class AllStoriesPage"),
        section_result("Remaining Search widgets / cards / nested Comic / filters", "lib/screens/search_tab.dart", "class _DiscoverHeader", None),
        section_result("Story Detail native spring/material action implementation and remaining detail code", "lib/screens/story_detail_screen.dart", "class _LiquidActionButton", None),
        section_result("Story Detail resume state, screen, navigation and first detail widgets", "lib/screens/story_detail_screen.dart", "/// Where a child stands", "class _LiquidReadingActions"),
    ]
    reconstructed = reconstructed_results()
    baseline_library = [entry for entry in files if entry["file"].startswith("lib/")]
    new_library_files = sorted(
        path.relative_to(ROOT).as_posix()
        for path in (ROOT / "lib").rglob("*")
        if path.is_file() and path.relative_to(ROOT).as_posix() not in manifest["files"]
    )
    integration_call_counts = {
        path: text(path).count("requestAcceptedLightHaptic();")
        for path in ["lib/screens/home_screen.dart", "lib/screens/story_detail_screen.dart", "lib/screens/search_tab.dart"]
    }
    prior_untracked = [line[3:] for line in manifest["git_status"].splitlines() if line.startswith("?? ")]
    protected_groups = {
        "Profile / avatars / sections / switching": ["lib/screens/profile_tab.dart", "lib/widgets/profile_avatar.dart", "lib/widgets/profile_sections.dart", "lib/widgets/profile_switcher_sheet.dart"],
        "Home navigation widget": ["lib/widgets/glass_nav_cluster.dart"],
        "Page Curl / Vertical Flow": ["lib/widgets/page_flip_view.dart", "lib/widgets/manuscript_page_view.dart"],
        "Page wheel including existing haptic": ["lib/widgets/reader_page_wheel.dart"],
        "Comic magnifier / artwork / popup / zoom": ["lib/widgets/comic_text_magnifier.dart", "lib/widgets/comic_panel_view.dart", "lib/widgets/comic_magnifier_artwork_zones.dart", "lib/screens/comic_reader_screen.dart"],
        "Reader narration / progress": ["lib/screens/story_reader_screen.dart", "lib/services/narration_configuration.dart", "lib/services/progress_service.dart"],
        "Shared spring and story cards": ["lib/widgets/spring_press_feedback.dart", "lib/widgets/home_story_cards.dart", "lib/widgets/story_list_card.dart"],
        "H1 service / Settings UI / preference persistence": ["lib/services/balnadu_haptic_service.dart", "lib/screens/settings_screen.dart", "lib/services/settings_service.dart", "lib/main.dart"],
        "Step 3 shared controls": ["lib/widgets/language_toggle_button.dart", "lib/widgets/reading_style_selector.dart", "lib/widgets/theme_picker.dart"],
        "About / Help / FAQ / existing language service": ["lib/screens/about_page.dart", "lib/data/help_faq_translations.dart", "lib/services/language_service.dart"],
        "Cloud / accounts / backup / notifications": ["lib/services/auth_service.dart", "lib/services/cloud_sync_service.dart", "lib/services/cloud_local_store.dart", "lib/services/cloud_progress_repository.dart", "lib/services/backup_service.dart", "lib/services/profile_service.dart", "lib/services/local_notification_service.dart"],
    }
    by_file = {entry["file"]: entry for entry in files}
    groups = [
        {"feature": name, "files": [by_file[path] for path in paths], "all_byte_identical": all(by_file[path]["status"] == "identical" for path in paths)}
        for name, paths in protected_groups.items()
    ]
    audit = {
        "audited_utc": datetime.now(timezone.utc).isoformat(),
        "baseline_captured_utc": manifest["captured_utc"],
        "baseline_kind": manifest["baseline"],
        "baseline_head": manifest["head"],
        "baseline_file_count": len(files),
        "identical_file_count": sum(entry["status"] == "identical" for entry in files),
        "changed_existing_files": changed,
        "missing_files": missing,
        "unexpected_changes": unexpected,
        "baseline_library_file_count": len(baseline_library),
        "identical_baseline_library_file_count": sum(entry["status"] == "identical" for entry in baseline_library),
        "new_library_files": new_library_files,
        "accepted_action_helper_call_counts": integration_call_counts,
        "prior_untracked_file_count": len(prior_untracked),
        "prior_untracked_preserved_or_explicitly_updated": [by_file[path] for path in prior_untracked],
        "protected_sections": sections,
        "exact_reconstructions": reconstructed,
        "protected_groups": groups,
        "files": files,
        "passed": not missing and not unexpected and set(changed) == ALLOWED_EXISTING and new_library_files == ["lib/utils/request_accepted_haptic.dart"] and integration_call_counts == {"lib/screens/home_screen.dart": 2, "lib/screens/story_detail_screen.dart": 2, "lib/screens/search_tab.dart": 1} and all(entry["identical"] for entry in sections) and all(entry["entire_previous_file_reconstructed_exactly"] for entry in reconstructed) and all(group["all_byte_identical"] for group in groups),
        "limitations": ["Source equality does not establish identical pixels or physical Android vibration.", "The localized Settings help text is intentionally updated; its full screen pixels are not asserted identical.", "Physical Android quality and system/OEM behavior require the separate manual checklist."],
    }
    output = OUTPUT / "protected_source_comparison.json"
    output.write_text(json.dumps(audit, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(json.dumps({key: audit[key] for key in ["passed", "baseline_file_count", "identical_file_count", "changed_existing_files", "missing_files", "unexpected_changes"]}, indent=2))
    if not audit["passed"]:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
