# DEP — Dependency updates

Three sources of updates, one destination (`dev`), no human for the routine
case. Decisions:
[D-08](../principles.md#d-08--what-is-merged-without-review-and-what-is-not),
[D-09](../principles.md#d-09--a-cooldown-before-every-unattended-merge),
[D-10](../principles.md#d-10--a-full-cargo-update-beside-dependabot),
[D-14](../principles.md#d-14--missing-runs-are-dispatched-the-default-branch-stays-the-release-branch).

| Source | Covers | Merged by |
|---|---|---|
| Dependabot | direct crates, actions, base images | `dependabot-auto-merge.yml` |
| `lockfile-maintenance.yml` | the whole crate graph | itself, after a cooldown |
| Dependabot security updates | advisories GitHub knows | retargeted to `dev`, then as above |

## Dependabot

### DEP-01 · MUST · Three ecosystems, grouped, each with a cooldown

- **Check:** `grep -nE "package-ecosystem|interval|default-days|^      [a-z-]+:$" .github/dependabot.yml`
- **Expect:** `cargo` (weekly), `github-actions` (monthly), `docker` (weekly);
  each with `cooldown: default-days: 3` and one or more `groups`.
- **Why:** one pull request per ecosystem instead of one per dependency; the
  cooldown is [D-09](../principles.md#d-09--a-cooldown-before-every-unattended-merge).

### DEP-02 · MUST · GitHub Actions updates come in two groups, GitHub's own first

- **Check:** `grep -nA6 "groups:" .github/dependabot.yml`
- **Expect:** under `github-actions`: `github-owned` with patterns
  `actions/*`, `github/*`, then `third-party` with `*` — in that order.
- **Why:** a dependency joins the first group whose pattern fits, and the two
  groups have different merge policies.

### DEP-03 · MUST · The auto-merge policy is the one decided

- **Check:** read `$W/dependabot-auto-merge.yml`; `grep -n "gh pr merge" $W/dependabot-auto-merge.yml`
- **Expect:** `gh pr merge --auto --squash` only when the author is
  `dependabot[bot]`, the base is `dev`, and the update is one of:
  cargo patch or minor; a base-image update classified patch or minor;
  a github-actions update in which *every* dependency is `actions/*` or
  `github/*`. Third-party actions and any group containing a major are left
  alone.
- **Why:** [D-08](../principles.md#d-08--what-is-merged-without-review-and-what-is-not).

### DEP-04 · MUST · A base-image update is classified from the Dockerfile's diff

- **Check:** `grep -n "FROM" $W/dependabot-auto-merge.yml`
- **Expect:** same image and only the digest changed → patch; same image, same
  first number, same suffix → minor; anything else — another image, another
  suffix, another file, an unparseable line — waits for review.
- **Why:** the metadata action reports nothing usable for a `FROM` with tag and
  digest; a green pull request once sat 26 days.

### DEP-05 · MUST · A security update opened against `main` is moved to `dev` and rebuilt

- **Check:** `grep -nE "base.ref|gh pr edit|recreate" $W/dependabot-auto-merge.yml`
- **Expect:** a Dependabot pull request whose base is `main` is retargeted to
  `dev` and Dependabot is asked to recreate it. It is recognised by its base
  branch alone, not by an advisory id, and it is not queued for merge in the
  same run.
- **Why:** security updates ignore `target-branch`. Left on `main`, the next
  release merge reverts the fix; merely retargeted, the branch can be a
  downgrade against a `dev` that has moved on.

### DEP-06 · MUST · A commit that reached `dev` without a run gets one

- **Check:** `grep -nE "cron|gh workflow run|actions: write|-lt 900" $W/dev-catchup.yml`
- **Expect:** hourly; for `dev`'s head commit, `ci.yml` and `security.yml`
  each started with `gh workflow run --ref dev` when they have no push or
  dispatch run for it; a commit younger than 15 minutes is left alone; a run
  of any result counts. Permissions `actions: write`, `contents: read`; no
  checkout, no third-party action.
- **Why:** the merge GitHub performs for a Dependabot auto-merge is made in
  `GITHUB_TOKEN`'s name and starts nothing. Without this, `:dev` keeps the
  previous build and the automatic release never sees green.

### DEP-07 · SHOULD · Dependabot's cargo scope stays at direct dependencies

- **Check:** `grep -n "dependency-type" .github/dependabot.yml`
- **Expect:** no `dependency-type: all` under `cargo`.
- **Why:** [D-10](../principles.md#d-10--a-full-cargo-update-beside-dependabot).

## The weekly lockfile update

### DEP-08 · MUST · A full `cargo update`, held to the MSRV, is proposed weekly

- **Check:** `grep -nE "cron|CARGO_RESOLVER_INCOMPATIBLE_RUST_VERSIONS|cargo update" $W/lockfile-maintenance.yml`
- **Expect:** a weekly schedule; `cargo update` with
  `CARGO_RESOLVER_INCOMPATIBLE_RUST_VERSIONS: fallback`, on a checkout of
  `dev`.
- **Why:** without the resolver setting the job lifts a crate above the floor
  every week and the MSRV job fails on it every week.

### DEP-09 · MUST · The job that resolves has no key; the job that has the key resolves nothing

- **Check:** `grep -nA10 -E "^  (update|propose|enable|recheck):" $W/lockfile-maintenance.yml | grep -nE "environment:|permissions:|contents:|checkout|rust-toolchain"`
- **Expect:** `update` and `recheck`: no environment, read-only token,
  toolchain. `propose` and `enable`: `environment: maintenance`,
  `permissions: {}`, no checkout, no toolchain.
- **Why:** `CRED-06`.

### DEP-10 · MUST · The lockfile pull request is merged only after a cooldown and a recheck

- **Check:** `grep -nE "disable-auto|match-head-commit|deny-new-advisories.sh|days" $W/lockfile-maintenance.yml`
- **Expect:** a daily run enables auto-merge — as the maintenance app, with
  `--match-head-commit` — only when the proposal's commit is at least three
  days old and the advisory recheck against current `dev`, yanked crates
  included, passes. Before the branch is moved to a new commit, auto-merge is
  disabled.
- **Why:** `cargo update` has no cooldown of its own. Merging as the app means
  the merge starts CI on `dev`.

### DEP-11 · MUST · The lockfile branch is the job's alone

- **Check:** `grep -n "maintenance/lockfile" $W/lockfile-maintenance.yml $W/auto-pr.yml scripts/watchdog.sh`
- **Expect:** one fixed branch, rebuilt from current `dev` each week, listed
  in the janitor's `branches-ignore` and known to the watchdog.
- **Why:** it is moved with a force update; a hand-pushed commit is lost.

## Settings these depend on

### DEP-12 · MUST · Auto-merge is allowed, and Dependabot security updates are on

- **Check:** `gh api "repos/$R" -q '[.allow_auto_merge,.security_and_analysis.dependabot_security_updates.status]|@tsv'`
- **Expect:** `true	enabled`.
- **Why:** `gh pr merge --auto` does nothing without the first.
