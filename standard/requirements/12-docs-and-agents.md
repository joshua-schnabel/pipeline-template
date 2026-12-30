# DOC — Documentation and agents

A pipeline that runs without its maintainer is read mostly by agents. What they
are told, and what they are kept from, is part of the pipeline.

### DOC-01 · MUST · The project has a profile

- **Check:** `test -f .github/pipeline-profile.yml && grep -nE "^(standard|image|apps|release|workspace|languages|docs|deviations):" .github/pipeline-profile.yml`
- **Expect:** all eight keys ([`../profile.md`](../profile.md)); no placeholder
  left (`grep -n "<" .github/pipeline-profile.yml` prints only comments).
- **Why:** the shared agents take every project-specific name from it.

### DOC-02 · MUST · Three documents describe the pipeline, and they match it

- **Check:** the paths under `docs:` in the profile exist; then compare job
  names, environments, secrets and permissions in them with `$W/*.yml`.
- **Expect:** a document for the pipeline's shape and repository setup, one
  explaining every workflow, one release runbook. A secret the documents name
  that no workflow reads, or the reverse, is a failure.
- **Why:** the settings are invisible from the code; the document is the only
  place an agent can learn what they should be.

### DOC-03 · MUST · `AGENTS.md` states the five hard rules

- **Check:** `grep -niE "never (push|merge|change|add|hand-push|rewrite)" AGENTS.md`
- **Expect:** never push to `main` or `dev`; never merge or approve a pull
  request; never change repository settings, secrets or rulesets; never add a
  dependency, rewrite history or force-push without asking; never hand-push a
  `v*` tag.
- **Why:** [P10](../principles.md#principles). Every one of these is something
  an agent with the maintainer's credentials is technically able to do.

### DOC-04 · MUST · The agent's permission rules deny what the hard rules forbid

- **Check:** for Claude Code, `jq -r '.permissions.deny[]' .claude/settings.json`.
  For projects using Codex, also inspect the project's command rules and
  [verify their scope](../../docs/codex.md#command-rules). Review the files
  at the audited ref without activating untrusted configuration.
- **Expect:** at least `gh pr merge`, `gh pr review`, `gh secret set`,
  `gh secret delete` and the force-push forms of `git push` — for every shell
  the agent has. Record evidence per runtime in the same row. A prompt
  alone cannot establish a denial. If enforcement depends on a local or
  managed policy that cannot be inspected, record that part as `UNCLEAR`.
  Any confirmed failure takes precedence.
- **Why:** a rule in prose is a request; a deny rule is a stop.

### DOC-05 · SHOULD · The shared agents and skills are enabled, and not copied

- **Check:** for Claude Code, `jq '.extraKnownMarketplaces, .enabledPlugins' .claude/settings.json`
  and `ls .claude/agents 2>/dev/null`. For projects using Codex, inspect
  the project instructions and any `.codex/` or `.agents/` directories.
- **Expect:** the standard's marketplace and plugin are named; `.claude/agents/`
  holds only agents that are the project's own. For Codex, look for
  [the shared plugin](../../docs/codex.md) in the project instructions or
  configuration and no local copies of shared prompts. Distinguish project
  opt-in from installation on an individual machine.
- **Why:** a copy drifts, and a fixed class of bug then stays fixed in one
  project only.

### DOC-06 · MUST · The changelog has the shape the scripts parse

- **Check:** `grep -nE "^## \[" CHANGELOG.md | head -3` and
  `grep -nE "^\[(Unreleased|[0-9]+\.[0-9]+\.[0-9]+)\]: " CHANGELOG.md | head -3`
- **Expect:** `## [Unreleased]` first, then `## [x.y.z] - YYYY-MM-DD`
  sections, newest first; compare links at the bottom.
- **Why:** the version gate, the release stamp, the release notes and the
  reopening script all read these headings.

### DOC-07 · MUST · No version number is repeated in prose

- **Check:** search the documents and workflow comments for version-shaped
  numbers.
- **Expect:** a sentence names the field that holds a number —
  `rust-version` in the manifest, a pin in the Dockerfile — instead of the
  number. Two exceptions, both dated: a historical incident and a measurement.
- **Why:** a copied number is wrong the morning after an update, and nothing
  fails when it goes stale.

### DOC-08 · MUST · Unfixed serious findings stay out of public places

- **Check:** `AGENTS.md` and the security policy say so; the watchdog complies
  (`MON-05`).
- **Expect:** an unfixed critical or high finding goes to the maintainer and a
  private security advisory — never into a commit, pull request or issue
  before a release contains the fix.
- **Why:** in a public repository each of those is a disclosure.

### DOC-09 · SHOULD · Local equivalents of the gates are documented and aliased

- **Check:** `grep -n "^\[alias\]" -A12 .cargo/config.toml`
- **Expect:** an alias for each gate command, and one place that lists them.
- **Why:** the image jobs take tens of minutes; a red pipeline is a slow way
  to learn that the formatter was not run.

### DOC-10 · SHOULD · The project has synced with the standard within 30 days

- **Check:** `R` is the standard's repository as `owner/name` — the
  `repository` in the plugin manifest without `https://github.com/`
  ([`../sync.md`](../sync.md#when) shows how); `B` is `standard:` in the
  profile.
  `gh api "repos/$R/compare/$B...main" -q '"\(.status) \(.ahead_by) \(.commits[0].commit.committer.date)"'`
  — a public API call, no token rights needed.
- **Expect:** `identical`, or `ahead` with the date of the oldest commit the
  project has not synced less than 30 days before the audit. `diverged`,
  `behind` or an error means the marker names no commit on `main`: `FAIL`.
- **Why:** fixes are copied from the projects into the standard as they
  happen; nothing carries them back into a project except a sync ([`../sync.md`](../sync.md),
  [ADR-0007](../../docs/adr/0007-projects-pull-the-standard.md)).

### DOC-11 · SHOULD · The agent rules say when to sync

- **Check:** `grep -niE "pipeline-sync|sync\.md" AGENTS.md CLAUDE.md 2>/dev/null`
- **Expect:** a rule that names the sync and its triggers — after every
  release, when `DOC-10` would fail, and on the maintainer's word. [`../sync.md`](../sync.md#when) has a
  paragraph to adapt.
- **Why:** an agent runs a sync only when something tells it to. The rules are
  what every session reads.
