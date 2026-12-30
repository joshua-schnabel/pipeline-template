# ADR-0006 — Updates wait 48 hours and ship themselves; critical fixes do not wait, majors need the maintainer

**Status:** accepted, section 5 replaced by
[ADR-0008](0008-main-changes-only-through-dev.md) · **Date:** 2026-12-28

## Context

Until this decision an update waited three days before it was merged
unattended
([D-09](../../standard/principles.md#d-09--a-48-hour-wait-before-an-unattended-merge-except-for-a-critical-fix)),
and what had been merged was released once a week
([D-11](../../standard/principles.md#d-11--dependency-only-changes-are-released-automatically-weekly)).
Four things about that do not fit what the maintainer wants:

- **A fix for a known vulnerability takes the routine route.** It waits for the
  Monday lockfile update or for Dependabot's weekly look at the base image, and
  then for the Friday release. A feature on `dev` holds the release
  (`AUTO-03`), and with it the fix. The daily scans report all of this and
  repair none of it.
- **Nothing distinguishes a critical finding.** Dependabot's security updates
  skip the wait whatever their severity.
- **Some updates have no automatic route.** A third-party action waits for the
  maintainer even if the one in use has a known hole, and a binary the
  Dockerfile downloads is not watched at all.
- **The wait sits in the wrong place.** The lockfile pull request waits in the
  project, because `cargo update` had no cooldown of its own when `DEP-10` was
  written; since Rust 1.100 it has one (`registry.global-min-publish-age`).
  Dependabot's own cooldown does not cover what lands in the lockfile
  (dependabot-core#16428): on 2026-12-28 a pull request titled thiserror 2.0.24
  locked 2.0.27, nine hours old, and merged by itself on muninn.io.

## Decision

| Update | Wait after publication | Merge | Release |
|---|---|---|---|
| Fixes a **critical** vulnerability | none | automatic | at once |
| Fixes any other vulnerability | 48 hours | automatic | at once |
| Third-party action that fixes a vulnerability, any severity | 48 hours | automatic | at once |
| Any other third-party action or tool pin | 48 hours | the maintainer | weekly |
| Everything else, patch or minor, downloaded binaries included | 48 hours | automatic | weekly |
| **Major**, whatever it fixes | 48 hours, none if critical | the maintainer | weekly, at once if it fixes a vulnerability |

"Automatic" always means: when every gate is green. No gate is relaxed.

### 1. The 48 hours are the age of the release, and are counted once

They run from the publication of the new version, not from the pull request. A
fix that is already older than that when its vulnerability becomes known is
merged at once. Cargo withholds young releases itself in the weekly update, and
Dependabot does for actions and images, except in its security updates; the
project adds no second wait. Semgrep's own promotion of a release to `latest`
stands in for the 48 hours. For
Dependabot's crate updates the merge workflow checks the age of every version
added to the lockfile. A PR that is too young is looked at again once, 48
hours later.

### 2. The scan looks for new vulnerabilities, not for new code

Every 12 hours, `dev` and the published release are checked against the
current databases: the lockfile against RustSec, the image against Trivy's. A
vulnerability published this morning against a version shipped months ago is
found although nothing in the project changed. If a fixed version exists, only
the affected crate, base image digest or binary is updated.

### 3. Severity comes from a database, and unknown is not critical

A finding is critical if Trivy or the GitHub Advisory Database, looked up by
its identifier, says so; the higher answer counts. RustSec alone is not enough:
on 2026-12-28, of its 899 advisories numbered 2025 or 2026, 314 carried a CVSS
vector. A vulnerability without a known severity waits the 48 hours, and the
maintainer is told the same day and can release it by hand. A failed lookup is
an error, not "not critical".

### 4. A downloaded binary gets a pin the pipeline can move

Its version and checksums move to one file outside `.github/workflows/`, which
the Dockerfile, the workflows, the code and the tests read. Today they are
repeated in several places, source files among them, and `AUTO-03` rightly holds
a release that changes source. The pin moves only if the checksum published
beside the download agrees with a second publication by the same project, such
as its release notes, and with the bytes downloaded.

### 5. A feature on `dev` does not hold a security fix

*Replaced on 2026-12-30 by [ADR-0008](0008-main-changes-only-through-dev.md):
`main` changes only through `dev`.*

If `AUTO-03` would hold the release, it is built from `main` plus the fix alone.

### 6. What waits for the maintainer is assigned, and that sends the mail

The pull request is assigned to the repository owner, with a comment that says
what kind of decision it needs. GitHub notifies on assignment, by mail if the
account is set up for it. Majors get a pull request of their own, except
among third-party actions, where everything waits anyway, so one does
not hold back the patch and minor updates grouped with it. The same applies to
a fix the gates reject. No text names a vulnerability (`MON-05`).

## Consequences

- **A third-party action can merge unread, if it fixes a vulnerability.** It
  runs in jobs that hold the registry token and the app keys. The 48 hours
  apply at any severity. The workflow checks a young update again after the wait
  ([DEP-06](../../standard/requirements/08-dependencies.md#dep-06--must--a-commit-that-reached-dev-without-a-run-gets-one)).
- **A critical fix can be minutes old when it ships.** An attacker who
  publishes a malicious version as the fix gets past the wait. Updating only
  what is affected narrows this and does not close it.
- **A high-severity hole stays open up to 48 hours longer** than it has to.
  That is the price of the wait, accepted for everything below critical.
- **The weekly update can undo a critical fix.** With a minimum age set,
  `cargo update` *downgrades* a locked version that is too young. Measured on
  2026-12-28 with Cargo 1.100.1 on muninn.io's lockfile: a 48-hour minimum
  downgraded three crates published less than a day earlier. The weekly job
  leaves out every locked crate that is younger.
- **Releasing from `main` is the expensive part.** `main`'s changelog has no
  `## [Unreleased]`, and the back-merge into `dev` can conflict in
  `CHANGELOG.md` and `Cargo.lock`. It needs a trial run.
- **A binary's minor release can change behaviour.** Nothing but the project's
  own tests against that binary stands in the way, so they decide how safe
  this is.

### Order of work

[ADR-0002](0002-templates-are-copies.md) builds a change in a project first.
The maintainer decided the other order for this one: standard and templates
first, then the projects.

**In the templates with this decision:** 48 hours instead of three days or a
week, the wait moved
into Cargo, the age check on Dependabot's crates, majors apart, assignment to
the maintainer. The scripts were run against muninn.io's lockfiles; the
workflows have not run in any project yet.

**Added since, built in muninn.io:** `DEP-15`, `DEP-17` and `AUTO-09`, with the
severity lookup of `DEP-16` for them. All of them, and the weekly lockfile run,
ran on muninn.io's `main` on 2026-12-29. Only the lockfile run had something to
update; it left three locked crates younger than 48 hours alone. The severity
lookup had nothing to look up. The list below is the state at the decision.

**Requirements only, no template yet:** `DEP-15`, `DEP-17`, `AUTO-09`,
`AUTO-10`, and in part `DEP-03`, `DEP-16` and `AUTO-03`: the severity lookup, the
third-party exception, the age of a security update of GitHub's own actions,
and a release for a moved binary pin. They need a pipeline to be tried in: the twice-daily check and the
release from `dev` first, then the pin for downloaded binaries, then the
release from `main`. Until then a project reports them as `FAIL`.

### Rejected

- **No wait for any security fix.** Most findings are not critical, and an
  update rushed out for one is the easiest to slip something into.
- **Treating an unknown severity as critical.** Many RustSec advisories carry
  none; the exception would become the rule.
- **Releasing every merge on `dev`.** Every routine bump would be a release.
- **Third-party actions and tool pins merging by themselves like crates.**
  Considered and dropped: they run beside credentials, and reading one pull
  request a month is affordable.
- **A mail service of its own.** It needs another credential, for something
  GitHub's notifications already do.

### Revisit when

- an unattended update ships something that has to be withdrawn;
- an action used here, or its publisher, is compromised.
