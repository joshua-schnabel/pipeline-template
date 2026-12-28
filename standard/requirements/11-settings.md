# SET — Repository settings

What the workflows depend on and cannot set themselves. An agent **checks**
these; the maintainer changes them ([`../setup.md`](../setup.md)). Settings
that belong to one area are listed there and only referenced here.

| Setting | Requirement |
|---|---|
| Required checks, both branches | [`GATE-01`](02-gates.md) |
| Merge methods per branch | [`BR-05`](01-branch-model.md) |
| No bypass, no force push, no deletion | [`BR-07`](01-branch-model.md) |
| Signed commits | [`SIG-01`](07-integrity.md) |
| Tag ruleset | [`REL-16`](05-release.md) |
| Immutable releases | [`REL-17`](05-release.md) |
| Environments and their secrets | [`CRED-01` to `CRED-04`](06-credentials.md) |
| Allowed actions, SHA pinning | [`CRED-15`, `CRED-16`](06-credentials.md) |
| Workflow token defaults | [`CRED-18`](06-credentials.md) |
| The two apps | [`CRED-19`](06-credentials.md) |
| Auto-merge, Dependabot security updates | [`DEP-12`](08-dependencies.md) |
| Secret scanning | [`SIG-07`](07-integrity.md) |

### SET-01 · MUST · Pull requests are required, with no approving review

- **Check:**
  `gh api "repos/$R/rulesets" -q '.[]|select(.target=="branch").id' | while read -r id; do gh api "repos/$R/rulesets/$id" -q '[.name,.enforcement,(.rules[]|select(.type=="pull_request").parameters.required_approving_review_count)]|@tsv'; done`
- **Expect:** both rulesets `active`, review count `0`.
- **Why:** in a solo project a required reviewer is a reviewer nobody can be;
  it would block every unattended merge.

### SET-02 · MUST · "Up to date before merging" is on for `main` and off for `dev`

- **Check:**
  `gh api "repos/$R/rulesets" -q '.[]|select(.target=="branch").id' | while read -r id; do gh api "repos/$R/rulesets/$id" -q '[.conditions.ref_name.include[0],(.rules[]|select(.type=="required_status_checks").parameters.strict_required_status_checks_policy)]|@tsv'; done`
- **Expect:** `refs/heads/main	true`, `refs/heads/dev	false`.
- **Why:** [D-18](../principles.md#d-18--up-to-date-before-merging-is-off-on-the-integration-branch).

### SET-03 · MUST · Merge commits and squash merging are both allowed

- **Check:** `gh api "repos/$R" -q '[.allow_merge_commit,.allow_squash_merge]|@tsv'`
- **Expect:** `true	true`.
- **Why:** the branch model uses one of each. With merge commits off, the
  release pull request is opened and its auto-merge is refused.

### SET-04 · SHOULD · Merged branches are deleted automatically

- **Check:** `gh api "repos/$R" -q .delete_branch_on_merge`
- **Expect:** `true`.
- **Why:** the pipeline creates a branch per release and per update.

### SET-05 · MUST · The registry namespace is a repository variable, not a secret

- **Check:** `gh variable list -R "$R" --json name -q '.[].name'`
- **Expect:** `DOCKERHUB_USERNAME` and nothing else. The other variables the
  workflows read (`grep -rhoE "vars\.[A-Z_]+" $W/ | sort -u`) are the app
  client ids, which live in their environments (`CRED-02`).
- **Why:** it is public, and jobs without an environment — the scan of a pull
  request — need it.

### SET-06 · MUST · The mirrored package is public, if the project is

- **Check:** `docker manifest inspect "ghcr.io/<owner>/<image>:latest" > /dev/null`
  without being logged in to ghcr.io — or
  `curl -sI "https://ghcr.io/v2/<owner>/<image>/manifests/latest"` and read the
  status after the anonymous token exchange.
- **Expect:** the manifest is readable anonymously.
- **Why:** a package defaults to private; the daily image scan and every
  operator read the mirror without a login.

### SET-07 · MUST · The registry credential is an access token of this pipeline's own, as narrow as the registry allows

- **Check:** the maintainer confirms; an auditor reports `UNCLEAR`. Then read
  what the project's pipeline document says about the token's reach.
- **Expect:** a Docker Hub access token — not the account password — with
  read, write and delete, used by no other project. An organization access
  token is limited to this image's repository. A personal access token cannot
  be: it reaches every repository of the account, and the pipeline document
  says so.
- **Why:** delete is needed for the staging tags. Docker Hub limits only
  organization access tokens to repositories, and those need a paid plan. With
  a personal one, a stolen token can overwrite or delete the account's other
  images, so the reach is written down, and a token of its own can be revoked
  without stopping another project. `CRED-02` keeps it away from every ref but
  `dev` and `main`; `SIG-04` makes an image pushed with it recognisable.

### SET-08 · SHOULD · No setting the pipeline does not use is left open

- **Check:** `gh api "repos/$R" -q '[.allow_rebase_merge]|@tsv'`,
  `CRED-03` for environments, `SET-05` for variables.
- **Expect:** rebase merging off; no empty environment; no unread variable.
- **Why:** an unused permission is one nobody remembers granting.
