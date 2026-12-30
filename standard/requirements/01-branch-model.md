# BR — Branch model

```text
feature/x ──PR, squash──▶ dev ──PR, merge commit──▶ main ──▶ tag vX.Y.Z
```

Conventions (`R`, `W`) are in [`../README.md`](../README.md#conventions-in-the-checks).

### BR-01 · MUST · Two long-lived branches: `main` releases, `dev` integrates

- **Check:** `gh api "repos/$R" -q .default_branch` and
  `gh api "repos/$R/branches/dev" -q .name`
- **Expect:** `main` and `dev`.
- **Why:** scheduled workflows and security updates follow the default branch,
  so the default has to be the branch whose content is released.

### BR-02 · MUST · Work branches carry a known prefix, and others are deleted

- **Check:** `grep -n "feature|fix|chore|docs|test" $W/auto-pr.yml`
- **Expect:** one step that deletes a pushed branch not matching
  `^(feature|fix|chore|docs|test)/.+`.
- **Why:** the prefix is what the squash commit's type and the reader's
  expectation come from; enforcement by deletion needs no human.

### BR-03 · MUST · The janitor ignores every branch the pipeline itself creates

- **Check:** `sed -n '/branches-ignore/,/^$/p' $W/auto-pr.yml`
- **Expect:** `main`, `dev`, `dependabot/**`, `release/**`, `maintenance/**`.
- **Why:** an app token does start workflows, so without the entry the janitor
  deletes every `maintenance/` and release branch the moment it is pushed.

### BR-04 · MUST · The janitor holds one permission and checks nothing out

- **Check:** `grep -nE "contents:|actions/checkout" $W/auto-pr.yml`
- **Expect:** `contents: write` and no checkout.
- **Why:** deleting a ref is one API call; a checkout would put the branch's
  content next to a write token.

### BR-05 · MUST · `dev` takes squash merges, `main` only merge commits

- **Check:**
  ```bash
  for id in $(gh api "repos/$R/rulesets" -q '.[]|select(.target=="branch").id'); do
    gh api "repos/$R/rulesets/$id" -q '[.conditions.ref_name.include[0],
      (.rules[]|select(.type=="pull_request").parameters.allowed_merge_methods|join(","))]|@tsv'
  done
  ```
- **Expect:** `refs/heads/main` → `merge`; `refs/heads/dev` → `squash,merge`.
- **Why:** `dev → main` is where history is kept. `dev` needs `merge` as well,
  for the one pull request that must keep ancestry: the back-merge of `main`
  after a release (`REL-12`).

### BR-06 · MUST · CI runs on every pull request, whatever its target

- **Check:** `sed -n '/^on:/,/^concurrency:/p' $W/ci.yml | grep -nA3 "pull_request:"`
- **Expect:** `pull_request:` with no `branches:` filter.
- **Why:** scoped to the two protected branches, feature branches had no gate
  and diverged into two different fixes, one of which broke startup.

### BR-07 · MUST · Nobody pushes to `main` or `dev` directly, the maintainer included

- **Check:**
  `gh api "repos/$R/rulesets" -q '.[]|select(.target=="branch").id' | while read -r id; do gh api "repos/$R/rulesets/$id" -q '[.name,(.bypass_actors|length),([.rules[].type]|join(","))]|@tsv'; done`
- **Expect:** bypass count `0` on both; rule types include `pull_request`,
  `deletion` and `non_fast_forward`.
- **Why:** a bypass that exists is a bypass that gets used on a busy day.

### BR-08 · MUST · Every Dependabot ecosystem targets `dev`

- **Check:** `grep -cE "^\s+target-branch: dev" .github/dependabot.yml` against
  `grep -cE "^\s+- package-ecosystem:" .github/dependabot.yml`
- **Expect:** equal counts.
- **Why:** a bump merged into `main` is a change `dev` never saw; the next
  release pull request reverts it silently.

### BR-09 · MUST · `main` changes only through `dev`

- **Check:** `gh pr list -R "$R" --base main --state merged --limit 20 --json number,headRefName,mergedAt -q '.[]|[.number,.headRefName,.mergedAt]|@tsv'`,
  and `grep -n "ref: dev" $W/release-dispatch.yml`.
- **Expect:** every head merged since 2026-12-30, when this was decided, is
  `release/*` or `dev`, and the release branch is cut from
  a checkout of `dev`. No exception for a security fix.
- **Why:** [D-22](../principles.md#d-22--main-changes-only-through-dev-and-dev-takes-finished-work-only).

### BR-10 · MUST · A feature is merged into `dev` when it is finished

- **Check:** `grep -niE "finished" AGENTS.md docs/CONTRIBUTING.md`, or the
  project's equivalents, and read the lines found.
- **Expect:** both say so, and name the way to try out an unfinished feature
  (`IMG-11`).
- **Why:** `dev` is what gets tested and released, and unreleased work on it holds
  every automatic release (`AUTO-03`), a security fix included.
