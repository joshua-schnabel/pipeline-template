# ADR-0005 — Engineering rules join the standard, split by language

**Status:** accepted · **Date:** 2026-12-28

## Context

The standard covers the pipeline and stops at the code the pipeline builds.
Rules for that code live in each project's `AGENTS.md`: coding style, error
handling, secrets, tests, container hardening. huginn.io and muninn.io have the
same maintainer and largely the same rules. Compared on 2026-12-28, their
"Coding style" sections differ in one bullet's examples and the wording of
another. They are two copies of one text, and nothing keeps them equal.

The copies also hide what is shared and what is not. Both projects require a
non-root user, a read-only root filesystem, no capabilities and
`no-new-privileges`. Only one of them can use a distroless base. Side by side
in two files, a deliberate difference looks the same as drift.

Two questions decide the shape: where architecture rules belong, and what
happens when a project in another language arrives.

## Decision

The rules join this repository, as a part of the standard beside the pipeline.

```text
standard/
  requirements/    the pipeline, unchanged
  engineering/     rules that name no language
  languages/
    rust.md        how those rules look in Rust, and what checks them
```

- **Same form as the pipeline's requirements.** Permanent ID, level, check,
  expected result, and deviations in the profile
  ([ADR-0003](0003-requirements-carry-their-own-checks.md)). New areas get
  prefixes of their own; no existing ID moves.
- **A rule is admitted when it holds in at least two projects and can be
  checked.** "Checked" includes reading named files against a stated
  expectation. A rule only one project needs stays in that project.
- **The general rule and its language form are separate.** `engineering/` says
  that errors are passed on and not swallowed. `languages/rust.md` says what
  that means for `unwrap()` and which lint enforces it.
- **A language file is written with its first real project**, not before. The
  same holds for the Rust-bound parts of the pipeline, which the
  [README](../../README.md#scope) lists: they move out when a second language
  shows where the line runs.
- **Architecture enters as principles, never as a design.** For example:
  dependencies point one way without cycles, a module has one responsibility,
  a decision that constrains later work gets an ADR, a failed check never
  reports a healthy value. Which modules exist, and the ADRs themselves, stay
  in the project.
- **The profile names the project's languages** in a new `languages` list. An
  audit reads the language files it names and no others.
- **Each `AGENTS.md` keeps a short form of the rules that matter most.** A tool
  that does not load the plugin sees nothing else. The full rule, its reason
  and its check have their home here.

This record decides the structure. The rules follow in pull requests of their
own, one area at a time.

## Consequences

- A correction to a shared rule is made once. The short forms in `AGENTS.md`
  remain copies and can still drift, but they are few and an audit can compare
  them.
- The first audit against the larger standard will report failures in both
  projects. That is its purpose, but each one costs a fix or a recorded
  deviation. A project chooses when, because it names the commit it was audited
  against.
- This repository's text is loaded by agents that hold the maintainer's
  credentials. More rules mean more such text, now also in sessions that write
  product code. The review rules in `AGENTS.md` apply unchanged.
- An engineering rule is harder to check with a command than a workflow is.
  More rows of an audit will rest on judgement, and some will be `UNCLEAR`.
- The name `pipeline-template` becomes too narrow. It stays for now: the name is
  part of the plugin id both projects have committed in their settings, so a
  rename is a change of its own.
- The README, `standard/README.md` and `standard/profile.md` describe a
  pipeline standard only. They change with the first rule, not with this
  record.

### Rejected

- **A second repository.** The parts depend on each other: a lint rule means
  little without the gate that runs it, and both use the same profile, audit
  and agents. One maintainer would keep two sets of versions and pull requests
  in step.
- **Leaving the rules in each project.** That is the present state, and every
  further project would add a copy.
- **One file per language with everything in it.** The general rules would be
  repeated for each language and drift between them.
- **Writing language files ahead of need.** A rule nobody has run against a
  real project is a guess, for the same reason templates are copied from a
  running project ([ADR-0002](0002-templates-are-copies.md)).

### Revisit when

- somebody wants the engineering rules without the pipeline, or another person
  maintains one of the two parts — then a second repository, or a second plugin
  in this one, is worth its cost;
- a project in a second language shows that the split between general and
  language rules does not hold;
- the repository is renamed.
