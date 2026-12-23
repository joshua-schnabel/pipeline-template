# AUTO — Automatic release

Decision: [D-11](../principles.md#d-11--dependency-only-changes-are-released-automatically-weekly).

Scheduled workflows run from the default branch, and the published image is
built from it. Updates that stop at `dev` therefore help nobody: the release is
the step that makes self-maintenance real.

### AUTO-01 · MUST · The release workflow also runs on a weekly schedule

- **Check:** `sed -n '/^on:/,/^permissions:/p' $W/release-dispatch.yml`
- **Expect:** `schedule` with one weekly cron beside `workflow_dispatch`.
- **Why:** the same workflow, so the automatic release is not a second release
  path: it opens the same pull request, and every gate runs on it.

### AUTO-02 · MUST · On the schedule, a script decides before any token is minted

- **Check:** `grep -n "auto-release-check.sh\|create-github-app-token" $W/release-dispatch.yml`
- **Expect:** the check step comes first; the app token step later. On the
  schedule the owner check is skipped — a schedule runs the default branch's
  copy of the file, which only a merged pull request changes.
- **Why:** a run that will not release needs no credential.

### AUTO-03 · MUST · Only dependency changes are released automatically

- **Check:** read `scripts/auto-release-check.sh`.
- **Expect:** since the newest tag, `Cargo.lock` or the Dockerfile's `FROM`
  lines changed on `dev`, and **every other** changed file is on an allow-list
  of things that do not ship: the changelog, documentation, Markdown,
  `.github/`, `.claude/`, `scripts/`. A rename counts as delete plus add.
  Source, any `Cargo.toml`, configuration, `.cargo/`, the suppression files or
  any other Dockerfile line stop it.
- **Why:** those are decisions. An allow-list fails safe when a new kind of
  file appears. For example, a new `.codex/` configuration file falls
  outside this list and holds the automatic release.

### AUTO-04 · MUST · It releases only from a clean, green state

- **Check:** same script: `grep -nE "gh pr list|gh run list|rev-parse|conclusion" scripts/auto-release-check.sh`
- **Expect:** no release pull request into `main` is open; `main` is the
  newest tag's commit; the newest push or dispatch run of `ci.yml` and of
  `security.yml` on `dev` succeeded **for `dev`'s head commit**.
- **Why:** green for an older commit says nothing about what would be
  released. This is what `DEP-06` exists to make true.

### AUTO-05 · MUST · It is always a patch, and it writes its own changelog entry

- **Check:** `grep -n "Dependencies updated" scripts/auto-release-check.sh`
- **Expect:** bump `patch`; an entry under `### Changed` listing the crates
  that moved (old → new, the workspace's own crates left out) and the base
  images.
- **Why:** a release that documents nothing is refused (`REL-14`), and a minor
  or major is a promise only the maintainer makes.

### AUTO-06 · MUST · When it does not release, it says why and ends green

- **Check:** read the script's exit paths.
- **Expect:** each unmet condition is logged, and the run succeeds.
- **Why:** "nothing to release" is not a failure, and a red run would reach
  the watchdog every week.

### AUTO-07 · SHOULD · The week is ordered: update, cooldown, release

- **Check:** `grep -rn "cron:" $W/lockfile-maintenance.yml $W/release-dispatch.yml`
- **Expect:** the lockfile update early in the week, its cooldown check
  daily, the release late in the week — more than three days after the update.
- **Why:** the release then carries that week's updates instead of last
  week's.

### AUTO-08 · MUST · Workflow and script changes that ride along are an accepted risk, written down

- **Check:** the project's pipeline document (see the [profile](../profile.md)).
- **Expect:** a paragraph stating that `.github/`, `.claude/` and `scripts/`
  changes — an auto-merged action update included — reach the release
  branch's credentialed workflows within a week without a human step, with the
  date the maintainer accepted it.
- **Why:** it is the widest thing the automation does, and the next maintainer
  should find the decision rather than rediscover the consequence.
