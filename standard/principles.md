# Goal, principles and decisions

## Goal

The project keeps itself current without its maintainer. A dependency update is
proposed, gated, merged, built, published and released by the pipeline alone.
The maintainer is involved in exactly two cases:

1. **Something needs a decision** — a major bump, a third-party action update, a
   change to code that ships, a suppression that expires.
2. **Something is broken** — and then one issue says so, once.

Everything below serves that sentence. Where a rule seems to cost convenience,
the convenience it costs is usually a human step.

## Principles

**P1 — What is not required does not block.** A check outside the required set
is an indicator: it goes red and stops nobody. The required set is therefore
derived from the pipeline's own `needs`, not maintained beside it.

**P2 — The bytes that were tested are the bytes that ship.** The image is built
once per architecture. Scan, integration test and publication consume that one
artefact; a release adds tags to digests, never new bytes.

**P3 — No credential acts as the maintainer.** Every write the pipeline makes
comes from `GITHUB_TOKEN` or a GitHub App with two permissions and a one-hour
token. No personal access token, no signing key.

**P4 — A credential is reachable only from merged code.** Secrets live in
environments that admit protected refs. Pushing a branch is not enough to read
one.

**P5 — Third-party code does not share a job with a write credential.** An
action is somebody else's code as much as a `build.rs` is. A job that holds a
credential runs GitHub's own actions and its own script, and takes the
credential as late as it can.

**P6 — Into the integration branch a gate compares; into the release branch it
is strict.** A finding the change did not introduce must not hold back the
update that fixes it. What was already there is reported on a schedule.

**P7 — Unattended merges wait.** Nothing recognises a malicious release that
compiles. A cooldown before a merge buys the days in which such a release is
usually yanked. It lowers the risk; it does not remove it.

**P8 — Silence must mean "all clear".** A monitor that fails quietly reads as a
quiet week. Scheduled checks fail closed, and one issue collects whatever needs
attention.

**P9 — One copy of every fact.** The version lives in the changelog and the
manifest, written together. A stage's membership lives in its gate's `needs`.
Documentation names the field that holds a number instead of repeating the
number.

**P10 — Settings are the maintainer's.** An agent builds and audits; it does
not change repository settings, secrets or rulesets, merge, approve, or push a
release tag.

## Decisions

Each records what was chosen, why, and what was rejected. The requirement IDs
say where the decision is enforced.

### D-01 — Three fan-in gates are the only required checks

`Source gate`, `Image gate` and `Security gate` each depend on a stage's jobs
and fail unless every one reported `success`. The rulesets require these three
names and nothing else. (`GATE-01` to `GATE-05`)

- **Why:** a job added to a gate's `needs` is covered the moment it is added.
  ShellCheck and actionlint once ran for several releases while a pull request
  could merge past them, because nobody edited the ruleset.
- **Rejected — listing every check in the ruleset:** a second list, invisible
  from the code, that drifts.
- **Rejected — letting the build job list the source jobs:** the same list
  twice, in two places that can disagree.

### D-02 — Publishing is a job in the CI workflow

`push`, `publish`, `attest` and `tag` are jobs of `ci.yml`, ordered by `needs`
behind the image gate. (`REL-01`, `GATE-04`)

- **Why:** a job with `needs` cannot run before its gates.
- **Rejected — a separate publish workflow on `push`:** it ran in parallel with
  CI and depended on nothing; a commit with failing tests shipped `:latest`.
- **Rejected — `workflow_run`:** `github.ref` resolves to the default branch
  there, so every branch condition silently reads false.

### D-03 — The release tag is the pipeline's output, not an entry into it

`ci.yml` ignores tags. Its last job pushes an annotated tag carrying the image
digest; `release.yml` starts from that tag and proves it describes that build.
(`REL-02`, `REL-05`, `REL-06`, `REL-08`)

- **Why:** with a tag trigger on `ci.yml` every release built twice, and the
  second build overwrote the published version while the release notes
  described the first.
- **Rejected — tagging first and building from the tag:** a tag pushed by hand
  would then cut a release around every gate.

### D-04 — GitHub Apps, not a personal access token and not `GITHUB_TOKEN`

Writes whose follow-up event must start a workflow use an app token.
(`CRED-08`, `CRED-17`)

- **Why:** GitHub starts no workflow from an event `GITHUB_TOKEN` caused. A tag
  pushed with it starts no release; a pull request opened with it runs no
  checks.
- **Rejected — a personal access token:** it works, and it acts as the
  maintainer. No ruleset can then tell the pipeline's tag from a hand-pushed
  one, and the token reaches every repository its owner can.

### D-05 — Two apps: one for releases, one for maintenance

The release app pushes the tag and opens the release and housekeeping pull
requests. The maintenance app opens and auto-merges the lockfile pull request,
and opens the tool-pin pull request (D-19). (`CRED-19`)

- **Why:** the tag ruleset admits exactly one identity, and the maintenance
  key sits in a different environment for a different job.
- **Rejected — one app for everything:** the weekly lockfile job would hold a
  key that can create release tags.
- **Rejected — a third app, splitting tag and release pull requests:** both
  keys would be reachable from the same merged code, so the split separates
  nothing an attacker could reach on one ref and not the other. Revisit if an
  environment ever admits a ref that is not merged code.

### D-06 — Secrets live in environments, never at repository level

(`CRED-01`, `CRED-02`)

- **Why:** a repository secret is readable by a run started from any branch,
  using that branch's copy of the workflow. Whoever can push a branch can print
  it. An environment hands its secrets only to refs its deployment rule admits.
- **Rejected — required reviewers on the environments:** a click on every
  integration-branch push is switched off within a week.

### D-07 — Compare into the integration branch, strict into the release branch

(`GATE-06`, `GATE-07`)

- **Why:** an advisory against a crate the branch already carried failed every
  pull request, the fixing update included. Updates were held off for weeks.
- **Rejected — strict everywhere:** the deadlock above.
- **Rejected — compare everywhere:** a release would ship a finding nobody
  decided to ship.
- **Residual:** a finding already on the integration branch blocks nothing
  until the release. The daily scans report it (`MON-01`, `MON-02`).

### D-08 — What is merged without review, and what is not

Patch and minor updates of crates and base images, and all updates of GitHub's
own actions, merge by themselves. Third-party actions and anything containing a
major bump wait for the maintainer. (`DEP-03`)

- **Why GitHub's own actions:** their publisher is the platform that already
  holds every secret.
- **Why not third-party actions:** they run inside the jobs that hold
  credentials. SHA pinning is no defence against a malicious *new* release,
  because the updater proposes its SHA.
- **Rejected — reviewing everything:** the pull requests sat for weeks, and
  with them the fixes they carried.
- **Accepted risk:** dependency code reaches the published image with nobody
  having read it.

### D-09 — A cooldown before every unattended merge

Dependabot proposes a release only after three days; the lockfile pull request
is merged only once its commit is three days old and a recheck is clean.
(`DEP-01`, `DEP-10`)

- **Exception — security updates:** Dependabot does not apply the cooldown to
  them, so one that `DEP-03` admits merges as soon as the gates are green. A
  known vulnerability outweighs the risk the wait lowers.
- **Rejected — no wait:** a freshly published malicious release would reach the
  registry within the hour.
- **Rejected — a longer wait:** it delays fixes as much as attacks, and an
  attacker can wait out any fixed period. Only a review closes that hole.

### D-10 — A full `cargo update` beside Dependabot

(`DEP-07`, `DEP-08`)

- **Why:** Dependabot's cargo updates reach direct dependencies only, and its
  security updates come from an advisory database that does not carry every
  RustSec advisory.
- **Rejected — widening Dependabot to transitive crates:** its updater produced
  a lockfile that `--locked` refuses. Cargo resolves the graph as one.

### D-11 — Dependency-only changes are released automatically, weekly

A scheduled run releases a patch when only the lockfile or base-image lines
changed and everything is green. (`AUTO-01` to `AUTO-06`)

- **Why:** scheduled workflows run from the default branch. Without a release,
  fixes stay on the integration branch and the published image goes stale.
- **Rejected — releasing on every merge:** a release is a version operators
  see; one a week is a rhythm, one per bump is noise.
- **Rejected — releasing anything automatically:** source, configuration and
  suppression changes are decisions. So is every minor and major.

### D-12 — Commits are signed by being created through the API

Pipeline jobs commit locally and recreate the commits through the Git database
API with an app token; GitHub signs those. (`SIG-02`)

- **Why:** both rulesets require signatures, and a `git push` from a runner is
  unsigned.
- **Rejected — a GPG key in a secret:** a long-lived key registered on the
  maintainer's account, which makes the pipeline act as the maintainer.

### D-13 — The image jobs are required, even for a documentation change

(`GATE-01`)

- **Why:** a finding that blocks is a finding somebody looks at. The
  alternative lets a fixable critical finding reach the integration branch.
- **Cost, accepted:** a documentation pull request waits for two image builds.

### D-14 — Missing runs are dispatched, the default branch stays the release branch

An hourly job starts CI on the integration branch for a commit no push started
it for. (`DEP-06`)

- **Why:** an auto-merge enabled with `GITHUB_TOKEN` lands as a push that
  starts nothing — and that is the only token a Dependabot run gets.
- **Rejected — making the integration branch the default:** it would also make
  security updates target it, but the default branch is what a visitor reads
  and what schedules run from.

### D-15 — A Release is a draft until its assets are attached

(`REL-10`, `REL-17`)

- **Why:** with immutable releases, an upload after publishing is refused.
- **Rejected — publishing first:** the SBOM upload failed that way.

### D-16 — One issue, not one mail per failure

(`MON-03`, `MON-04`)

- **Why:** a failed scheduled run notifies whoever last edited its cron line. A
  daily scan was red for 24 days running that way.
- **Rejected — an issue per problem:** many issues are ignored as reliably as
  many mails.

### D-17 — Native runners, no emulation

(`IMG-02`)

- **Why:** emulation had made the arm64 build the pipeline's dominant cost.

### D-18 — "Up to date before merging" is off on the integration branch

(`SET-02`)

- **Why:** several unattended pull requests are usually open at once. With the
  rule on, each merge makes the others stale, and nothing updates them. The
  release branch keeps the rule: only one pull request targets it at a time.
- **Residual:** two pull requests can each pass and break in combination. The
  push run on the integration branch catches it, and the watchdog reports it.

### D-19 — Tool pins Dependabot cannot see live in a file the maintenance app may change

The version of each cargo tool the workflows install and every image they run
with `docker run` sit in `.github/tool-pins.env`. The workflows read them at
run time; a weekly job moves them and opens a pull request into the
integration branch, which the maintainer merges. (`DEP-13`, `IMG-09`)

- **Why:** Dependabot does not read a `cargo install --version`, a
  `docker run` image or a `container:` image, so these pins went stale while
  everything else moved. A pull request that changes `.github/workflows/`
  needs an app with the Workflows permission, and neither app has it: a stolen
  key that cannot change workflows cannot plant a step beside the release key.
  A file outside `.github/workflows/` can be moved by the maintenance app as
  it is.
- **Why not merged unattended:** these tools run beside credentials or with
  write access to code scanning results. A new release of one is third-party
  code, the same case as a third-party action (D-08).
- **Rejected — the watchdog reports stale pins:** it was built first. Every
  report then needed a hand-made pull request — maintenance the standard
  exists to remove.
- **Rejected — a third app with the Workflows permission:** one more key, and
  one that can rewrite every workflow; a weekly bump does not justify it.
- **Rejected — the Workflows permission for the maintenance app:** the key
  that runs every week would become able to change workflows, which reverses
  D-05's reason for keeping it narrow.
