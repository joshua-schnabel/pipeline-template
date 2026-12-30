# Pitfalls

Platform and tool behaviour that contradicts a plausible assumption. Each cost
real investigation in the origin project. Read this before changing a workflow;
most "simplifications" of the templates undo one of these.

## GitHub Actions

**PIT-01 — `GITHUB_TOKEN` starts nothing.** An event created with the built-in
token starts no workflow, except `workflow_dispatch` and `repository_dispatch`.
A tag pushed with it starts no release. A pull request opened with it runs no
checks. An auto-merge *enabled* with it is carried out in its name, so the
resulting push starts nothing either. → `CRED-17`, `DEP-06`

**PIT-02 — A skipped required check counts as satisfied.** A gate without
`if: always()` is skipped when a dependency fails, and the pull request becomes
mergeable. → `GATE-02`

**PIT-03 — A required check that never reports blocks forever.** Rename a gate,
or require a name before any run produced it, and every pull request waits
indefinitely. Renaming takes three moves: land the new name so it reports, add
it beside the old one, remove the old. → `GATE-03`, [`setup.md`](setup.md)

**PIT-04 — The ruleset's check picker offers names that no longer exist.** It
lists what was seen recently, not what the workflows produce today, and marks
nothing. A job called "Version gate" is not one of the three gates.

**PIT-05 — Scheduled workflows run the default branch's copy.** A new schedule,
or a change to one, does nothing until it has been released. A job sees the
integration branch only if it checks it out by name. → `MON-06`

**PIT-06 — Schedules are disabled after 60 days without repository activity** in
a public repository — exactly the quiet spell the scheduled scans are for.
→ `MON-06`, `MON-03`

**PIT-07 — A failed scheduled run notifies whoever last edited its cron line,**
not the repository's watchers. → `MON-03`

**PIT-08 — `github.ref` in a `workflow_run` workflow is the default branch.**
Every branch condition there silently reads false.
→ [D-02](principles.md#d-02--publishing-is-a-job-in-the-ci-workflow)

**PIT-09 — An `if:` without a status function keeps the implicit `success()`.**
Narrowing a job to push events does not loosen its `needs`. Adding `always()`
does — which is why only the gates carry it.

**PIT-10 — A pull request opened by a bot account parks its runs.** Runs for a
pull request authored by `github-actions` wait on `action_required`. The cause
is the author, not the token used inside the workflow. Open pull requests as an
app or as a person.

**PIT-11 — Dependabot runs get no secrets.** A workflow triggered by a Dependabot
pull request receives neither Actions secrets nor environment secrets, and a
read-only token unless the workflow grants more. → `CRED-01`, `DEP-06`

**PIT-12 — A failed run cannot be rerun after 30 days.** Whatever a release job
left undone then has to be done by hand. → `REL-18`

**PIT-13 — The first branch pushed to an empty repository becomes its default.**
Create the default branch first.

**PIT-14 — A composite action's inner actions need an allow-list entry of their
own.** `trivy-action` calls `setup-trivy`, which appears in no workflow.
Without the entry the job fails at "Set up job". → `CRED-16`

**PIT-48 — A called workflow gets no secret of its own environment** unless the
caller passes `secrets: inherit`. The called job's `environment:` is not enough:
the secret arrives empty, without an error (actions/runner#4453). → `AUTO-09`

**PIT-52 — `gh pr list --head <name>` also finds a fork's branch of that name.**
So does any filter on `headRefName`. Whoever opens such a pull request can block
the job that looks for its own. Ask for `isCrossRepository` and drop those. `gh
pr view <branch>` does not match a fork. → `AUTO-04`, `DEP-15`

**PIT-53 — A release's date says nothing about the commit its tag points at.** A
tag can be moved to other code long after the release was published, as
happened to `tj-actions/changed-files` in March 2025. The date counts only for a
release GitHub reports as `immutable`; otherwise wait from the moment the SHA
was first seen, and compare the tag with it again afterwards. → `DEP-03`

**PIT-54 — `gh pr merge --auto` merges directly when every check is already
green.** GitHub refuses `GITHUB_TOKEN` that direct merge if the pull request
changes a workflow, and the permission it lacks cannot be granted. An auto-merge
GitHub completes itself goes through. A decision made later, after a wait, has to
start a required check again first. → `DEP-06`

## Dependabot

**PIT-15 — Security updates ignore `target-branch`.** They always open against
the default branch, and no setting changes that. → `DEP-05`

**PIT-16 — `fetch-metadata` leaves `ghsa-id` empty** unless it is given
`alert-lookup: true` and a token that can read Dependabot alerts, which
`GITHUB_TOKEN` cannot. A step conditioned on it never runs. → `DEP-05`

**PIT-17 — `fetch-metadata` misreads a `FROM` with tag and digest.** It reports
no update type, or a major. → `DEP-04`

**PIT-18 — Dependabot does not update `container:` or `docker run` references,
a `cargo install --version`, a version in an environment value, or a program a
`RUN` downloads.** → `IMG-09`, `DEP-13`, `DEP-17`

**PIT-19 — Dependabot's cargo updater can write an inconsistent lockfile** when
transitive crates are in scope. Cargo itself resolves the graph as one.
→ `DEP-07`

**PIT-41 — A field count misreads a `FROM` with a flag.** `awk '{print $2}'`
on `FROM --platform=$BUILDPLATFORM rust:2.0 AS builder` yields the flag, so a
major base-image bump classified as a patch. Match the whole line instead.
And between the event and `gh pr merge --auto`, a push can add commits nobody
classified; `--match-head-commit` refuses them. → `DEP-04`

**PIT-46 — Dependabot's cooldown does not cover what lands in `Cargo.lock`.** It
filters the version it picks, then runs `cargo update -p <crate>`, which takes
the newest (dependabot-core#16428). On 2026-12-28 a pull request titled
thiserror 2.0.24 locked 2.0.27, nine hours old, and merged by itself. →
`DEP-03`

**PIT-47 — A minimum release age makes `cargo update` downgrade.** A locked
version younger than `registry.global-min-publish-age` goes back to an older
one with exit code 0, and the log says "Downgrading" only if no second version
of the crate is locked. A fix locked early for a critical
vulnerability is undone that way. A Cargo older than 1.100 ignores the setting
without a word. → `DEP-10`

**PIT-20 — Dependabot's advisory source is not RustSec.** Advisories missing
from the GitHub Advisory Database produce no security update. → `DEP-08`,
`MON-01`

## Rust and Cargo

**PIT-21 — `rust-version` does not steer resolution** under edition 2021 and
resolver 2. A dependency that needs a newer compiler leaves every job green
except one that builds on the floor. → `SRC-04`, `DEP-08`

**PIT-22 — A `version =` on a path dependency is a second copy of the workspace
version.** Stamping a release breaks resolution. → `SRC-08`

**PIT-23 — Bumping the manifest without the lockfile fails every `--locked`
job** before a test runs. → `SRC-08`

**PIT-24 — A `deny.toml` that fails to load looks like a gate that passed
nothing.** Run it locally after editing: a configuration error and a clean scan
read very differently. → `SRC-03`

**PIT-25 — cargo-deny has no expiry on an ignore entry.** The date in the reason
is decoration unless a step enforces it. → `SRC-09`

**PIT-26 — Fetching the advisory database can hang.** The clone of the
RustSec database hung for five minutes twice on 2026-12-18, once taking the
release stage with it. A git killed mid-fetch leaves its lock files, and the
next fetch of that clone fails at once. Retry on a time-out only, and clear
the locks first. → `SRC-12`

**PIT-50 — `cargo update` only counts the crates it held back.** Without
`--verbose` its log does not name them, so a crate stuck below its fix by
`rust-version` stays invisible. → `DEP-08`

## Shell and tools

**PIT-27 — `gawk` mis-compiles a dynamic regex containing `\[` and `\]`.** A
version's dots open a character class. Compare prefixes with `substr()`.
→ `REL-15`

**PIT-28 — Git Bash rewrites `ref:path` arguments.** On Windows, prefix
`git show <ref>:<path>` with `MSYS_NO_PATHCONV=1`.

**PIT-29 — `date -d` is not portable.** It is GNU. A workflow step may use it —
the runners are Linux — but a comparison of ISO dates is simpler as integers
with the dashes removed. The watchdog script uses it, so its dry run
(`MON-09`) needs GNU `date`: Linux or Git Bash, not macOS.

**PIT-30 — Process arguments are world-readable on a runner.** → `CRED-11`

**PIT-31 — A log line starting with `::` is a workflow command.** Third-party
text belongs in the summary file, not the log. → `MON-08`

**PIT-38 — A step without `shell:` hides a failure in a pipe.** It runs as
`bash -e` without pipefail, so `cmd | tee log` takes `tee`'s exit status and a
failed `cmd` leaves the step green. `shell: bash` adds pipefail. The same
holds for `echo "x=$(cmd)" >> "$GITHUB_OUTPUT"`: a failed substitution does
not fail the `echo`. Assign first, then write. → `MON-10`

**PIT-39 — Under pipefail, a reader that stops early fails the pipe.**
`cmd | grep -q` and `cmd | head -1` stop reading at the first match, and `cmd`
dies of SIGPIPE if it writes after the reader has exited — a red step that
depends on how much `cmd` printed and how fast. Newer ShellCheck releases
report `cmd | grep -q` as SC2337, so it turns the lint red as well. Use a
here-string (`grep -q … <<< "$out"`), a test of the output
(`[ -n "$(cmd)" ]`) or `sed -n 1p`, which reads to the end. → `MON-10`

**PIT-45 — `grep` answers 1 for "no match", in every place of a pipe.** Under
pipefail each `grep` in `grep … | grep …` can fail the pipe on its own.
Allowing "no match" for the first one is not enough: the second then reads
empty input and answers 1 as well. The watchdog stopped that way on the best
state there is, a suppression file with no dated entry left. Let one `grep`
decide, and take the value apart with `sed`. → `MON-10`

**PIT-49 — `set -e` is off inside a function called with `||` or in an `if`,**
and in everything that function calls. A failed command in there is ignored. Write
`|| exit 1` or `|| return 1` behind each one that must not fail unseen. → `DEP-16`

## Releases and registries

**PIT-32 — With immutable releases, an upload after publishing is refused.**
→ `REL-10`

**PIT-33 — A clean merge of the release branch is not a correct changelog.** Git
attaches entries merged during the release to the renamed heading, without a
conflict. → `REL-12`

**PIT-34 — Code scanning ignores SARIF's `suppressions` property.** → `SRC-11`

**PIT-35 — A new ghcr package is private.** → `SET-06`

**PIT-36 — A registry tag is mutable.** Whoever holds the registry token can
repoint `:x.y.z`. The tag's recorded digest and the attestation are what detect
it. → `REL-08`, `SIG-05`

**PIT-37 — A key stored in two environments is rotated in two places.** The
release app's key sits in `release` and in `release-tag`.

**PIT-40 — `sort -V` is not SemVer precedence.** It places `1.2.0` before
`1.2.0-rc.1`, so a final release after its release candidate reads as older
and is refused. Build metadata must not order at all. → `SRC-07`

**PIT-42 — Finishing an older release by hand can roll `dev` back.**
`release.yml`'s dispatch for an existing tag ran the housekeeping too, which
stamped `dev` with the older version and reopened the changelog under it.
Housekeeping belongs to the tag at the tip of `main` only. → `REL-12`

**PIT-43 — `jq --arg` puts its value on the command line.** Building a login
body with `jq -n --arg p "$TOKEN"` keeps the token out of `curl`'s arguments
and puts it in `jq`'s, readable in `/proc/<pid>/cmdline`. `env.TOKEN` reads it
from the environment. → `CRED-11`

**PIT-44 — The newest run of a workflow is not the newest run of each of its
jobs.** A workflow with a weekly and a daily schedule ends the weekly morning
with the daily run; a watchdog that reads only the newest run never sees the
weekly job fail. → `MON-03`

**PIT-51 — The date inside a base image is not its publication date.** It can be
days older, so an age taken from it passes a rebuild pushed an hour ago. Ask the
registry when the tag was pushed. → `DEP-16`
