# CRED — Tokens, permissions and environments

Principles [P3 to P5](../principles.md#principles). Decisions:
[D-04](../principles.md#d-04--github-apps-not-a-personal-access-token-and-not-github_token),
[D-05](../principles.md#d-05--two-apps-one-for-releases-one-for-maintenance),
[D-06](../principles.md#d-06--secrets-live-in-environments-never-at-repository-level).

Checks that list secrets show **names only**.

## Where secrets live

### CRED-01 · MUST · No secret at repository level, and none for Dependabot

- **Check:** `gh secret list -R "$R" --json name -q '.[].name'` and
  `gh secret list -R "$R" --app dependabot --json name -q '.[].name'`
- **Expect:** both empty.
- **Why:** a repository secret is readable from any branch's copy of a
  workflow. A Dependabot secret is handed to every Dependabot-triggered run.

### CRED-02 · MUST · Four environments, each admitting only the refs its jobs run on

- **Check:**
  ```bash
  for e in registry release release-tag maintenance; do
    echo "$e: $(gh api "repos/$R/environments/$e/deployment-branch-policies" \
      -q '[.branch_policies[]|"\(.name)(\(.type))"]|join(" ")')"
  done
  ```
- **Expect:**

  | Environment | Admits | Secret | Variable |
  |---|---|---|---|
  | `registry` | `dev`, `main` (branches) | `DOCKERHUB_TOKEN` | — |
  | `release` | `main` (branch), `v*.*.*` (tag) | `RELEASE_APP_PRIVATE_KEY` | `RELEASE_APP_CLIENT_ID` |
  | `release-tag` | `main` (branch) | `RELEASE_APP_PRIVATE_KEY` | `RELEASE_APP_CLIENT_ID` |
  | `maintenance` | `main` (branch) | `MAINTENANCE_APP_PRIVATE_KEY` | `MAINTENANCE_APP_CLIENT_ID` |

  Names: `gh secret list -R "$R" --env <name>` and
  `gh variable list -R "$R" --env <name>`.
- **Why:** an environment hands its secrets only to a run on a ref it admits.
  Scheduled runs start from the default branch, so admitting `main` alone
  turns nothing legitimate away.

### CRED-03 · MUST · No environment admits every ref

- **Check:** `gh api "repos/$R/environments" -q '.environments[]|[.name,(.deployment_branch_policy|tostring)]|@tsv'`
- **Expect:** every environment shows `custom_branch_policies: true`. One that
  shows `null` admits every branch: a failure if it holds a secret, an unused
  leftover to remove if it holds none.
- **Why:** an open environment is a repository secret with an extra name.

### CRED-04 · MUST · Every job that reads a secret declares its environment

- **Check:** `grep -nE "secrets\.[A-Z_]+" $W/*.yml | grep -v GITHUB_TOKEN`, then
  the `environment:` of each job found.
- **Expect:** `ci.yml` `push`, `publish` → `registry`; `tag` → `release-tag`;
  `release.yml` `prepare-dev` and `release-dispatch.yml` → `release`;
  `propose` in `lockfile-maintenance.yml`, `tool-pins.yml`,
  `security-updates.yml` and `binary-pins.yml` → `maintenance`. Nothing else
  reads a secret. `security-release.yml` `release` reads none, but passes them
  on to `release-dispatch.yml` with `secrets: inherit` (`PIT-48`).
- **Why:** without `environment:` the job gets no environment secret, and
  the fix that is quickest to reach for is a repository secret.

## Permissions

### CRED-05 · MUST · The workflow default is read-only, and jobs grant what they use

- **Check:** `grep -nE "^permissions:" -A2 $W/*.yml`
- **Expect:** every workflow has a top-level block that is `{}` or grants
  read scopes only — `auto-pr.yml` (`contents: write`) is the one single-job
  exception. Write scopes appear at job level.
- **Why:** a top-level write scope is granted to every job added later.

### CRED-06 · MUST · Third-party code never shares a job with a write credential

- **Check:** for each job that has an `environment:`, a write permission or an
  app token, list its `uses:` and its `run:` commands.
- **Expect:** only `actions/*` and `github/*` actions, and no toolchain that
  executes dependency code (`cargo build`, `cargo test`). The credential-free
  part uploads an artefact; the credentialed part consumes it. Accepted
  exceptions, exactly these:
  - `ci.yml` `publish`: `docker/metadata-action`, `docker/setup-buildx-action`,
    `docker/login-action` beside the registry token and `packages: write` —
    logging in is what the job is for, and it can neither write to the
    repository nor attest.
  - `ci.yml` `scan` and `security.yml` `semgrep`: the scanner beside
    `security-events: write`, for the SARIF upload.
  - `dependabot-auto-merge.yml`: `dependabot/fetch-metadata`, which GitHub
    maintains, beside `contents` and `pull-requests: write`.
- **Why:** `actions/checkout` persists a token and cargo runs every
  dependency's `build.rs`. One credentialed checkout once put a token within
  reach of four third-party actions under a comment saying nothing ran there.

### CRED-07 · MUST · `security-events`, `id-token` and `attestations` are scoped to the jobs that need them

- **Check:** `grep -nE "security-events|id-token|attestations" $W/*.yml`
- **Expect:** `security-events: write` on `ci.yml` `scan` and `security.yml`
  `semgrep` only; `id-token: write` and `attestations: write` on `attest`
  only.
- **Why:** the OIDC token that signs provenance must be out of reach of the
  publishing job's actions.

### CRED-08 · MUST · App tokens are minted late, with explicit permissions

- **Check:** `grep -nA8 "create-github-app-token" $W/*.yml | grep -nE "client-id|permission-"`
- **Expect:** every use passes `client-id` (not the numeric app id) and names
  its `permission-*` inputs: `permission-contents: write` alone for the tag;
  plus `permission-pull-requests: write` where a pull request is opened. The
  step sits directly before the first step that uses the token.
- **Why:** a token narrower than the installation stays narrow if the
  installation grows.

### CRED-09 · MUST · No checkout persists a credential, except the tag job's

- **Check:** `grep -c "actions/checkout@" $W/*.yml` against
  `grep -c "persist-credentials: false" $W/*.yml`
- **Expect:** equal in every file but `ci.yml`, where the difference is one:
  the checkout in `tag`, which takes the app token for the `git push`.
- **Why:** a persisted token is in `.git/config`, readable by everything the
  job runs afterwards.

### CRED-10 · MUST · git never holds a token for a branch push

- **Check:** `grep -rnE "git push" $W/ scripts/`
- **Expect:** one command outside comments: the tag push in `ci.yml`. Every branch the pipeline
  writes goes through `scripts/push-signed.sh` or the Git database API.
- **Why:** `SIG-02`, and a push needs the token in the work tree.

### CRED-11 · MUST · Credentials travel by stdin or a file, never on a command line

- **Check:** `grep -rnE "password-stdin|REGISTRY_AUTH_FILE|--data @-|-K -" $W/ scripts/`
  and `grep -rnE -- "--(dest|src)-creds|-H ['\"]Authorization" $W/ scripts/ | grep -vE ":[0-9]+:\s*#"`
  and `grep -rnE 'jq .*--arg[^|]*\$\{?[A-Z_]*(TOKEN|PASS|SECRET)' $W/ scripts/`
- **Expect:** matches for the first. For the second and third, nothing in a
  workflow or a script a workflow runs with a real credential; a test script
  that sends a throwaway token to a local container is not a finding. `jq`
  reads a credential from the environment (`env.TOKEN`), not from `--arg`
  (`PIT-43`). A token a service returns is checked against its expected form
  before it goes into a `curl -K -` configuration, where a quote or a line
  break would add directives.
- **Why:** `/proc/<pid>/cmdline` is readable by every process on the runner.

## Injection and triggers

### CRED-12 · MUST · No expression carrying outside data inside a `run:` block

- **Check:** run `actionlint` (it reports untrusted expressions in scripts),
  and read every `${{ … }}` inside a `run:`.
- **Expect:** pull-request titles, bodies and branch names, commit messages,
  issue text, artefact contents and outputs derived from them reach a script
  only through `env:`, quoted.
- **Why:** the expression is pasted into the script before the shell sees it.

### CRED-13 · MUST · No trigger that runs with secrets on outside input

- **Check:** `grep -nE "^\s*(pull_request_target|workflow_run|issue_comment):?" $W/*.yml`
- **Expect:** nothing.
- **Why:** each runs the default branch's workflow with its secrets while
  processing content an outsider controls.

### CRED-14 · MUST · Data from another job is validated before it reaches a command

- **Check:** read every step that consumes a downloaded artefact, a job
  output or an API response.
- **Expect:** a strict pattern first: digests `^[0-9a-f]{64}$`, commit ids
  40 hex, tags and versions SemVer, dispatch inputs validated in one place.
- **Why:** an artefact is writable by the job that produced it, which may have
  run third-party code.

## Actions

### CRED-15 · MUST · Every action is pinned to a full commit SHA with a version comment

- **Check:** `grep -rnE "uses: " $W/ | grep -vE "@[0-9a-f]{40} # v"` and
  `gh api "repos/$R/actions/permissions" -q .sha_pinning_required`
- **Expect:** no output except calls of the project's own workflows
  (`uses: ./.github/workflows/…`); `true`.
- **Why:** a tag can be moved. The comment is what Dependabot reads.

### CRED-16 · MUST · Only listed actions may run

- **Check:** `gh api "repos/$R/actions/permissions" -q .allowed_actions` and
  `gh api "repos/$R/actions/permissions/selected-actions"`
- **Expect:** `selected`; `github_owned_allowed: true`,
  `verified_allowed: false`, and `patterns_allowed` naming exactly the
  third-party actions the workflows use — plus `aquasecurity/setup-trivy@*`,
  which appears in no workflow because `trivy-action` calls it.
  Compare with `grep -rhoE "uses: [^@ ]+" $W/ | sort -u`.
- **Why:** SHA pinning fixes which commit runs, not whose code it is.

### CRED-17 · MUST · A write whose follow-up must start a workflow is not made with `GITHUB_TOKEN`

- **Check:** list every push, tag, pull request, retarget, merge and
  auto-merge a workflow makes, with the token it uses.
- **Expect:** the tag, the release pull request, the housekeeping pull request,
  the lockfile, security and binary-pin pull requests and their auto-merge, and
  the tool-pin pull request use an app token. The one
  `GITHUB_TOKEN` case — Dependabot's auto-merge — is covered by
  `dev-catchup.yml` (`DEP-06`).
- **Why:** GitHub starts no workflow from an event `GITHUB_TOKEN` caused,
  except `workflow_dispatch` and `repository_dispatch`.

### CRED-18 · MUST · Actions cannot create or approve pull requests, and the default token is read-only

- **Check:** `gh api "repos/$R/actions/permissions/workflow"`
- **Expect:** `default_workflow_permissions: read`,
  `can_approve_pull_request_reviews: false`.
- **Why:** nothing here needs it, and it closes the path for the day a review
  becomes required.

### CRED-19 · MUST · Two GitHub Apps, installed on this repository only, with two permissions each

- **Check:** the maintainer confirms on each app's settings page; an auditor
  without that access reports `UNCLEAR`.
- **Expect:** a release app and a maintenance app. Each: repository
  permissions **Contents: write** and **Pull requests: write**, nothing else —
  in particular not *Workflows*; installed on **only this repository**;
  webhook inactive.
- **Why:** without *Workflows* a stolen key cannot change the pipeline, and on
  one repository it reaches one repository.
