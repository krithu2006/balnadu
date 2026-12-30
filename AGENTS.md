# BALNADU development workflow

For every completed, owner-approved development task, finish these steps in order.

1. Review all changes, including staged, unstaged and untracked files.
2. Run relevant tests and resolve failures before publishing.
3. Check for secrets and unintended files. Keep local credentials, signing material, build products, recordings and review exports out of Git.
4. Commit the approved changes with a meaningful message.
5. Push the commit to GitHub.
6. Fetch and verify that the local commit and the corresponding GitHub branch tip have identical full hashes.
7. Report the commit hash and push status to the owner.

Never push unfinished, broken or unapproved changes. Keep main as the only permanent development branch. For substantial or risky changes, use a temporary feature branch when appropriate. Merge after owner approval, verify the merged result on main and GitHub, then delete the temporary branch locally and remotely.
