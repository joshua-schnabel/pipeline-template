# ADR-0004 — Claude Code and Codex share one plugin and one set of instructions

**Status:** accepted · **Date:** 2026-12-23

## Context

[ADR-0001](0001-agents-and-skills-ship-as-a-plugin.md) left other tools to
read the specification. The maintainer now wants Codex to run the same
procedures and delegate the same reviews as Claude Code. An isolated Codex
CLI installation accepted the existing marketplace and listed the skills
from a separate project. That check established skill discovery only.

## Decision

Keep the existing marketplace. Both tools use the same [agent instructions](../../agents/)
and [skills](../../skills/). Each runtime has its own role metadata and
permission controls. Codex roles specify both a model and a reasoning effort.
A bounded check can use a smaller model, leaving the stronger ones for
decisions that require weighing evidence across files.

## Consequences

- A change to a review procedure has one home. Project names still come
  from the [profile](../../standard/profile.md), and the [template policy](0002-templates-are-copies.md)
  still applies.
- Installing the plugin in another project does not activate this checkout's
  Codex configuration there. A caller without a registered role passes the
  trusted role instructions to the subagent. It must keep the plugin root
  separate from the project under review.
- Codex subagents inherit the caller's permissions. A read-only instruction
  cannot revoke a credential. Review each runtime's safeguards in the
  trusted project before giving it access to credentials. A change to shared
  instructions can affect sessions in both tools after an update.

### Rejected

- **Separate prompts and skill trees.** Every correction would need a second
  edit, and one tool could continue to miss a finding the other catches.
- **A second marketplace.** The current one already exposes the skills to
  both clients. A second catalog adds another place to keep in sync.
- **Hooks or a sync service.** These add executable code or credentials to a
  distribution mechanism that already delivers the files.

### Revisit when

- either client stops discovering the shared skills through this marketplace,
  or Codex can distribute native roles with the plugin;
- a review requires permissions narrower than the caller can provide.
