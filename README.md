# pipeline-template

A project-agnostic CI/CD standard for Rust workspaces that ship container
images on GitHub. It automates dependency updates, tests and releases and
asks for a maintainer's decision when a change needs review or a gate fails.

The [standard](standard/README.md) defines the requirements. The [templates](templates/README.md)
supply the shared workflow steps. Each project provides its own names in its
[profile](standard/profile.md), its integration tests and its deployment guidance.
The same agents and skills work across projects.

## What you can do with it

| You want to | Read | With Claude Code or Codex |
|---|---|---|
| Understand the pipeline and why it is shaped this way | [`standard/principles.md`](standard/principles.md) | — |
| **Build** the pipeline in a project | [`standard/build.md`](standard/build.md) | skill `pipeline-build` |
| **Audit** a pipeline against the standard | [`standard/audit.md`](standard/audit.md) | skill `pipeline-audit` |
| Set up what only the maintainer can | [`standard/setup.md`](standard/setup.md) | — |
| **Sync** a project with changes to the standard | [`standard/sync.md`](standard/sync.md) | skill `pipeline-sync` |
| Watch a release through | [`standard/requirements/05-release.md`](standard/requirements/05-release.md) | skill `release-watch` |

## Layout

| Path | Holds |
|---|---|
| [`standard/`](standard/) | The specification: principles, decisions, the numbered requirements, engineering rules for the product code, pitfalls, setup, build order, audit procedure. Plain Markdown, no tool assumed. |
| [`templates/`](templates/) | Workflows, scripts, rulesets and configuration to copy into a project. |
| [`agents/`](agents/) | Subagents that audit, verify and review. Reviews only report findings. The ADR writer can create one decision record. |
| [`skills/`](skills/) | Build, audit or sync a pipeline, watch a release or delegate a named review. |
| [`docs/adr/`](docs/adr/) | Decisions about this repository itself. |
| [`.codex/`](.codex/) | Codex role profiles and command rules for this trusted checkout. |
| `.claude-plugin/` | The manifests that make the repository installable as a Claude Code plugin. |
| `.github/` | Dependabot's configuration, which keeps the action pins in `templates/` current. No workflows: nothing here runs. |

## The standard in one paragraph

Two branches: `dev` integrates, `main` releases. Every change is a pull
request, gated by three fan-in checks that are derived from the workflow's own
structure. The image is built once and the same bytes are scanned, tested and
published. Dependency updates arrive from Dependabot and a weekly
`cargo update`, wait until a release is 48 hours old, and merge by themselves
— except major bumps and third-party actions that fix no known vulnerability,
which are assigned to the maintainer. Every Friday a patch release goes out if only dependencies moved
and everything is green. A fix in the lockfile or image starts a release as
soon as it reaches `dev` if the same checks pass. The watchdog reports changes
that hold it back. Critical fixes can skip the wait, except for third-party
actions. Secrets live in environments
that admit protected refs only; writes come from two GitHub Apps with one-hour
tokens; commits are signed by being created through the API. Daily scans watch
what nobody touched, and one issue reports whatever needs a person.

The full list is well over a hundred numbered requirements, each with a check
command and an expected result: [`standard/README.md`](standard/README.md).

## Scope

The standard is written for, and checked against, one kind of project: a
**Rust** Cargo workspace on **GitHub**, released as a multi-arch **container
image** to Docker Hub and ghcr. It has not been applied to anything else, and
it does not claim to fit anything else.

Most of it does not depend on the language. The parts that do:

| Rust-bound | Requirements | Templates |
|---|---|---|
| The source gate: format, lints, tests on stable and beta, MSRV, coverage, `cargo deny` | `GATE-10`, `SRC-01` to `SRC-06`, `SRC-09`, `SRC-12`, `SRC-13`, `DOC-09` (the `.cargo/config.toml` aliases) | `ci.yml` (source stage), `deny.toml`, `deny-new-advisories.sh`, `cargo-deny-retry.sh` |
| The engineering rules' Rust form | `RUST-*` | `ci.yml` (the step `cargo lint-code`), `deny.toml` (the bans of `RUST-08`) |
| The version stamp, into `Cargo.toml` and `Cargo.lock`, and the version order it is checked against | `SRC-07`, `SRC-08` | `set-workspace-version.sh`, `release-version.py`, `test-release-version.py` |
| Dependency updates for crates: Dependabot's `cargo` ecosystem, and the weekly `cargo update` held to the MSRV | the `cargo` part of `DEP-01` and `DEP-03`, `DEP-07` to `DEP-11` | `dependabot.yml` (its `cargo` block), the crate age check in `dependabot-auto-merge.yml`, `lockfile-maintenance.yml`, `update-lockfile.sh` |
| Finding and updating a vulnerable crate; the base image part names no language | the crate part of `DEP-15`, `DEP-16` and `AUTO-09` | `security-findings.sh`, `security-update.sh`, `security-release-due.sh`, `security-updates.yml`, `security-release.yml` |
| The daily RustSec advisory check | `MON-01` | `advisories.yml` |
| The tool pins' lookup for a cargo tool (crates.io); the image pins and the weekly pull request name no language | the `CARGO_LLVM_COV` part of `DEP-13` | `tool-pins.sh`, `tool-pins.env` |
| The automatic release: what counts as "only dependencies moved" (`Cargo.lock`, `FROM` lines, `binary-pins.env`), and the crates its changelog entry lists | `AUTO-03`, `AUTO-05` | `auto-release-check.sh` |

The rest — branch model, gates and their modes, the image path, the release
flow, credentials and environments, signing, Dependabot, the watchdog and the
image scan — names no language. A project in another language would keep that
part and replace the rows above with its own toolchain's equivalents, keeping
each requirement's intent. Until someone has done that against a real project,
the standard has nothing to say about how.

## Using it

### With any agent

Clone the repository, or read it on GitHub, and point the agent at
[`standard/README.md`](standard/README.md). Everything it needs is Markdown and
shell. Where a file says `${CLAUDE_PLUGIN_ROOT}`, read "the root of this
repository".

### With Codex

Follow the [Codex setup and verification guide](docs/codex.md). Both clients
use the same marketplace and role instructions. In a target project ask
Codex to use `pipeline:pipeline-agent` with a role name and scope. The model
and reasoning effort for each role live in [its Codex profile](.codex/agents/).

### With Claude Code

The repository is a plugin and its own marketplace. A project opts in with two
entries in its committed `.claude/settings.json`:

```json
{
  "extraKnownMarketplaces": {
    "pipeline-template": {
      "source": { "source": "github", "repo": "joshua-schnabel/pipeline-template" }
    }
  },
  "enabledPlugins": { "pipeline@pipeline-template": true }
}
```

Each clone then installs it once:

```bash
claude plugin install pipeline@pipeline-template --scope project
```

The agents appear as `pipeline:<name>` and the skills as `/pipeline:<name>`.
Updates come with `claude plugin update pipeline@pipeline-template`, or by
themselves once auto-update is switched on for the marketplace (`/plugin` →
Marketplaces). Why a plugin and not a submodule or a sync job:
[ADR-0001](docs/adr/0001-agents-and-skills-ship-as-a-plugin.md).

A project supplies its own names — image, registries, app logins, document
paths — in one file, [`.github/pipeline-profile.yml`](standard/profile.md).
The shared roles use that profile to resolve names in the target project.

## Agents

| Agent | Does | Claude model |
|---|---|---|
| [`conformance-auditor`](agents/conformance-auditor.md) | Checks a project's pipeline files and product code against every file-based requirement | sonnet |
| [`settings-auditor`](agents/settings-auditor.md) | Checks rulesets, environments, secret names and Actions settings | sonnet |
| [`workflow-auditor`](agents/workflow-auditor.md) | Security review of a change to workflows or the scripts they run | opus |
| [`ci-triage`](agents/ci-triage.md) | Classifies a failed run: infrastructure, flaky, advisory, MSRV, defect | sonnet |
| [`release-verifier`](agents/release-verifier.md) | Verifies a finished release end to end | haiku |
| [`dependabot-reviewer`](agents/dependabot-reviewer.md) | Reviews a Dependabot pull request that is not auto-merged | sonnet |
| [`changelog-guard`](agents/changelog-guard.md) | Checks the changelog after a merge between the two branches | haiku |
| [`suppression-steward`](agents/suppression-steward.md) | Rechecks every vulnerability suppression before it expires | opus |
| [`docs-drift-checker`](agents/docs-drift-checker.md) | Finds documentation that no longer matches the repository | sonnet |
| [`adr-scribe`](agents/adr-scribe.md) | Writes one decision record from a decision the caller describes | sonnet |
| [`security-auditor`](agents/security-auditor.md) | A full security audit pass; expensive, on request only | fable |

## Skills

| Skill | Use it when |
|---|---|
| [`pipeline-agent`](skills/pipeline-agent/SKILL.md) | run a named pipeline role in Codex |
| [`pipeline-build`](skills/pipeline-build/SKILL.md) | a project should get the pipeline, or one of its parts |
| [`pipeline-audit`](skills/pipeline-audit/SKILL.md) | a pipeline should be checked against the standard |
| [`pipeline-sync`](skills/pipeline-sync/SKILL.md) | after a release, or when the project's `standard:` marker is a month behind (`DOC-10`) |
| [`release-watch`](skills/release-watch/SKILL.md) | a release is running and should be followed to the verified Release |

## What an agent never does here or in a project

Push to a protected branch. Merge or approve a pull request. Change repository
settings, secrets or rulesets. Push a release tag. Those are the maintainer's,
and [`standard/setup.md`](standard/setup.md) is the list.

## Contributing

[`AGENTS.md`](AGENTS.md) is the guide, for people and agents alike.
