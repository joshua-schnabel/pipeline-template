# ADR-0002 — Workflows are copied from templates, not called as reusable workflows

**Status:** accepted · **Date:** 2026-12-19

## Context

Agents and skills are shared by reference ([ADR-0001](0001-agents-and-skills-ship-as-a-plugin.md)).
The obvious counterpart for the pipeline itself would be reusable workflows:
each project's `ci.yml` a few lines that call this repository's.

The pipeline's safety, though, rests on properties of the *calling
repository*: its environments decide which ref may read a secret, its allowed
list decides whose actions run, its rulesets name the three gate jobs.

## Decision

`templates/` holds files to **copy**. A project owns its workflows from the
moment they are copied. The standard is what stays shared: a project conforms
by meeting the numbered requirements, and the audit checks requirements, not
file equality.

## Consequences

- **Workflow code that holds credentials is reviewed in the repository whose
  credentials it holds.** A change reaches a project's `main` only through
  that project's gates and its own pull request.
- **Projects may differ where they have to** — the integration job is each
  project's own — without forking a shared workflow.
- **Drift is expected, and the audit is what bounds it.** A fix made in one
  project does not reach other projects by itself. The route is: fix in a project,
  copy to `templates/` once it has run on that project's `main`, audit the
  adopting project, port the difference. The way back, from here into the
  projects, is [ADR-0007](0007-projects-pull-the-standard.md).
- **Templates can lag the projects that supply fixes.** Record the source
  commit and gate results in the adopting project's review. In this repository
  describe the checks and their outcome without naming the project or its
  commits ([ADR-0009](0009-shared-files-are-project-agnostic.md)). Action pins
  move separately: Dependabot moves them monthly, with a cooldown longer than one
  interval, so the projects' own Dependabot has offered the same bump at
  least one run earlier. Offered is not merged, so the maintainer merges a
  template bump by hand once the same pin is on an adopting project's `dev`. A copy taken from a project should not start with pins the project
  has already left behind.

### Rejected

- **Reusable workflows called from this repository.** A called workflow runs
  with the caller's secrets and permissions, so a change merged here would run
  beside each caller's registry tokens and app keys without passing its
  gates. Pinning the call to a commit restores the review but then
  each update is a pull request per project anyway — the copy, with an
  indirection. Environment secrets, required-check names and the allowed
  actions list all become harder to reason about across the call.
- **A generator that renders workflows from a model.** More machinery than
  the projects justify, and generated workflows lose the comments that carry
  the reasons.
- **Diffing project files against the templates as the audit.** It reports
  every harmless difference and misses a file that matches while a setting
  does not.

### Revisit when

- enough projects adopt the standard that porting fixes by hand stops being
  cheap;
- GitHub lets a called workflow be constrained to less than the caller's
  secrets in a way that makes the call safe to track by branch.
