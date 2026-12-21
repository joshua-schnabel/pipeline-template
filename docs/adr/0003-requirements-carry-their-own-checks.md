# ADR-0003 — Every requirement carries a check, and its ID is permanent

**Status:** accepted · **Date:** 2026-12-19

## Context

The pipeline's rules existed as prose in one project's documentation: accurate,
and argued for, but not checkable without reading all of it and knowing what to
look for. Two uses needed more than prose — rebuilding the pipeline elsewhere,
and telling whether an existing pipeline still follows the rules. Both are done
by agents that start without context.

## Decision

The standard is a list of numbered requirements. Each has an ID with an area
prefix (`REL-02`), a level (`MUST`, `SHOULD`, `MAY`), one checkable sentence, a
read-only check — a command, or a file and key — and the expected result.

- **IDs are permanent.** Never reused, never renumbered. A retired requirement
  keeps its heading and is marked withdrawn.
- **A check is run against a real project before it is committed.** The first
  version of this list was run against huginn.io, and a dozen checks were
  corrected because the command did not print what the sentence claimed.
- **A requirement the origin project does not meet is still a requirement,**
  and says so. The standard describes the target, not the present state of any
  project.
- **Deviations are the project's, in public.** A project that deliberately
  does not meet a requirement records it in its profile, with a reason and a
  date; the audit reports `N/A` and shows what it found.

## Consequences

- An audit is mechanical where it can be and says `UNCLEAR` where it cannot —
  a check that did not run is never a pass.
- Reports from different dates and different tools are comparable row by row.
- The list is long, and a check can rot when a template changes. A check that
  no longer matches is a bug in the standard; `AGENTS.md` makes re-running it
  part of changing a template.
- Checks grep for the place and leave the judgement to the reader. A project
  that renames a job still conforms if the job does what the sentence says.
  Only the three gate names are fixed strings.

### Rejected

- **Prose only.** What existed; not auditable by a newcomer.
- **An executable test suite** that prints pass or fail. Tempting, and it
  would turn judgement into string matching: most requirements are about what
  a job does, and a script that greps for a spelling passes a renamed
  loophole and fails a harmless rename. It would also be code to maintain and
  to trust with API access.
- **Levels by severity score.** Three words are enough to decide what blocks.

### Revisit when

- the same check is run by hand so often that a small read-only script for
  the purely mechanical ones — settings, above all — would pay for itself.
