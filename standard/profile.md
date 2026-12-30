# The project profile

The standard, the templates and the shared agents name no project. Everything
project-specific an agent needs is in one file in the project:

```text
.github/pipeline-profile.yml
```

No workflow reads it. It holds names — never a secret, a token or a key — and
everything in it is public.

The template to fill in is [`templates/pipeline-profile.yml`](../templates/pipeline-profile.yml).

## Keys

| Key | Type | Meaning |
|---|---|---|
| `standard` | string | Commit of the standard the project was last synced with and audited against; [`sync.md`](sync.md) moves it |
| `image.name` | string | Image name without namespace; also the SBOM asset's prefix |
| `image.title` | string | The image's `org.opencontainers.image.title` |
| `image.description` | string | The image's `org.opencontainers.image.description`, one line |
| `image.dockerhub` | string | `<user>/<image>` on Docker Hub |
| `image.ghcr` | string | `ghcr.io/<owner>/<image>` |
| `image.platforms` | list | Platforms built, e.g. `linux/amd64` |
| `apps.release` | string | Slug of the release app; its commits appear as `<slug>[bot]` |
| `apps.maintenance` | string | Slug of the maintenance app |
| `release.assets` | list | Asset names a Release must carry; `{version}` is replaced |
| `release.housekeeping_branch` | string | Branch of the pull request that reopens `dev`; `{version}` is replaced |
| `workspace.crate_prefix` | string | Prefix shared by the workspace's own crates |
| `workspace.source_dirs` | list | Directories holding non-test code |
| `languages` | list | Languages of the product code; an audit reads `standard/languages/<name>.md` for each and no other |
| `docs.pipeline` | path | The pipeline's shape and repository setup |
| `docs.workflows` | path | Every workflow explained |
| `docs.releasing` | path | The release runbook |
| `docs.roadmap` | path | What is still open, if the project keeps one |
| `docs.security_audit` | path | The audit record, if the project keeps one |
| `docs.adr` | path | The decision records' directory |
| `deviations` | list | Requirements the project deliberately does not meet |

The repository itself is not in the profile. An agent reads it from the work
tree: `gh repo view --json nameWithOwner -q .nameWithOwner`.

## Deviations

```yaml
deviations:
  - id: IMG-02
    reason: "single-architecture image; arm64 is not a deployment target"
    decided: "2026-01-15"
```

- One entry per requirement ID, with a reason a stranger can judge and the
  date it was decided.
- An audit reports a listed requirement as `N/A` and quotes the reason.
- A `MUST` may be listed. The profile is where the project owns that decision
  in public; it is not a way to hide one. A deviation on a `MUST` in `CRED`,
  `SIG` or `GATE` deserves a decision record of its own.
- A deviation that became unnecessary is deleted, not left behind.

## Reading it

Agents read the profile with whatever they have. Without a YAML tool, the keys
are flat enough for `grep`:

```bash
grep -m1 -E '^\s+dockerhub:' .github/pipeline-profile.yml | cut -d'"' -f2
```

An agent that finds no profile says so and asks for the values it needs. It
does not guess an image name or an app's login.
