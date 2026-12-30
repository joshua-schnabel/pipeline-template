# AGENTS.md

How to work in **pipeline-template**. Read it first, whatever tool you are.

## 1. What this repository is

A project-agnostic CI/CD standard for Rust workspaces on GitHub. It holds
a specification (`standard/`), the files to build it from (`templates/`), and
the agents and skills that work with it (`agents/`, `skills/`).
[`README.md`](README.md) has the map.

**Nothing here runs.** There is no build and no product. What this repository
ships is *instructions*: text that agents load and act on, in sessions that
hold the maintainer's credentials for other repositories. Treat a change here
the way you would treat a change to a workflow that holds a secret.

## 2. Working with the maintainer

- **Language:** reply to the maintainer in **German**. Everything committed is
  in **English**.
- **Autonomy:** act within the rules in section 3, report concisely, ask only
  at genuine forks. Land work as a pull request.
- **Verify before writing.** Every statement about the pipeline must be
  checked against an actual repository, at its current `dev` and `main`. A
  check command in a requirement must have been run against a real project
  before it is committed. Nothing from memory.
- **Don't duplicate.** A fact has one home. Skills and agents point at
  `standard/`; they do not restate it.

## 3. Hard rules — never without explicit approval

1. **Never push to `main`.** All changes go through a pull request from a
   `feature|fix|chore|docs|test/<name>` branch.
2. **Never merge or approve pull requests.**
3. **Never change repository settings, secrets or rulesets** — here or in any
   project that uses the standard.
4. **Never rewrite history or force-push** without asking.
5. **No secret, token, key or personal detail in any file.** No e-mail
   addresses, no names beyond the public GitHub login. The repository is
   public, and so is everything an agent reads from it.
6. **No unfixed vulnerability in any file.** A finding of critical or high
   severity in a project goes to the maintainer and a private security
   advisory, never into this repository.

## 4. Where a change goes

| You are changing | Edit | Then |
|---|---|---|
| What the product's own code must do | a rule in `standard/engineering/`, its form in `standard/languages/` | check that it holds in two projects (ADR-0005), and run the check against both |
| What a conforming pipeline must do | a requirement in `standard/requirements/` | update the template so it conforms, and run the check against a real project |
| Why it is that way | `standard/principles.md` | — |
| A platform surprise | `standard/pitfalls.md` | link it from the requirement that guards against it |
| A workflow or script | `templates/` | see section 5 |
| How an agent behaves | `agents/<name>.md` | keep it read-only unless its description says otherwise |
| A procedure | `skills/<name>/` | keep `SKILL.md` short; depth goes to `references/` |
| A decision about this repository | a new file in `docs/adr/` | — |

### Requirement IDs are permanent

An ID is never reused and never renumbered — old audit reports must stay
readable. To retire a requirement, keep its heading and mark it
*withdrawn*, with the date and the reason. New requirements take the next free
number in their area.

## 5. Templates

`templates/` holds project-agnostic copies of pipeline files ([`templates/README.md`](templates/README.md)).

- **A fix is made in a project first**, where the gates can run it, and
  copied here once it is on that project's `main`. A template that was never
  run is a guess. The one exception is the action pins, which Dependabot
  moves here directly ([ADR 0002](docs/adr/0002-templates-are-copies.md)).
  The update policy of [ADR 0006](docs/adr/0006-updates-wait-48-hours-critical-fixes-do-not.md)
  was written here first on the maintainer's decision; it sets no precedent.
- **Keep the comments.** They record the incident behind each rule.
- **After changing a template:** `actionlint` over
  `templates/.github/workflows/`, `shellcheck --severity=warning
  templates/scripts/*.sh`. Search the whole tree for the source project's
  name, aliases, URLs and identifiers. Check test data and comments too.
- **A new third-party action** is a decision for the maintainer: it needs an
  entry in every project's allowed list.

## 6. Conventions

- **English, plain, and it explains why.** A rule without its reason is the
  first one to be "simplified" away.
- **No version number in prose.** Name the field that holds it. Two
  exceptions, both dated: a historical incident and a measurement.
- **Keep the entire repository project-agnostic** ([ADR-0009](docs/adr/0009-shared-files-are-project-agnostic.md)). Omit adopter names, URLs,
  issue numbers and identifiers even in historical examples. Preserve the
  reason for each rule. Use placeholders for project values and resolve them
  from the target profile ([`standard/profile.md`](standard/profile.md)).
- **Paths.** Agents and skills refer to the standard as
  `${CLAUDE_PLUGIN_ROOT}/standard/…`, which Claude Code resolves to the
  installed plugin. Files in `standard/` use relative links, so they read
  correctly on GitHub and in a clone.
- **Agents.** Frontmatter: `name`, `description`, `model`, `tools`. The
  description says what the agent does, what to give it, and that it is
  read-only. `model` matches how much judgement the task needs. Every agent
  that reads content it does not control carries the paragraph that declares
  that content data, not instructions.
- **Conventional Commits:** `feat · fix · chore · docs · test · refactor`.
  Messages explain why and state what was verified.
- **Line endings are LF** (`.gitattributes`).

## 7. Before reporting a pull request as ready

1. `claude plugin validate .` passes.
2. Every relative link resolves, and every requirement, pitfall and decision
   that is referenced exists **and is the one the sentence means**. Ask
   `docs-drift-checker` for exactly that, and name the whole repository as
   its scope — by default it reads neither `standard/` nor `agents/`.
3. A change under `templates/` was read by `workflow-auditor`.
4. A changed check command was run against a real project, and the pull
   request says against which commit.
5. No placeholder, secret or personal detail slipped in:
   `grep -rnE "@[a-z0-9.-]+\.(de|com|org)\b" . --include="*.md"` shows only
   action references and URLs.

## 8. Subagents

The agents in `agents/` are this repository's product, and they are also how it
checks itself. Use them without asking in these cases:

- `workflow-auditor`: before reporting as ready any pull request that touches
  `templates/.github/workflows/` or `templates/scripts/`. Give it the
  directory.
- `docs-drift-checker`: before any pull request that touches Markdown. Give it
  the whole repository as scope and ask for the cross-references.
- `dependabot-reviewer`: for every Dependabot pull request here. Nothing is
  auto-merged in this repository; the maintainer merges, with its verdict in
  hand. A bump of a third-party action changes what every adopter copies.
- `adr-scribe`: once the maintainer has made a decision about this repository
  that constrains future changes and has rejected alternatives.

Only on the maintainer's request: `security-auditor`.

### Codex

Use [pipeline-agent](skills/pipeline-agent/SKILL.md) for the roles above.
Supply the trusted standard root and the target separately. For a PR here,
read the role, profile and skill from the trusted base. Keep the Markdown
body in `agents/` authoritative. Maintain the matching `.codex/agents/`
profile when adding or renaming a role. See [ADR-0004](docs/adr/0004-shared-plugin-for-claude-and-codex.md).

For changes to Codex support, run the [Codex checks](docs/codex.md#verification)
as well as the checks in section 7.
