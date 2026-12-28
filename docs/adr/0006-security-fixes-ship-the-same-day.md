# ADR-0006 — Security fixes ship the same day, and updates wait only once

**Status:** proposed · **Date:** 2026-12-28

## Context

An update waits before it is merged unattended
([D-09](../../standard/principles.md#d-09--a-cooldown-before-every-unattended-merge)),
and what has been merged is released once a week
([D-11](../../standard/principles.md#d-11--dependency-only-changes-are-released-automatically-weekly)).
That suits routine updates. It has two faults.

**A fix for a known vulnerability takes the routine route.** Dependabot exempts
its security updates from the cooldown, but everything after and beside them is
weekly:

- a fix on `dev` waits for the Friday release;
- a crate only RustSec has an advisory for waits for Monday's lockfile update,
  then three days;
- a rebuilt base image waits for Dependabot's weekly run and its cooldown;
- a feature on `dev` holds the automatic release (`AUTO-03`), and with it any
  fix, for as long as the maintainer takes.

The daily scans report all of this and repair none of it.

**The lockfile pull request waits in the project,** because `cargo update` had
no cooldown of its own when `DEP-10` was written. Dependabot's do not: it
withholds a young release, and its pull request merges once the gates are
green. Since Rust 1.100, Cargo can withhold young releases too
(`registry.global-min-publish-age`).

## Decision

### 1. The wait happens where the version is chosen, and only there

The weekly job runs `cargo update` with
`CARGO_REGISTRY_GLOBAL_MIN_PUBLISH_AGE: "3 days"` and enables auto-merge at
once. The daily `due`, `recheck` and `enable` jobs go: the gates have just run
on the same commit. The setting stays in that job's environment rather than in
`.cargo/config.toml`, so a developer's build and the fast path do not inherit
it.

### 2. A fix for a known vulnerability is released within 24 hours

The clock starts when a fixed version is available and the scanners know the
finding. A finding counts if it is a RustSec vulnerability in the lockfile, or
a fixable critical or high finding in the image, and no suppression covers it.

A scheduled job checks every three hours:

1. **Fix.** If `dev` has such a finding, update only the affected crates, or
   only the digest of the same base image tag, without a cooldown. The pull
   request auto-merges when the gates are green.
2. **Release.** If the published release has a finding that `dev` no longer
   has, start the automatic patch release now instead of on Friday.
3. **Features on `dev` do not hold a fix.** If `AUTO-03` would hold the
   release, build it from `main` plus the fix alone.

Every gate stays as it is, strict into `main` included. The job split of
`CRED-06` applies: what resolves or scans has no key.

### 3. What stays with the maintainer

A major version, a third-party action, a tool pin, a binary the Dockerfile
downloads, a fix that needs a source or `Cargo.toml` change, and any fix the
gates reject. For these the watchdog reports the same day that a security fix
needs a person, without naming the finding (`MON-05`). Without a fixed version
upstream there is nothing to release; that remains a dated suppression or a
decision to wait.

## Consequences

- **A release can be minutes old when it ships.** An attacker who publishes a
  malicious version as the fix for a real advisory gets past the wait. Limiting
  the update to the affected crates narrows this; it does not close it. The
  alternative is running a known hole for three days.
- **The weekly update can undo a fast fix.** With a minimum age set,
  `cargo update` *downgrades* a locked version that is too young. Measured on
  2026-12-28 with Cargo 1.100.1 on muninn.io's lockfile: a three-day minimum
  downgraded three crates published less than a day earlier. The weekly job has
  to restore any crate that would move backwards, and its test has to include
  this case.
- **Releasing from `main` is the expensive part.** `main`'s changelog has no
  `## [Unreleased]`, and the back-merge into `dev` can conflict in
  `CHANGELOG.md` and `Cargo.lock`. It needs a trial run before it is relied on.
- **More releases, on any day.** Operators see a patch when there is a reason
  for one.
- **More runs.** The check is cheap when there is nothing to do. The gates run
  only when there is.

### Order of work

The parts are built in a project first and copied here once they ran on its
`main` ([ADR-0002](0002-templates-are-copies.md)): the Cargo cooldown, then the
fast fix and the release from `dev`, then the release from `main`. The
requirements that change with them are `DEP-08`, `DEP-10`, `AUTO-01`,
`AUTO-03`, `AUTO-07` and `MON-03`, together with D-09 and D-11.

### Rejected

- **Releasing every merge on `dev`.** It would meet the 24 hours, and turn
  every routine bump into a release.
- **A daily release instead of a weekly one.** Same noise, and a feature on
  `dev` would still hold a fix.
- **Dropping the cooldown altogether.** Routine updates have no urgency that
  would pay for the risk.
- **Merging third-party actions unattended when they fix a vulnerability.**
  They run beside credentials (D-08), and an advisory does not change that.

### Revisit when

- the fast path ships a release that has to be withdrawn;
- Cargo can exempt security fixes from the minimum age itself.
