# zsh prompt

Two lines, no framework, built in `config/.zshrc` (section `prompt`). Rule: show only what changes the
next command; everything else is hidden until it matters. Nothing slow runs in the foreground.

```
 ✘ 130 INT  ⚙2  user@host   org/repo/sub/dir    branch REBASE 2/5 ✖1 ✚2 ±3 ?1 ⚑1 ⇣1 ⇡2 main⇣12   #123 ✓ ✔
❯ git push                                                                      ⎈ prod-eu/default  1m12s  09:41
```

| Part | Shown | Meaning |
|---|---|---|
| `✘ 130 INT` | last command failed | exit code, signal name when > 128 |
| `⚙2` | background jobs exist | count |
| `user@host` | only over SSH, as root or in a container | was always there; never news on your own machine |
| directory | always | `~/github.com/org/repo/x` → `org/repo/x`, repo part bold; more than 3 levels below the repo root → `org/repo/…/b/c` |
| `(venv)` | `$VIRTUAL_ENV` set | its name |
| branch | in a repo | colour as before: red = not added or conflict, yellow = all staged, violet = only untracked, orange = behind, green = clean |
| `REBASE 2/5` | rebase, merge, cherry-pick, revert, bisect running | with progress for rebase |
| `✖ ✚ ± ? ⚑` | count > 0 | conflicts, staged, changed, untracked, stashes |
| `⇣ ⇡` | count > 0 | commits to pull, to push |
| `main⇣12` | on another branch | commits on `origin/main` you do not have: time to rebase |
| `⇡?` | branch has no upstream | never pushed |
| `#123 ✓ ✔` | GitHub remote and `gh` logged in | open PR of the branch; `draft`; CI `✓` ok `✗` failed `●` running; review `✔` approved `±` changes requested. No PR: only the CI mark, also on main |
| `⎈` / `☁` | while you type `kubectl k helm k9s kubectx kubens stern` / `gcloud gsutil bq` | context/namespace, gcloud project; red when the name has `prod`. `kubeon` pins `⎈`, `kubeoff` unpins |
| `1m12s` | last command took >= 3 s | duration |
| `09:41` | always | time |

After Enter the prompt shrinks to `09:41 repo ❯ command`: scrollback becomes a log of commands with start times.

## Speed

- `git status` and the rest of the git data run in a background job. The prompt waits at most
  `PROMPT_GIT_WAIT_MS` (60) for it; a slower repo shows the last known state in grey, then repaints itself.
- PR and CI come from one `gh api graphql` call in the background, cached per repo and branch under
  `~/.cache/zsh/pr`. Asked again when HEAD or the ahead count changes (you committed or pushed), every
  minute while CI runs, else every 5 minutes, and only when a prompt is drawn.
- Not shown on purpose: language versions, battery, memory. They cost a process per prompt or sit in waybar.

## Switches

`PROMPT_TRANSIENT=0`, `PROMPT_PR=0`, `PROMPT_GIT_WAIT_MS`, `PROMPT_GIT_UNTRACKED=no`, `PROMPT_GIT_FETCH_MIN` (5, 0 = off),
`PROMPT_SLOW_S` (3). Set them in `~/.zshrc.local`. Test: `zsh scripts/prompt-test.zsh`.
