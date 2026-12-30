# ADR-0001 — Agents and skills reach the projects as a Claude Code plugin

**Status:** accepted · **Date:** 2026-12-19

## Context

One project carried nine agents in its own `.claude/agents/` and another
carried none. Each agent encodes the findings of a pipeline review — "a fixed class of
bug stays fixed" — and that only holds if all adopters run the same text. A
copy per project is a copy that drifts, and the project that lags is the one
whose bug comes back.

The requirement was therefore: the projects obtain agents and skills from this
repository and keep **no copy of their own**, with as little upkeep as
possible. The maintainer works alone, on Windows, with Claude Code.

## Decision

This repository is a Claude Code plugin and its own marketplace. A project
names the marketplace and enables the plugin in its committed
`.claude/settings.json`; the agents and skills are then loaded from the
installed plugin, under the `pipeline:` namespace. `agents/` and `skills/` at
the repository root are the plugin's default component folders, so the layout
a reader sees is the layout the plugin loads.

The specification stays outside that mechanism. `standard/` is plain Markdown
with relative links, readable in a clone or on GitHub by any tool. Agents and
skills reach it through `${CLAUDE_PLUGIN_ROOT}/standard/…`.

What is project-specific stays in the project: one file,
`.github/pipeline-profile.yml`, holds the names the shared agents need.

## Consequences

- **One copy.** A fix to an agent reaches each project with the next plugin
  update, with no pull request in either.
- **The plugin manifest carries no `version`.** Claude Code then derives the
  version from the commit, so every commit on the default branch is an
  update. A hand-maintained version string would pin every clone to its
  cached copy until somebody remembered to change it.
- **Per clone, one command once**: `claude plugin install
  pipeline@pipeline-template --scope project`. Enabling a plugin in project
  settings does not download it. Auto-update is off by default for a
  marketplace that is not Anthropic's and is switched on once per machine.
- **Agent names change** from `workflow-auditor` to
  `pipeline:workflow-auditor`. Project documents that name an agent need the
  prefix.
- **Residual risk: this repository is a supply chain for agent instructions.**
  An agent loaded from here runs in a session that holds the maintainer's
  GitHub credentials. A change merged here changes what those sessions are
  told, in every project, without a review in that project. What limits it:
  the repository's own branch protection
  ([`standard/setup.md`](../../standard/setup.md#8-the-standards-own-repository)),
  the deny rules in each project's `.claude/settings.json`, which a plugin
  made of Markdown cannot loosen, and the fact that the plugin ships Markdown
  only — no hooks, no MCP servers, no executables.
  Adding any of those is a new decision, not a follow-up.
- **Tool-specific.** Other agents get the specification but not the packaged
  subagents. That is accepted: the agent files are Markdown and readable as
  prompts by anything.

### Rejected

- **A Git submodule.** Tool-neutral and pinned to a commit, with Dependabot
  able to bump it. But Claude Code discovers agents in `.claude/agents/`, and
  a submodule elsewhere needs symbolic links to appear there — unreliable on
  Windows — or a submodule mounted at `.claude/agents/` itself, which leaves
  no room for a project's own agents. Every clone and every CI checkout would
  also need `--recurse-submodules`.
- **A sync workflow that opens pull requests with fresh copies.** It keeps a
  copy in each project, which is the thing to avoid, and it needs a third
  credential — an app that can write to every project — for a job whose whole
  effect is to move text. Each update would also be a pull request per
  project, gated by two image builds.
- **Pinning the marketplace to a tag or commit.** Supported (`ref` on the
  marketplace source), and it would make every update a reviewed change in
  the project. Rejected for now because it turns every agent fix into two
  pull requests and a release, against the goal of low upkeep.

### Revisit when

- the repository gains a second maintainer, or outside contributors — then
  pin the marketplace to a tag in each project;
- the plugin is to ship anything that executes;
- a project is maintained with a tool that cannot read the plugin, and needs
  more than the specification.
