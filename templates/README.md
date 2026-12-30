# Templates

Files to copy into a project that adopts the standard. They are the origin
project's own pipeline files, taken from its `main` after a release, with the
project's names replaced by placeholders. Nothing here runs in this repository:
GitHub only executes workflows under a repository's root `.github/workflows/`.

Taken from the origin project's `main` at commit `adf82b1` (2026-12-23). A
refresh replaces that line with the new commit. `scripts/watchdog.sh` and
`scripts/reopen-changelog.sh` additionally carry one fix each from muninn.io
(December 2026); a refresh keeps them until the origin project has them too.
The action pins move in between: Dependabot proposes their updates once a month
([`.github/dependabot.yml`](../.github/dependabot.yml)), so a pin may be newer
than that commit.

The update policy of [ADR-0006](../docs/adr/0006-updates-wait-48-hours-critical-fixes-do-not.md)
was written here first; muninn.io is adopting it, and none of it has run on a
schedule yet: `update-lockfile.sh`,
`lockfile-maintenance.yml`, the age check and assignment in
`dependabot-auto-merge.yml` and `tool-pins.yml`, the groups and the cooldown in
`dependabot.yml`, the 48 hours in `tool-pins.sh`, and `watchdog.sh` without its
check for a second schedule. A refresh from the origin
project must not undo it.

`security-updates.yml`, `security-release.yml`, the three `security-*.sh`,
`binary-pins.env`, `binary-pins.yml`, `binary-pins.sh`, `fetch-telegraf.sh`, and
what belongs to them in `dev-catchup.yml`, `release-dispatch.yml`,
`auto-release-check.sh` and `watchdog.sh` come from muninn.io (December 2026).
The workflows have run in muninn.io, but had nothing to update or release yet
(2026-12-29): opening their pull request, `fetch-telegraf.sh`, and starting the
release through `release-dispatch.yml` and `auto-release-check.sh` are untested
there. So are `action-update.sh` and its step in `dependabot-auto-merge.yml`
(2026-12-30), which need a Dependabot pull request for an action. The step
`cargo lint-code` in `ci.yml` comes from there too, and has run through a release.

On the maintainer's instruction, the maintenance jobs' checks of the base
commit, lockfile and image pins, the targeted crate update, the scan-only
download, the Distroless lookup and the branch image tag were changed here
first. These changes have had local checks only. For a Distroless image, the
lookup reads the tag in the Dockerfile. A project with a digest-only pin
must set `DISTROLESS_TAG` in `security-updates.yml` and record its deviation
from `IMG-08`. GCR reports the manifest upload time but no tag push time.
Only a critical fix can move that pin automatically. Other fixes need the
maintainer to check the age of the tag.

The order in which to bring them in — and what has to exist before each one can
work — is [`standard/build.md`](../standard/build.md). Copying everything at
once and pushing produces a pipeline that fails in ways that take longer to
read than the build order does.

## What goes where

| Template | Destination in the project | Adjust |
|---|---|---|
| `.github/workflows/*.yml` | `.github/workflows/` | placeholders; the `integration` job in `ci.yml` |
| `.github/dependabot.yml` | `.github/dependabot.yml` | ecosystems the project does not have |
| `binary-pins.env` | repository root | the programs the image downloads; comments only if there are none |
| `.github/tool-pins.env` | `.github/tool-pins.env` | nothing; `tool-pins.yml` moves the values |
| `scripts/*.sh`, `scripts/*.py` | `scripts/` | `__CRATE_PREFIX__` in `auto-release-check.sh`; the parts marked `# TEMPLATE:` |
| `deny.toml` | `deny.toml` | the licence allow-list, the banned crates |
| `.trivyignore.yaml` | `.trivyignore.yaml` | nothing; it starts empty |
| `.gitattributes` | `.gitattributes` | file types the project adds |
| `.claude/settings.json` | `.claude/settings.json` | merge into an existing file; keep the `deny` block whole |
| `pipeline-profile.yml` | `.github/pipeline-profile.yml` | every value |
| `rulesets/*.json` | not committed — imported by the maintainer | the release app's id in `release-tags.json` |

Not provided, because they are the project's own: `Dockerfile`,
`docker-compose.integration.yml`, `scripts/integration-test.sh`, `CHANGELOG.md`,
`.cargo/config.toml` (`ci.yml` calls its alias `lint-code`), and the documents the profile names. What the pipeline
expects of each is in [`standard/build.md`](../standard/build.md).

## Placeholders

Replace every one. `grep -rnE '__[A-Z_]+__' .github scripts` must print nothing
afterwards.

| Placeholder | Meaning | Where |
|---|---|---|
| `__IMAGE_NAME__` | the image's name on both registries, without the namespace; also the prefix of the SBOM asset | `ci.yml`, `release.yml`, `image-scan.yml`, `security-updates.yml`, `security-release.yml` |
| `__PROJECT_TITLE__` | the `org.opencontainers.image.title` label | `ci.yml` |
| `__IMAGE_DESCRIPTION__` | the `org.opencontainers.image.description` label, one line | `ci.yml` |
| `__RELEASE_APP_SLUG__` | the release app's slug, used only as the local git identity before a commit is recreated through the API | `release.yml`, `release-dispatch.yml` |
| `__CRATE_PREFIX__` | prefix shared by the workspace's own crates, so the automatic changelog entry lists dependencies and not the workspace's version bump | `scripts/auto-release-check.sh` |

Nothing validates these values, so keep to what the origin project's literals
were:

- `__IMAGE_NAME__` matches `^[a-z0-9]+([._-][a-z0-9]+)*$` — no `/`, no
  uppercase. It ends up in registry references, in a file name and inside
  double-quoted shell strings.
- `__RELEASE_APP_SLUG__` is the app's slug as GitHub shows it,
  `^[a-z0-9-]+$`, not its display name. It sits inside a double-quoted shell
  string.
- `__PROJECT_TITLE__` and `__IMAGE_DESCRIPTION__` are one line each, without
  `${{`. They end up in a YAML block of image labels, never in a shell.
- `__CRATE_PREFIX__` is used as a regular expression prefix:
  `^<prefix>(-[a-z]+)?` followed by a tab. It must match the workspace's own
  crates and no third-party crate; a prefix such as `tokio` would hide
  `tokio-*` from the automatic changelog entry.
- An unreplaced `__IMAGE_NAME__` fails loudly, because uppercase is not a
  valid image reference. The others would pass silently — the `grep` above is
  the only thing that catches them.

Some places are marked `# TEMPLATE:` instead of carrying a placeholder, because
they need rewriting rather than a name: the binary pin files, the Telegraf and
base image parts of `security-update.sh`, `auto-release-check.sh` and
`security-updates.yml`, the `integration` job in `ci.yml`, and the operating
advice in `release.yml`'s release notes. `grep -rn 'TEMPLATE:'` lists them.

Some comments point into the origin project's documents. Read them as follows:

| A comment says | Here it is |
|---|---|
| `AGENTS.md §6` or "section 6", on the recursion guard or on gawk | [`standard/pitfalls.md`](../standard/pitfalls.md), PIT-01 and PIT-27 |
| `AGENTS.md §7`, on version numbers in prose | requirement `DOC-07` |
| `docs/ci-cd.md`, "Where the secrets live" or "What can reach a credential" | [`standard/requirements/06-credentials.md`](../standard/requirements/06-credentials.md); your own pipeline document should carry the same sections |
| `docs/ci-cd.md` without a section, or "repository settings" | your own pipeline document; the requirements in [`standard/requirements/`](../standard/requirements/) say what it covers |
| `docs/releasing.md` | your release runbook; [`standard/requirements/05-release.md`](../standard/requirements/05-release.md) is the flow it describes |
| `docs/versioning.md` | your project's versioning policy, if it has one |

Comments that name the origin project or one of its issues (`huginn.io#51`) are
records of the incident that produced a rule. Leave them; they are not
placeholders.

## Decisions you take over with the files

Copying a workflow copies the decision behind it. Three are wide enough to
name here; all are argued in [`standard/principles.md`](../standard/principles.md):

- **`release-dispatch.yml` releases by itself every week** when only
  dependencies moved (D-11). Remove the `schedule` trigger to keep releases
  manual.
- **Changes under `.github/`, `.claude/` and `scripts/` ride along** in such a
  release, so an auto-merged action update reaches the release branch's
  credentialed workflows without a human step (requirement `AUTO-08`).
- **`dev`'s scripts run with the release app's key** at the next release,
  because the release jobs check `dev` out. A change merged to `dev` is
  therefore as trusted as one merged to `main`.

## Rulesets

`rulesets/*.json` are in the shape GitHub's *Import a ruleset* accepts
(Settings → Rules → Rulesets → New ruleset → Import a ruleset). They are for
the maintainer: an agent does not change repository settings.

- Every parameter is as GitHub's API returns it for the origin project's
  live rulesets, including those that look like defaults
  (`require_extra_approval_for_unattributed_changes`, an empty
  `required_reviewers`). Leaving one out lets the import pick a default the
  origin project does not have.
- `integration_id` 15368 is GitHub Actions, the same number in every
  repository. It pins each required check to the app that must report it.
- `release-tags.json` carries `"actor_id": 0`. Replace it with the release
  app's numeric id, or add the app to the bypass list in the UI after
  importing.
- Import the two branch rulesets only **after** the three gate jobs have
  reported once; the pull request that adds the workflows is enough. A
  required check that has never reported blocks every pull request. [`standard/setup.md`](../standard/setup.md) has
  the order.

## Keeping a project in step

A project's copy of these files is its own from the moment it is copied, and
will drift. That is by design ([ADR-0002](../docs/adr/0002-templates-are-copies.md)):
the audit in [`standard/audit.md`](../standard/audit.md) is what finds the
drift that matters, by checking requirements rather than diffing files.
What changes here reaches a project through a sync
([`standard/sync.md`](../standard/sync.md),
[ADR-0007](../docs/adr/0007-projects-pull-the-standard.md)), which ports a
template change into the project's own copy.
