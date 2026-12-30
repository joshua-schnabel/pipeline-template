# DEP — Dependency updates

Several sources of updates, one destination (`dev`), no human for the routine
case. Everything that waits, waits 48 hours from the publication of the new
version. Decisions:
[D-08](../principles.md#d-08--what-is-merged-without-review-and-what-is-not),
[D-09](../principles.md#d-09--a-48-hour-wait-before-an-unattended-merge-except-for-a-critical-fix),
[D-10](../principles.md#d-10--a-full-cargo-update-beside-dependabot),
[D-14](../principles.md#d-14--missing-runs-are-dispatched-the-default-branch-stays-the-release-branch),
[D-19](../principles.md#d-19--tool-pins-dependabot-cannot-see-live-in-a-file-the-maintenance-app-may-change),
[D-20](../principles.md#d-20--a-fix-for-a-known-vulnerability-is-released-as-soon-as-it-is-merged),
[D-21](../principles.md#d-21--a-binary-the-image-downloads-is-a-dependency-like-any-other).

| Source | Covers | Merged by |
|---|---|---|
| Dependabot | direct crates, actions, base images | `dependabot-auto-merge.yml` |
| `lockfile-maintenance.yml` | the whole crate graph | itself; Cargo did the waiting |
| Dependabot security updates | advisories GitHub knows | retargeted to `dev`, then as above |
| `tool-pins.yml` | tools and images the workflows install or run | the maintainer |
| `security-updates.yml` | what a known vulnerability affects | itself |
| `binary-pins.yml` | programs the Dockerfile downloads | itself |

## Dependabot

### DEP-01 · MUST · Three ecosystems, grouped, each with a cooldown

- **Check:** `grep -nE "package-ecosystem|interval|default-days|^      [a-z-]+:$" .github/dependabot.yml`
- **Expect:** `cargo` (weekly), `github-actions` (monthly), `docker` (weekly);
  each with `cooldown: default-days: 2` and one or more `groups`.
- **Why:** one pull request per ecosystem instead of one per dependency; the
  cooldown is [D-09](../principles.md#d-09--a-48-hour-wait-before-an-unattended-merge-except-for-a-critical-fix).

### DEP-02 · MUST · No major is grouped with updates that merge by themselves, and GitHub's own actions are apart from the rest

- **Check:** `grep -nA22 "groups:" .github/dependabot.yml`
- **Expect:** every group holds `update-types: [minor, patch]` — except
  `third-party` under `github-actions`, which holds every type, has the pattern
  `*` and excludes `actions/*` and `github/*`. `github-owned` has exactly those
  two patterns.
- **Why:** a major in a group holds back everything else in it. The exclusion
  is needed because a major of GitHub's own actions fits no type of its group
  and would fall through into the other one.

### DEP-03 · MUST · The auto-merge policy is the one decided

- **Check:** read `$W/dependabot-auto-merge.yml` and `scripts/action-update.sh`; `grep -nE "gh pr merge|hours|disable-auto" $W/dependabot-auto-merge.yml`
- **Expect:** `gh pr merge --auto --squash` only when the author is
  `dependabot[bot]`, the base is `dev`, and the update is one of:
  cargo patch or minor in which every crate version added to `Cargo.lock` is at
  least 48 hours old by the registry's own date; a base-image update classified
  patch or minor; a github-actions update, patch or minor, in which *every*
  action is `actions/*` or `github/*`, or fixes a known vulnerability, and is at
  least 48 hours old — except one of GitHub's own that fixes a critical
  vulnerability, which is taken at once. A failed age lookup fails the job.
  An auto-merge enabled for an earlier commit is taken back before the new one
  is looked at. For actions, `scripts/action-update.sh` answers from the diff and
  GitHub's API, not from the pull request's text: an advisory for the old version
  and none for the new one, the release's tag on the proposed SHA, and nothing but
  `uses:` lines changed. The script comes from the base commit. If the tag can
  still be moved, a third party's 48 hours also count from the pull request
  (`PIT-53`).
- **Template:** tried against real advisories, releases and pull requests; no
  Dependabot run has used it yet (2026-12-30).
- **Why:** [D-08](../principles.md#d-08--what-is-merged-without-review-and-what-is-not).
  The age is checked because Dependabot's cooldown does not cover what lands in
  the lockfile (`PIT-46`).

### DEP-04 · MUST · A base-image update is classified from the Dockerfile's diff

- **Check:** `grep -nE "FROM|match-head-commit" $W/dependabot-auto-merge.yml`
- **Expect:** only complete `FROM <image>[:<tag>]@sha256:<digest> [AS <stage>]`
  lines are compared. Same image and only the digest changed → patch; same
  image, same first number, same suffix → minor; anything else — another
  image, another suffix, another file, a flag such as `--platform`, a changed
  stage name, a missing digest, an unparseable line — waits for review.
  Auto-merge is requested with `--match-head-commit` for the commit that was
  classified (`PIT-41`).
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
  of any result counts. A Dependabot crate or action update into `dev` that is not queued
  gets its `dependabot-auto-merge.yml` run repeated once, 48 hours after the
  first; for an action, the pull request's CI is started again before that
  (`PIT-54`). Permissions `actions: write`, `contents: read`, `pull-requests: read`;
  no checkout, no third-party action.
- **Why:** the merge GitHub performs for a Dependabot auto-merge is made in
  `GITHUB_TOKEN`'s name and starts nothing. Without this, `:dev` keeps the
  previous build and the automatic release never sees green.

### DEP-07 · SHOULD · Dependabot's cargo scope stays at direct dependencies

- **Check:** `grep -n "dependency-type" .github/dependabot.yml`
- **Expect:** no `dependency-type: all` under `cargo`.
- **Why:** [D-10](../principles.md#d-10--a-full-cargo-update-beside-dependabot).

## The weekly lockfile update

### DEP-08 · MUST · A full `cargo update`, held to the MSRV, is proposed weekly

- **Check:** `grep -nE "cron|CARGO_RESOLVER_INCOMPATIBLE_RUST_VERSIONS|cargo update" $W/lockfile-maintenance.yml scripts/update-lockfile.sh`
- **Expect:** a weekly schedule; `cargo update` with
  `CARGO_RESOLVER_INCOMPATIBLE_RUST_VERSIONS` set to `fallback`, on a checkout of
  `dev`.
- **Why:** without the resolver setting the job lifts a crate above the floor
  every week and the MSRV job fails on it every week. What the floor holds back
  shows only with `--verbose` (`PIT-50`).

### DEP-09 · MUST · The job that resolves has no key; the job that has the key resolves nothing

- **Check:** `grep -nA10 -E "^  (update|propose):" $W/lockfile-maintenance.yml | grep -nE "environment:|permissions:|contents:|checkout|rust-toolchain"`
- **Expect:** `update`: no environment, read-only token, toolchain. `propose`:
  `environment: maintenance`, `permissions: {}`, no checkout, no toolchain.
- **Why:** `CRED-06`.

### DEP-10 · MUST · The lockfile update takes no release younger than 48 hours, and leaves one locked early alone

- **Check:** `grep -nE "MIN_PUBLISH_AGE|cargo --version|pubtime|yanked" scripts/update-lockfile.sh`
  and `grep -nE "update-lockfile.sh|gh pr merge" $W/lockfile-maintenance.yml`
- **Expect:** `CARGO_REGISTRY_GLOBAL_MIN_PUBLISH_AGE` is 48 hours, set for this
  update only, and a Cargo too old to know it fails the run. A locked
  crate younger than that, by the index's date and not yanked, is left out of
  the update. Auto-merge is enabled
  with the pull request, as the maintenance app, with `--match-head-commit`.
- **Why:** the wait is Cargo's, so the project adds none of its own. Without the
  hold, the weekly run takes out a critical fix that was locked early
  (`PIT-47`). Merging as the app means the merge starts CI on `dev`.

### DEP-11 · MUST · The lockfile branch is the job's alone

- **Check:** `grep -n "maintenance/lockfile" $W/lockfile-maintenance.yml $W/auto-pr.yml scripts/watchdog.sh`
- **Expect:** one fixed branch, rebuilt from current `dev` each week, listed
  in the janitor's `branches-ignore` and known to the watchdog.
- **Why:** it is moved with a force update; a hand-pushed commit is lost.

## Tool pins

### DEP-13 · MUST · Tools Dependabot cannot see are moved by a weekly pull request

- **Check:** `grep -nE "cron|environment:|permissions:|ref: dev|tool-pins.sh|verified|auto" $W/tool-pins.yml` and
  `grep -n "maintenance/tool-pins" scripts/watchdog.sh`
- **Expect:** every version a workflow passes to `cargo install` and every
  image it runs with `docker run` is read from `.github/tool-pins.env`
  through `scripts/tool-pins.sh get`, which checks it against a strict
  pattern. A weekly `tool-pins.yml` moves each pin forward only — a crate or
  release after 48 hours, an image by tag and index digest — in
  a job with no environment and a read-only token on a checkout of `dev`. A
  second job in `environment: maintenance` with `permissions: {}` and no
  checkout revalidates the file, commits it through the API, checks the
  commit is verified, and opens or refreshes one pull request from
  `maintenance/tool-pins` into `dev`, assigned to the repository owner.
  Auto-merge is never enabled. The
  watchdog treats that pull request like an update pull request.
- **Why:** Dependabot reads none of these references (PIT-18), so they go
  stale while everything else moves. The file is outside
  `.github/workflows/` because the maintenance app lacks the Workflows
  permission on purpose (D-19). Not merged unattended because each tool is
  third-party code that runs in CI.

## What waits for the maintainer

### DEP-14 · MUST · An update that waits for a decision is assigned to the maintainer

- **Check:** `grep -nE "assignees|add-assignee" $W/dependabot-auto-merge.yml $W/tool-pins.yml $W/binary-pins.yml`
- **Expect:** a Dependabot pull request into `dev` that is not queued is
  assigned to the repository owner once, with a comment naming the kind of
  decision: an action update the policy does not cover, a major or unclassified update, or a security
  update of a crate younger than 48 hours. A routine crate bump or an action that is
  only too young is not assigned; it is looked at again (`DEP-06`). A run that failed is. No text names a
  vulnerability (`MON-05`).
- **Why:** GitHub notifies an assignee, by mail if the account is set up for
  it. An open pull request alone notifies nobody who does not watch the
  repository, and the watchdog reports it only after days.

## Known vulnerabilities and downloaded binaries

### DEP-15 · MUST · A known vulnerability with a fix gets its update within half a day

- **Check:** read `$W/security-updates.yml` and `scripts/security-update.sh`;
  `grep -n "cron:" $W/security-updates.yml`.
- **Expect:** every 12 hours, `dev` and the published release are checked
  against the current databases: the lockfile against RustSec, the image
  against Trivy's, fixable critical and high findings. Suppressed findings do
  not count. If a fixed version exists, only the affected crates, the digest of
  the same base image tag or the binary's pin is updated. The job split is the
  one of `DEP-09`, and the job with the key compares the files with `dev` before
  it signs them (`CRED-14`): only a base image digest, the values of the pins
  within the same major, and crates.io sources may differ. A fix the pipeline may
  not or cannot make is reported to the maintainer within a day, by the
  watchdog's issue (`MON-03`).
- **Template:** `security-updates.yml`, `security-update.sh`,
  `security-findings.sh`. Built in muninn.io. Run there on `main`
  with nothing to fix; it has not opened a pull request yet (2026-12-29).
- **Why:** a vulnerability becomes known without a commit, and a scan that only
  reports repairs nothing.

### DEP-16 · MUST · Only a critical vulnerability lifts the 48 hours, and the severity is looked up

- **Check:** read `scripts/security-findings.sh`, `scripts/security-update.sh`,
  `scripts/action-update.sh` and
  `$W/dependabot-auto-merge.yml`.
- **Expect:** critical is what Trivy or the GitHub Advisory Database calls
  critical; the higher answer counts. An unknown severity is not critical: the
  update waits, and the watchdog's issue tells the maintainer within a day. A
  failed lookup fails the run. A release younger than 48 hours is taken only if a
  finding it clears is critical, not because a critical one is left. A third-party action waits the 48 hours at any severity. The age is
  counted from the publication of the fixed version, not from the pull request;
  for a base image, from the push of its tag (`PIT-51`); for a third party's
  action whose tag can still be moved, also from the pull request (`PIT-53`).
- **Template:** `security-findings.sh` looks the severity up for the workflow of
  `DEP-15`, `action-update.sh` for actions. For a crate,
  `dependabot-auto-merge.yml` does not: it assigns a young security update to the
  maintainer whatever its severity (2026-12-28,
  [ADR-0006](../../docs/adr/0006-updates-wait-48-hours-critical-fixes-do-not.md)).
- **Why:** RustSec alone often carries no severity. On 2026-12-28, 314 of its
  899 advisories numbered 2025 or 2026 had a CVSS vector.

### DEP-17 · MUST · A binary the image downloads is pinned in one file, and the pipeline moves it

- **Check:** `grep -nE "curl|wget|ADD https?:" Dockerfile`, then search the
  repository for each version found there.
- **Expect:** version and checksums are in one file outside
  `.github/workflows/` (`binary-pins.env`), and the Dockerfile, the workflows, the code and the
  tests read them from there. A scheduled job moves the pin to the newest patch
  or minor release at least 48 hours old. It does so only if the checksum
  published beside the download agrees with a second publication by the same
  project and with the bytes downloaded. The pull request merges by itself when
  the gates are green; a major is assigned to the maintainer. `N/A` for an
  image that downloads nothing.
- **Template:** `binary-pins.env`, `binary-pins.sh`, `binary-pins.yml` and
  `fetch-telegraf.sh`, written for muninn.io's Telegraf. Run there on `main`
  with the pin already current; it has not opened a pull request yet
  (2026-12-29).
- **Why:** Dependabot does not read a download address (`PIT-18`). A version
  repeated in source files would also hold the automatic release (`AUTO-03`).

## Settings these depend on

### DEP-12 · MUST · Auto-merge is allowed, and Dependabot security updates are on

- **Check:** `gh api "repos/$R" -q '[.allow_auto_merge,.security_and_analysis.dependabot_security_updates.status]|@tsv'`
- **Expect:** `true	enabled`.
- **Why:** `gh pr merge --auto` does nothing without the first.
