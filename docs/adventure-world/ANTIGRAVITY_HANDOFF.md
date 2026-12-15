# Antigravity handoff · next visual pilot

## Starting point

The preserved Phase 9C.5 source is `09fd806430be5a5ad663bc7d6429beca9cd9204f` on top of `03581b48b23f395557dfeacb191361777e12ac68`. It includes the later medallion and remains pending acceptance. The lab starts from the verified Phase 10A commit that contains this document. Record its full ID with `git rev-parse HEAD` before editing. Check the recovery manifest for the frozen ID.

| Owner | Checkout | Branch |
| --- | --- | --- |
| Codex | D:/Program/balnadu-adventure | feature/adventure-world |
| Antigravity | D:/Program/balnadu-design-lab | prototype/adventure-visuals |

Open only the lab in Antigravity. Use the selected Hydrogen model if available. Inspect `git status -sb` and `git worktree list` first. No simultaneous edits to the same files. No automatic merge, push, publication or production backend access.

## Scope

After visual approval, build one Memory Garden pilot in the lab. Own only `lib/features/adventure/world.dart`, new visual widgets under that feature, `assets/adventure/world/` and new pilot tests. Codex owns HomeModes, the shell, navigation, readers, quizzes, game contracts, all services, manifests and integration. Submit a reviewed diff, asset inventory and captures. Never copy the entire lab over production.

Use `flutter pub get --offline` with the prepared cache and `flutter run -d chrome --dart-define=BALNADU_ADVENTURE_REVIEW=true` for a local visual check. Keep quiz review separate. Do not copy credentials or signing files into the lab.

## References and acceptance

Local reference folder `%USERPROFILE%/.balnadu-review/phase10a/references` contains read.png for the existing shell, landscape.png for the art direction and avoid.png for the rejected diagram. Compare the sibling screens folder. Keep original navigation, animated menu and gold logo. Preserve all seven free destinations, direct and list access, localized labels, safe areas, quiet hours and profile ownership.

Use layered text-free original art only where motion benefits. Keep religious depictions pending review. Test a restrained arrival and return, a brief reveal, hide, shuffle and match. Pause inactive animations and provide a static reduced-motion path. Avoid full-screen live blur, large repeated decodes and continuous rebuilds. Profile on a real phone against the 16.7 ms budget at 60 Hz. Return light, dark, large-text and localized captures plus timing and memory evidence. Browser review cannot replace device review.
