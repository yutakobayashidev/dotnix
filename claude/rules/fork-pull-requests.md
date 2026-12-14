# Pull Requests from Forks

In a fork, a pull request must target the fork unless the user explicitly asks to send it upstream. Opening a PR on the upstream repository by accident notifies its maintainers and cannot be undone by closing it.

## Why it happens

`gh` picks the base repository from the git remotes. Once an `upstream` remote exists (for example after adding it to merge upstream changes), `gh pr create` without `--repo` can resolve to the upstream repository and open the PR there.

## Rules

- Always pass `--repo <owner>/<repo>` to `gh pr create` in a repository that has more than one GitHub remote. Use the fork's owner unless the user asked for an upstream PR.
- After adding an `upstream` remote, run `gh repo set-default <owner>/<fork>` before any other `gh` command.
- Before creating a PR, check the target with `gh repo set-default --view` or the `--repo` value. If it is not the fork, stop and fix it.
- An upstream PR (a contribution to someone else's project) needs the user's explicit request in the current conversation. Merging upstream into the fork never needs one.

## If it already happened

Close the upstream PR at once with a short apology comment, open the PR again on the fork with `--repo`, and tell the user both URLs.
