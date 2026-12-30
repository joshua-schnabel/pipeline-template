# GATE — Gates

A gate is a job that runs nothing of its own. It depends on a stage's jobs and
fails unless every one of them reported `success`. Decisions:
[D-01](../principles.md#d-01--three-fan-in-gates-are-the-only-required-checks),
[D-07](../principles.md#d-07--compare-into-the-integration-branch-strict-into-the-release-branch),
[D-13](../principles.md#d-13--the-image-jobs-are-required-even-for-a-documentation-change).

### GATE-01 · MUST · Exactly three checks are required, on both protected branches

- **Check:**
  ```bash
  for id in $(gh api "repos/$R/rulesets" -q '.[]|select(.target=="branch").id'); do
    gh api "repos/$R/rulesets/$id" -q '"\(.name):", (.rules[]
      | select(.type=="required_status_checks")
      | .parameters.required_status_checks[] | "  \(.context) \(.integration_id)")'
  done
  ```
- **Expect:** under each ruleset the same three lines — `Image gate`,
  `Security gate`, `Source gate` — each with integration id `15368` (GitHub
  Actions).
- **Why:** a required list kept by hand drifts from the workflow. A stage
  member listed beside its gate is a second copy of the same fact.

### GATE-02 · MUST · Each gate carries `if: always()` and fails on anything but `success`

- **Check:** `grep -nA4 -E "^  (source|image)-gate:" $W/ci.yml`,
  `grep -nA4 "^  security-gate:" $W/security.yml`, and
  `grep -n 'select(.value.result != "success")' $W/ci.yml $W/security.yml`
- **Expect:** `if: always()` on all three; three matches for the `select`.
- **Why:** without `always()`, a gate whose dependency failed is *skipped*, and
  GitHub counts a skipped required check as satisfied — green in exactly the
  case the gate exists for.

### GATE-03 · MUST · The three gate names are fixed and carry no stage prefix

- **Check:** `grep -nE '^    name: (Source|Image|Security) gate$' $W/ci.yml $W/security.yml`
- **Expect:** three matches, spelled exactly so.
- **Why:** the string appears in the workflow and in the ruleset, which cannot
  see each other. A renamed required check never reports again and blocks every
  pull request.

### GATE-04 · MUST · A stage's membership is written once

- **Check:** `grep -nA8 -E "^  (build|push):" $W/ci.yml | grep "needs:"`
- **Expect:** `build` needs `[source-gate]`; `push` needs `[image-gate]`.
  Neither lists the gate's members.
- **Why:** when `build` re-listed the source jobs, a job wired into one list
  and not the other either gated nothing or blocked after the build started.

### GATE-05 · MUST · A gate's members never skip; jobs that skip are in no gate

- **Check:** read each gate's `needs`, then the `if:` of every job named there:
  `grep -nE "^  [a-z-]+:$|^    (needs|if):" $W/ci.yml $W/security.yml`
- **Expect:** no member of a gate has an `if:` that can evaluate false. The
  version gate runs as a no-op pass outside a release context. `push`,
  `publish`, `attest` and `tag` — push-only — are in no gate.
- **Why:** the gate counts `skipped` as a failure, so a member that skips on a
  pull request fails every pull request.

### GATE-06 · MUST · The gate mode is derived from the target: compare into `dev`, strict elsewhere

- **Check:** `grep -n "(github.base_ref || github.ref_name) == 'dev'" $W/ci.yml`
- **Expect:** two matches, the same expression in both: in `supply-chain` as
  `GATE: ${{ … && 'compare' || 'strict' }}`, and in `scan` as the `if:` of the
  step that scans the base image.
- **Why:** [D-07](../principles.md#d-07--compare-into-the-integration-branch-strict-into-the-release-branch).
  `base_ref` covers pull requests, `ref_name` pushes and dispatches.

### GATE-07 · MUST · In compare mode only what the change adds fails, and a failed base counts as "all new"

- **Check:** `grep -n "deny-new-advisories.sh\|trivy-new-findings.sh" $W/ci.yml`
  and read both scripts' header comments.
- **Expect:** the advisory check runs on the tree and on `HEAD^1`
  (`fetch-depth: 2`); the image scan compares with the published `:dev` image.
  If the base cannot be scanned, every finding is treated as new.
- **Why:** a comparison that passes when its base is missing is a gate that an
  outage switches off.

### GATE-08 · MUST · Bans, licences and sources block in both modes

- **Check:** `grep -n "cargo deny check" $W/ci.yml`
- **Expect:** `cargo deny check bans licenses sources` with no `if:`;
  `cargo deny check advisories` under `env.GATE == 'strict'`.
- **Why:** a change can always fix what it adds there, and nothing published
  later turns them red.

### GATE-09 · MUST · An expired suppression warns in compare mode and fails in strict mode

- **Check:** `grep -nA18 "Check suppression expiries" $W/ci.yml`
- **Expect:** the level is `warning` under `compare`, and the step exits
  non-zero only outside it.
- **Why:** an expiry is a date, not a change. Strict everywhere, it would fail
  every pull request into `dev` on the same morning.

### GATE-10 · MUST · The beta toolchain leg is a canary

- **Check:** `grep -n "continue-on-error: \${{" $W/ci.yml`
- **Expect:** `continue-on-error: ${{ matrix.rust == 'beta' }}` on `test`, and
  on no other job.
- **Why:** it warns of an upcoming toolchain break without gating a merge.

### GATE-11 · SHOULD · Each gate writes its members and their results to the run summary

- **Check:** `grep -n "GITHUB_STEP_SUMMARY" $W/ci.yml $W/security.yml`
- **Expect:** a table written before the verdict in each gate.
- **Why:** a failing stage then says which member failed on the page somebody
  actually reads.

### GATE-12 · SHOULD · Superseded pull-request runs are cancelled; push runs never are

- **Check:** `grep -nA3 "^concurrency:" $W/ci.yml`
- **Expect:** `cancel-in-progress: ${{ github.event_name == 'pull_request' }}`.
- **Why:** a push run may be mid-publish.

### GATE-13 · SHOULD · Job names carry their stage as a prefix

- **Check:** `grep -nE "^    name: " $W/ci.yml $W/security.yml`
- **Expect:** every job except the three gates starts with `Source · `,
  `Image · `, `Release · ` or `Security · `, and the test image's job (`IMG-11`)
  with `Branch · `.
- **Why:** GitHub has no stages; the prefix is what groups the job list.
