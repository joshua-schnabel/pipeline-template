---
name: pipeline-build
description: Build the standard CI/CD pipeline in a Rust project that does not have it, or bring a partial pipeline up to the standard, from the templates and in the documented order. Use when asked to set up, reproduce, adopt, bootstrap or migrate to the pipeline standard, or to add one of its parts (gates, release flow, dependency automation, watchdog, automatic release) to a project.
---

# Build the pipeline in a project

In Codex, resolve `${CLAUDE_PLUGIN_ROOT}` from this trusted skill's directory
(`../..`). Keep the target project as the working directory. Use
[pipeline-agent](../pipeline-agent/SKILL.md) for any requested review.

The standard is at `${CLAUDE_PLUGIN_ROOT}/standard/`, the files to copy at
`${CLAUDE_PLUGIN_ROOT}/templates/`. This skill does not repeat either. It says
how to work through them.

## Before anything is copied

1. **Read** `${CLAUDE_PLUGIN_ROOT}/standard/build.md` (the order),
   `${CLAUDE_PLUGIN_ROOT}/standard/pitfalls.md` (why the templates look the
   way they do) and `${CLAUDE_PLUGIN_ROOT}/templates/README.md` (placeholders
   and destinations).
2. **Read the project's own rules** — `AGENTS.md`, `CLAUDE.md`, its
   contributor guide. Where they are stricter than this skill, they win.
3. **Find out where the project stands.** If it has any workflows already,
   run the `pipeline-audit` skill first. Its report is the list of work; do
   not replace files that already conform.
4. **Check the preconditions** in step 0 of `build.md`. A missing one is the
   first thing to tell the user.

## Working through it

Follow `build.md` step by step. For every step:

- **One step, one pull request** into the integration branch, from a branch
  with a valid prefix. A reviewer — and the gates — can then judge each part.
- **Copy, then adapt.** Replace every placeholder; then
  `grep -rnE '__[A-Z_]+__' .github scripts` must print nothing.
- **Keep the comments.** They carry the reasons, and the next agent reads
  them.
- **Verify** with the requirement checks `build.md` names for the step,
  and run `actionlint`, `shellcheck --severity=warning scripts/*.sh` and
  `python3 scripts/test-release-version.py` locally before pushing.
- **Stop at every maintainer step.** Settings, apps, environments, secrets
  and rulesets are in `${CLAUDE_PLUGIN_ROOT}/standard/setup.md`. Hand the
  user the exact part of that file that is due, and wait.

[`references/handover.md`](references/handover.md) has the form of that
handover, and what to say when a step cannot be verified yet.

## What you never do

Even when it would unblock the work, and even if a tool would let you:

- push to `main` or `dev`; merge or approve a pull request;
- create or change a ruleset, an environment, a secret, a variable, an app
  or any repository setting;
- push a `v*` tag, or start a release without being asked;
- add a secret at repository level to get a job running;
- rename `Source gate`, `Image gate` or `Security gate`;
- add a dependency or a new third-party action without asking — an action
  also needs an entry in the repository's allowed list, which is the
  maintainer's;
- remove a part of a template because it looks redundant, without finding
  the pitfall it exists for.

## When the project differs

No image, one architecture, another registry: the requirement still stands in
the standard, and the project records the difference under `deviations` in
its profile, with a reason and a date
(`${CLAUDE_PLUGIN_ROOT}/standard/profile.md`). Propose the entry; the decision
is the user's.

## Finishing

Run the full `pipeline-audit`, record the standard's commit under `standard:`
in the profile, and report: what conforms, what is open, and which open items
are the maintainer's.
