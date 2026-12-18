# Templates

Files to copy into a project that adopts the standard. They are the origin
project's own pipeline files, taken from its integration branch, with the
project's names replaced by placeholders. Nothing here runs in this repository:
GitHub only executes workflows under a repository's root `.github/workflows/`.

Taken from the origin project's `dev` at commit `e7db05e` (2026-12-18). A
refresh replaces that line with the new commit.

The order in which to bring them in — and what has to exist before each one can
work — is [`standard/build.md`](../standard/build.md). Copying everything at
once and pushing produces a pipeline that fails in ways that take longer to
read than the build order does.

## What goes where

| Template | Destination in the project | Adjust |
|---|---|---|
| `.github/workflows/*.yml` | `.github/workflows/` | placeholders; the `integration` job in `ci.yml` |
| `.github/dependabot.yml` | `.github/dependabot.yml` | ecosystems the project does not have |
| `scripts/*.sh` | `scripts/` | `__CRATE_PREFIX__` in `auto-release-check.sh` |
| `deny.toml` | `deny.toml` | the licence allow-list, the banned crates |
| `.trivyignore.yaml` | `.trivyignore.yaml` | nothing; it starts empty |
| `.gitattributes` | `.gitattributes` | file types the project adds |
| `.claude/settings.json` | `.claude/settings.json` | merge into an existing file; keep the `deny` block whole |
| `pipeline-profile.yml` | `.github/pipeline-profile.yml` | every value |
| `rulesets/*.json` | not committed — imported by the maintainer | the release app's id in `release-tags.json` |

Not provided, because they are the project's own: `Dockerfile`,
`docker-compose.integration.yml`, `scripts/integration-test.sh`, `CHANGELOG.md`,
`.cargo/config.toml`, and the documents the profile names. What the pipeline
expects of each is in [`standard/build.md`](../standard/build.md).

## Placeholders

Replace every one. `grep -rnE '__[A-Z_]+__' .github scripts` must print nothing
afterwards.

| Placeholder | Meaning | Where |
|---|---|---|
| `__IMAGE_NAME__` | the image's name on both registries, without the namespace; also the prefix of the SBOM asset | `ci.yml`, `release.yml`, `image-scan.yml` |
| `__PROJECT_TITLE__` | the `org.opencontainers.image.title` label | `ci.yml` |
| `__RELEASE_APP_SLUG__` | the release app's slug, used only as the local git identity before a commit is recreated through the API | `release.yml`, `release-dispatch.yml` |
| `__CRATE_PREFIX__` | prefix shared by the workspace's own crates, so the automatic changelog entry lists dependencies and not the workspace's version bump | `scripts/auto-release-check.sh` |

Comments that name the origin project or one of its issues (`huginn.io#51`) are
records of the incident that produced a rule. Leave them; they are not
placeholders.

## Rulesets

`rulesets/*.json` are in the shape GitHub's *Import a ruleset* accepts
(Settings → Rules → Rulesets → New ruleset → Import a ruleset). They are for
the maintainer: an agent does not change repository settings.

- `integration_id` 15368 is GitHub Actions, the same number in every
  repository. It pins each required check to the app that must report it.
- `release-tags.json` carries `"actor_id": 0`. Replace it with the release
  app's numeric id, or add the app to the bypass list in the UI after
  importing.
- Import the two branch rulesets only **after** the three gate jobs have
  reported once on the default branch. A required check that has never reported
  blocks every pull request. [`standard/setup.md`](../standard/setup.md) has
  the order.

## Keeping a project in step

A project's copy of these files is its own from the moment it is copied, and
will drift. That is by design ([ADR-0002](../docs/adr/0002-templates-are-copies.md)):
the audit in [`standard/audit.md`](../standard/audit.md) is what finds the
drift that matters, by checking requirements rather than diffing files.
