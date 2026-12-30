# ADR-0007 — Projects pull the standard: an agent syncs after each release and when the marker is a month old

**Status:** accepted · **Date:** 2026-12-29

## Context

[ADR-0002](0002-templates-are-copies.md) sends fixes one way: from a project
into `templates/`, then by audit into the other project. Nothing described the
way back. A requirement added here, a template fix taken from the other
project, or a change the maintainer made here first
([ADR-0006](0006-updates-wait-48-hours-critical-fixes-do-not.md)) reached a
project only if someone thought to look.

The profile's `standard:` key already recorded the commit a project was last
audited against, and nothing read it. When this was written, one project's
marker was 15 commits behind `main`, the oldest of them six days old; a
deviation it carried had been made unnecessary by one of those commits.

Agents and skills are not the problem: they arrive with the plugin
([ADR-0001](0001-agents-and-skills-ship-as-a-plugin.md)). What does not arrive
is the project's own copy of the workflows, and the requirements its files are
checked against.

## Decision

- **The project pulls.** An agent working in the project runs a sync
  ([`standard/sync.md`](../../standard/sync.md), skill `pipeline-sync`): it
  reads what changed between the marker and `main`, ports what applies, and
  proposes it as one pull request into the integration branch that also moves
  the marker.
- **The triggers are the project's agent rules**, not a schedule here: after
  every release, when the marker is more than 30 days behind, and when the
  maintainer asks. A release is the moment an agent is already working in the
  project with the pipeline in front of it.
- **The age is a requirement.** `DOC-10` fails when the marker is more than
  30 days behind, so every audit reports a sync that did not happen. `DOC-11`
  fails when the agent rules do not say when to sync.

## Consequences

- **A template change lands in a project through that project's gates**, the
  same as any other change. ADR-0002's reason for copies holds.
- **The marker means "synced and audited", not "identical".** A project file
  may still differ on purpose; the sync ports intent, and the audit judges
  requirements.
- **A sync needs an agent session.** A project nobody opens for a month is
  not synced; `DOC-10` says so the next time anyone audits it. That is the
  gap the rejected alternatives below would close, at a price.
- **30 days** is long enough that one release cycle with a few template
  changes does not trip it, and short enough that a fix does not sit unread
  for a season.

### Rejected

- **A workflow in each project that opens the sync pull request.** It would
  have to edit `.github/workflows/`, which takes the `workflows` permission
  that neither app has on purpose, and it cannot port a hunk whose context
  differs — the case that needs judgement.
- **A workflow here that pushes to the projects.** It would need write access
  to every project, held in a repository whose changes no project's gates
  review.
- **A plugin hook that checks the marker at the start of every session.** It
  would make the plugin run code on the maintainer's machine in every session
  of every project, where today it ships only text ("Nothing here runs").
- **A scheduled cloud agent.** It works, but it is set up per account, not in
  a file a stranger can read and audit.

### Revisit when

- a project goes a month without an agent session more than once — then a
  watchdog check in the project (the compare call is public and needs no
  credential) can raise `DOC-10` as an issue, written in that project first
  as ADR-0002 asks;
- a third project adopts the standard and the port by hand stops being cheap.
