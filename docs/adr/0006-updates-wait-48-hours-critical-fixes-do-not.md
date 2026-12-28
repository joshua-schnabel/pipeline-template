# ADR-0006 — Updates wait 48 hours and ship themselves; critical fixes do not wait, majors need the maintainer

**Status:** proposed · **Date:** 2026-12-28

## Context

An update waits three days before it is merged unattended
([D-09](../../standard/principles.md#d-09--a-cooldown-before-every-unattended-merge)),
and what has been merged is released once a week
([D-11](../../standard/principles.md#d-11--dependency-only-changes-are-released-automatically-weekly)).
Four things about that do not fit what the maintainer wants:

- **A fix for a known vulnerability takes the routine route.** It waits for the
  Monday lockfile update or for Dependabot's weekly look at the base image, and
  then for the Friday release. A feature on `dev` holds the release
  (`AUTO-03`), and with it the fix. The daily scans report all of this and
  repair none of it.
- **Nothing distinguishes a critical finding.** Dependabot's security updates
  skip the wait whatever their severity.
- **Some updates have no automatic route.** Third-party actions and tool pins
  wait for the maintainer (D-08, D-19), and a binary the Dockerfile downloads
  is not watched at all.
- **The lockfile pull request waits in the project,** because `cargo update`
  had no cooldown of its own when `DEP-10` was written. Since Rust 1.100 Cargo
  can withhold young releases itself (`registry.global-min-publish-age`).

## Decision

| Update | Wait after publication | Merge | Release |
|---|---|---|---|
| Fixes a **critical** vulnerability | none | automatic | at once |
| Fixes any other vulnerability | 48 hours | automatic | at once |
| Downloaded binary, patch or minor | 48 hours | automatic | at once |
| Everything else, patch or minor | 48 hours | automatic | weekly |
| **Major**, whatever it fixes | 48 hours, none if critical | the maintainer | after the merge |

"Automatic" always means: when every gate is green. No gate is relaxed.

### 1. The 48 hours are the age of the release, and are counted once

They run from the publication of the new version, not from the pull request. A
fix that is already older than that when its vulnerability becomes known is
merged at once. Dependabot and Cargo withhold young releases themselves; the
project adds no second wait. For Dependabot's security updates, which have no
cooldown, the merge workflow checks the age.

### 2. The scan looks for new vulnerabilities, not for new code

Every three hours, `dev` and the published release are checked against the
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

If `AUTO-03` would hold the release, it is built from `main` plus the fix alone.

### 6. A major is assigned to the maintainer, and that sends the mail

The pull request is assigned to the repository owner, with a comment that says
what is needed. GitHub notifies on assignment, by mail if the account is set
up for it. Majors get a pull request of their own, so one does not hold the
patch and minor updates grouped with it. The same applies to a fix the gates
reject. Neither text names an unfixed vulnerability (`MON-05`).

## Consequences

- **Third-party actions merge unread.** This reverses part of D-08, and it is
  the largest risk taken here: they run in jobs that hold the registry token
  and the app keys, and pinning by SHA does not help when the updater proposes
  the malicious SHA. What remains is the 48 hours, the split of `CRED-06` and
  the repository's list of allowed actions.
- **A critical fix can be minutes old when it ships.** An attacker who
  publishes a malicious version as the fix gets past the wait. Updating only
  what is affected narrows this and does not close it.
- **A high-severity hole stays open up to 48 hours longer** than it has to.
  That is the price of the wait, accepted for everything below critical.
- **The weekly update can undo a critical fix.** With a minimum age set,
  `cargo update` *downgrades* a locked version that is too young. Measured on
  2026-12-28 with Cargo 1.100.1 on muninn.io's lockfile: a 48-hour minimum
  downgraded three crates published less than a day earlier. The weekly job has
  to restore any crate that would move backwards.
- **Releasing from `main` is the expensive part.** `main`'s changelog has no
  `## [Unreleased]`, and the back-merge into `dev` can conflict in
  `CHANGELOG.md` and `Cargo.lock`. It needs a trial run.
- **A binary's minor release can change behaviour.** Nothing but the project's
  own tests against that binary stands in the way, so they decide how safe
  this is.

### Order of work

Each part is built in a project first and copied here once it ran on its
`main` ([ADR-0002](0002-templates-are-copies.md)):

1. 48 hours everywhere, the wait moved into Cargo, majors apart and assigned.
2. The three-hourly scan, the severity lookup and the release from `dev`.
3. The movable pin for downloaded binaries.
4. The release from `main`.
5. Third-party actions and tool pins merge by themselves.

The requirements that change are `DEP-01`, `DEP-02`, `DEP-03`, `DEP-08`,
`DEP-10`, `DEP-13`, `AUTO-01`, `AUTO-03`, `AUTO-07` and `MON-03`, together with
D-08, D-09, D-11 and D-19.

### Rejected

- **No wait for any security fix.** Most findings are not critical, and an
  update rushed out for one is the easiest to slip something into.
- **Treating an unknown severity as critical.** Many RustSec advisories carry
  none; the exception would become the rule.
- **Releasing every merge on `dev`.** Every routine bump would be a release.
- **A mail service of its own.** It needs another credential, for something
  GitHub's notifications already do.

### Revisit when

- an unattended update ships something that has to be withdrawn;
- an action used here, or its publisher, is compromised.
