# Setup — the maintainer's part

Everything an agent does not do: apps, secrets, environments, rulesets and
repository settings. An agent prepares the files, opens the pull requests and
checks the result; the steps below are a person's.

The order matters. Three things lock a repository out of its own pipeline if
done early: requiring a check that has never reported, restricting tags before
the app has pushed one, and deleting a repository secret before its replacement
is in an environment.

`R` is the repository, `owner/name`.

## 1. Before the first workflow lands

**Branches.** Create `main` first, then `dev` from it. The first branch pushed
to an empty repository becomes its default.

**Settings → General → Pull Requests**

- Allow merge commits: **on**. Allow squash merging: **on**. Allow rebase
  merging: off.
- Allow auto-merge: **on**.
- In your account, not the repository: Settings → Notifications →
  *Participating, @mentions and custom* → **Email**. An update that waits for
  you is assigned to you, and this is what turns that into a mail (`DEP-14`).
- Automatically delete head branches: on.

```bash
gh api -X PATCH "repos/$R" -F allow_merge_commit=true -F allow_squash_merge=true \
  -F allow_rebase_merge=false -F allow_auto_merge=true -F delete_branch_on_merge=true
```

**Settings → General → Releases:** enable **immutable releases**.

**Settings → Actions → General**

- Actions permissions: *Allow `<owner>`, and select non-`<owner>`, actions and
  reusable workflows*; **Allow actions created by GitHub** ticked; *Marketplace
  verified creators* **off**; *Require actions to be pinned to a full-length
  commit SHA* **on**. Allowed list — one entry per third-party action the
  workflows use, with `@*`:

  ```text
  dtolnay/rust-toolchain@*, Swatinem/rust-cache@*, aquasecurity/trivy-action@*, aquasecurity/setup-trivy@*, docker/setup-buildx-action@*, docker/metadata-action@*, docker/login-action@*, docker/build-push-action@*, dependabot/fetch-metadata@*
  ```

  `aquasecurity/setup-trivy` is in no workflow; `trivy-action` calls it.
- Workflow permissions: **Read repository contents and packages**; *Allow
  GitHub Actions to create and approve pull requests* **off**.

**Settings → Code security:** Dependabot security updates **on**; secret
scanning and push protection **on**.

## 2. The two GitHub Apps

Settings (your account) → Developer settings → GitHub Apps → New GitHub App.
Create two; the names become the bot logins.

| | Release app | Maintenance app |
|---|---|---|
| Used by | tag push, release pull request, housekeeping pull request | lockfile, security and binary-pin pull requests and their auto-merge, tool-pin pull request |
| Repository permissions | Contents: **write**, Pull requests: **write** | the same |
| Not granted | Workflows, and everything else | the same |
| Webhook | inactive | inactive |
| Install on | **only this repository** | **only this repository** |

For each: note the **Client ID** (not the numeric App ID), generate a private
key, and keep the `.pem` for step 3. Rotation is a new key on the app's page
and deletion of the old one.

## 3. Environments, secrets and variables

Settings → Environments. Four, none with required reviewers.

| Environment | Deployment rule | Secret | Variable |
|---|---|---|---|
| `registry` | branches `dev`, `main` | `DOCKERHUB_TOKEN` | — |
| `release` | branch `main`; tag `v*.*.*` | `RELEASE_APP_PRIVATE_KEY` | `RELEASE_APP_CLIENT_ID` |
| `release-tag` | branch `main` | `RELEASE_APP_PRIVATE_KEY` | `RELEASE_APP_CLIENT_ID` |
| `maintenance` | branch `main` | `MAINTENANCE_APP_PRIVATE_KEY` | `MAINTENANCE_APP_CLIENT_ID` |

- A private key is the whole `.pem`, `BEGIN` and `END` lines included.
- The release app's key is stored **twice**; rotating it is two updates.
- `DOCKERHUB_TOKEN` is a Docker Hub **access token**, not the password, with
  read, write and **delete**. Create one for this project alone. Only an
  organization access token (paid plan) can be limited to this image's
  repository, so do that if you have one. A personal access token reaches every
  repository of the account; say so in the pipeline document (`SET-07`).

```bash
gh secret set DOCKERHUB_TOKEN -R "$R" --env registry            # paste when asked
gh secret set RELEASE_APP_PRIVATE_KEY -R "$R" --env release     < release-app.pem
gh secret set RELEASE_APP_PRIVATE_KEY -R "$R" --env release-tag < release-app.pem
gh secret set MAINTENANCE_APP_PRIVATE_KEY -R "$R" --env maintenance < maintenance-app.pem
gh variable set RELEASE_APP_CLIENT_ID -R "$R" --env release     --body "<client id>"
gh variable set RELEASE_APP_CLIENT_ID -R "$R" --env release-tag --body "<client id>"
gh variable set MAINTENANCE_APP_CLIENT_ID -R "$R" --env maintenance --body "<client id>"
gh variable set DOCKERHUB_USERNAME -R "$R" --body "<docker hub user>"   # repository level
```

Nothing goes in at repository level except the `DOCKERHUB_USERNAME` variable.
Moving an existing secret: set it in the environment, confirm with
`gh secret list -R "$R" --env <name>`, and only then delete the repository
secret.

## 4. After the gates have reported once

The three gates must have **reported once** before they are required — the
pull request that adds the workflows is enough, and at that point nothing
requires them yet, so it can be merged. When `Source gate`, `Image gate` and
`Security gate` have each reported, add the two branch rulesets —
Settings → Rules → Rulesets → New ruleset → Import a ruleset, with
[`templates/rulesets/dev.json`](../templates/rulesets/dev.json) and
[`main.json`](../templates/rulesets/main.json), or:

```bash
gh api -X POST "repos/$R/rulesets" --input templates/rulesets/dev.json
gh api -X POST "repos/$R/rulesets" --input templates/rulesets/main.json
```

When picking required checks by hand, take exactly the three gates, each
attributed to **GitHub Actions**, and ignore every other name the picker
offers. Then confirm with the check of `GATE-01`.

## 5. After the first image was published

GitHub → Packages → the image → Package settings → change visibility to
**Public**, if the project is public.

## 6. After the first release went through

Only now the tag ruleset — the app has proved it can push the tag before
everything else is locked out. Import
[`templates/rulesets/release-tags.json`](../templates/rulesets/release-tags.json)
after replacing `"actor_id": 0` with the release app's numeric id, or create
it by hand: target `v*`; restrict creations, updates and deletions; bypass
list: the release app only.

## 7. Afterwards

- Run the audit ([`audit.md`](audit.md)); the `SET`, `CRED` and `SIG` checks
  confirm everything above from the API.
- The first weekly cycle runs unattended. Scheduled workflows start only once
  a release has put them on `main`.
- When the watchdog opens its issue, that is the pipeline asking for you.

## 8. The standard's own repository

The repository that holds this standard ships instructions to agents that run
with the maintainer's credentials
([ADR-0001](../docs/adr/0001-agents-and-skills-ship-as-a-plugin.md)). It has no
pipeline, and needs these settings all the same:

- a ruleset on its default branch: pull request required, no bypass, no force
  push, no deletion, signed commits;
- Actions: no workflow needs a secret; keep the token default read-only and
  *create and approve pull requests* off;
- secret scanning and push protection on;
- collaborators: nobody who should not be able to instruct those agents.

## What stays manual, by design

| Event | Why a person |
|---|---|
| A third-party action update, unless it fixes a known vulnerability | it runs beside credentials |
| The weekly tool-pin pull request | the tools run in CI as third-party code |
| Any major bump | it can break the build or the product |
| A minor or major release | the version is a promise to operators |
| A suppression nearing its expiry | extending it needs a new argument |
| A base image moving to another distribution release | not a routine rebuild |
| Rotating the app keys and the registry token | they are the long-lived secrets |
| Re-enabling a workflow GitHub disabled | only the UI or an admin token can |
