# The pipeline standard

A specification for a CI/CD pipeline that keeps a released Rust project current
**without its maintainer**: dependencies are updated, gated, merged, released
and verified unattended, and a human hears about it only when something needs a
decision.

It is written for an agent that has never seen the projects it came from. Plain
Markdown, no tool assumed: every check is a shell command or a file and key to
look at.

## Three uses

| You want to | Start at |
|---|---|
| **Build** the pipeline in a project that does not have it | [`build.md`](build.md) |
| **Audit** an existing pipeline against the standard | [`audit.md`](audit.md) |
| **Sync** a project with what changed in the standard since it last looked | [`sync.md`](sync.md) |

All three rest on the same list of requirements.

## Contents

| File | What it holds |
|---|---|
| [`principles.md`](principles.md) | The goal, the principles, and every design decision with its rejected alternatives |
| [`requirements/`](requirements/) | The numbered checklist, one file per area |
| [`engineering/`](engineering/) | Numbered rules for the product's own code that name no language |
| [`languages/`](languages/) | The same rules in one language, and what checks them there |
| [`pitfalls.md`](pitfalls.md) | Platform behaviour that contradicts a plausible assumption |
| [`setup.md`](setup.md) | What only the maintainer can do: apps, secrets, environments, rulesets |
| [`build.md`](build.md) | The order in which to build, and what each step needs first |
| [`audit.md`](audit.md) | The audit procedure and the report format |
| [`sync.md`](sync.md) | How a project takes up changes to the standard, and when |
| [`profile.md`](profile.md) | The project profile: the names a project supplies |

## The requirements

| Area | Prefix | File |
|---|---|---|
| Branch model | `BR` | [`requirements/01-branch-model.md`](requirements/01-branch-model.md) |
| Gates | `GATE` | [`requirements/02-gates.md`](requirements/02-gates.md) |
| Source stage | `SRC` | [`requirements/03-source.md`](requirements/03-source.md) |
| Image stage | `IMG` | [`requirements/04-image.md`](requirements/04-image.md) |
| Release flow | `REL` | [`requirements/05-release.md`](requirements/05-release.md) |
| Tokens, permissions, environments | `CRED` | [`requirements/06-credentials.md`](requirements/06-credentials.md) |
| Signing and attestation | `SIG` | [`requirements/07-integrity.md`](requirements/07-integrity.md) |
| Dependency updates | `DEP` | [`requirements/08-dependencies.md`](requirements/08-dependencies.md) |
| Watchdog and scheduled scans | `MON` | [`requirements/09-monitoring.md`](requirements/09-monitoring.md) |
| Automatic release | `AUTO` | [`requirements/10-auto-release.md`](requirements/10-auto-release.md) |
| Repository settings | `SET` | [`requirements/11-settings.md`](requirements/11-settings.md) |
| Documentation and agents | `DOC` | [`requirements/12-docs-and-agents.md`](requirements/12-docs-and-agents.md) |
| Code and errors | `CODE` | [`engineering/01-code.md`](engineering/01-code.md) |
| Secrets and data from outside | `SEC` | [`engineering/02-security.md`](engineering/02-security.md) |
| Tests | `TEST` | [`engineering/03-tests.md`](engineering/03-tests.md) |
| The container | `CONT` | [`engineering/04-container.md`](engineering/04-container.md) |
| Architecture principles | `ARCH` | [`engineering/05-architecture.md`](engineering/05-architecture.md) |
| The engineering rules in Rust | `RUST` | [`languages/rust.md`](languages/rust.md) |

The last six are about the code the pipeline builds, not the pipeline. They began on
2026-12-30 and grow with what the projects turn out to share
([ADR-0005](../docs/adr/0005-engineering-rules-join-the-standard.md)).

### How a requirement is written

```text
### REL-02 · MUST · `ci.yml` does not run on tags
- **Check:** the command to run, or the file and key to read
- **Expect:** what a conforming project shows
- **Why:** one sentence, with a link when the reasoning is longer
```

- **The ID is permanent.** A requirement that is withdrawn keeps its number and
  is marked *withdrawn*; numbers are never reused, so an old audit report stays
  readable.
- **Levels.** `MUST`: without it the pipeline is unsafe or does not run
  unattended. `SHOULD`: a conforming project does it or records why not.
  `MAY`: a recommendation.
- **Checks are read-only.** None of them changes a file, a setting, a pull
  request or a run. A check that needs rights the auditor may lack says so,
  and the result is then `UNCLEAR`, not `PASS`.

### Conventions in the checks

```bash
R=$(gh repo view --json nameWithOwner -q .nameWithOwner)   # the audited repository
W=.github/workflows
```

Commands are POSIX shell with `gh`, `git`, `grep` and `jq`; one in
[`languages/rust.md`](languages/rust.md) needs `cargo` with Clippy. Run them in the
project's work tree, on the integration branch unless a requirement says
otherwise. In Git Bash on Windows, prefix a `git show <ref>:<path>` with
`MSYS_NO_PATHCONV=1`.

File and job names are those of [`templates/`](../templates/). A project that
renamed a job conforms if the renamed job does what the requirement says —
except the three gate names, which are a fixed surface (`GATE-03`).

## Scope

The standard describes a **Rust workspace that ships one container image** to
Docker Hub with a mirror on ghcr.io, on GitHub, maintained by one person. A
project that differs — no image, another registry, another language — records
the difference under `deviations` in its [profile](profile.md), and the audit
reports those requirements as `N/A`.

## Where it comes from

The standard was extracted from
[huginn.io](https://github.com/joshua-schnabel/huginn.io), where each rule was
added after the incident it prevents. Dates and issue numbers in the text refer
to that project's history. They are records, not claims about the present.
