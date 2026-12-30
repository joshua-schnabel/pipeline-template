# ADR-0009 — Shared files are project-agnostic

**Status:** accepted · **Date:** 2026-12-30

## Context

The [copy policy](0002-templates-are-copies.md) lets a project test a fix
before it reaches the templates. A copy can also carry the project's service
names, test setup and deployment advice into an unrelated repository. Even
an incident report can leave a reader wondering which project a rule applies to.

## Decision

The standard, templates, agents and skills must work without knowing which
projects first used them. Remove references to those projects throughout
this repository, including in examples and decision records. Keep the
failure, its cause and the reason for the fix.

Agents read project values from the target's [profile](../../standard/profile.md).
Templates use placeholders for those values. Each project supplies its own
integration tests and deployment advice.

## Consequences

- The copy policy still applies. Before bringing a change back here, check
  that another project could use it with its own profile and integration
  setup.
- A reader loses the direct link to the original incident. The shared text
  must explain how the failure arose and how to recognise it without that
  link.

### Rejected

**Keep named examples as exceptions.** They would tie the shared instructions
to particular adopters even where the lesson applies to every project.

### Revisit when

A project needs a value the profile cannot express and an agent would have
to guess it to apply a shared rule.
