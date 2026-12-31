# BALNADU development workflow

For every completed, owner-approved development task, finish these steps in order.

1. Review all changes, including staged, unstaged and untracked files.
2. Run relevant tests and resolve failures before publishing.
3. Check for secrets and unintended files. Keep local credentials, signing material, build products, recordings and review exports out of Git.
4. Obtain explicit owner approval of the completed checkpoint. Stage only its reviewed files and commit with a meaningful message. Preserve unrelated workspace changes.
5. Push the approved commit on main to GitHub.
6. Fetch and verify that the local commit and the corresponding GitHub branch tip have identical full hashes.
7. Report the commit hash and push status to the owner.

Work sequentially on main, the only permanent development branch. A new order does not require a branch. Use a temporary feature branch only when genuinely necessary to isolate a high-risk operation. In that case obtain owner approval before committing and merging, verify the merged result on main and GitHub, then remove the merged temporary branch locally and remotely if present.

Never publish unfinished, broken or unapproved changes. Never force-push, discard work or rewrite published history. If main diverges, stop publication and reconcile safely.
