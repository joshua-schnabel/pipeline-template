# ADR-0008 — `main` changes only through `dev`, and a feature reaches `dev` when it is finished

**Status:** accepted · **Date:** 2026-12-30

## Context

[ADR-0006](0006-updates-wait-48-hours-critical-fixes-do-not.md) decided in its
section 5 that a feature on `dev` must not hold a security fix: the release was
then to be built from `main` plus the fix alone (`AUTO-10`). It was never built.
When the plan for it was on the table, the maintainer decided against it.

## Decision

1. **`main` changes only through `dev`.** Every release is cut from `dev`, a
   security release included. (`BR-09`)
2. **A feature is merged into `dev` when it is finished.** Until then it lives on
   its own branch. (`BR-10`)
3. **An unfinished feature can be tried out as an image.** A run of `ci.yml`
   started by hand on its branch, with a parameter set, publishes one whose tag
   carries the branch's name. (`IMG-11`)

`AUTO-10` is withdrawn. This replaces section 5 of ADR-0006; the rest of it
stands.

## Consequences

- What is released is always what was tested on `dev`. There is one release path
  and no back-merge that has to choose between two versions of the lockfile.
- **A finished feature that is not released yet still holds a security fix.** The
  run fails, the watchdog tells the maintainer, and they release by hand
  (`AUTO-09`). Rule 2 keeps that window short; it does not close it.
- The test image goes to ghcr.io only, with the run's own token. The registry
  token stays in an environment that admits no feature branch (`CRED-03`).

### Rejected

- **A release from `main` plus the fix.** It ships a combination `dev` never had,
  needs a second release path, and its back-merge conflicts in the files every
  update touches.
- **Unfinished features on `dev` behind a switch.** `dev` is what gets tested and
  released, and the automatic release cannot see a switch.

### Revisit when

- a critical fix waited for a feature on `dev` in spite of rule 2.
