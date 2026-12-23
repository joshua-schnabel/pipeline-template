# SRC — Source stage

Everything that judges the tree before an image exists. All of it sits behind
`Source gate`, except the three scanners of `security.yml`, which sit behind
`Security gate`.

### SRC-01 · MUST · Formatting and lints fail the build

- **Check:** `grep -nE "cargo fmt|cargo clippy" $W/ci.yml`
- **Expect:** `cargo fmt --all -- --check` and
  `cargo clippy --all-targets --all-features -- -D warnings -W deprecated`,
  covering the whole workspace.
- **Why:** every warning fails except a deprecation, which a dependency update
  can bring without the code changing — and that must not stop the update.

### SRC-02 · MUST · Tests run with `--locked`, on stable and beta

- **Check:** `grep -nE "cargo (test|check)|rust: \[" $W/ci.yml`
- **Expect:** a matrix of `stable` and `beta`; the test command and the MSRV
  check (`SRC-04`) pass `--locked`.
- **Why:** without `--locked` CI tests a dependency set nobody committed.

### SRC-03 · MUST · `cargo deny` checks advisories, bans, licences and sources

- **Check:** `grep -n "cargo deny" $W/ci.yml`, then locally `cargo deny check`
- **Expect:** all four checks present; locally the command *runs* — a
  configuration error is not a clean scan.
- **Why:** a `deny.toml` using keys a newer cargo-deny had removed failed to
  load, and the gate ran nothing while reporting nothing.

### SRC-04 · MUST · One job builds on the MSRV, read from the manifest

- **Check:** `grep -nA14 "Read the rust-version floor" $W/ci.yml`
- **Expect:** the toolchain comes from `rust-version` in `Cargo.toml`, is
  validated, and feeds `cargo check --workspace --all-targets --locked`.
- **Why:** under edition 2021 Cargo does not refuse a dependency that needs a
  newer compiler. Nothing else in the pipeline builds on the floor.

### SRC-05 · MUST · Coverage has an enforced floor

- **Check:** `grep -n "fail-under-lines" $W/ci.yml .cargo/config.toml`
- **Expect:** `cargo llvm-cov` with `--fail-under-lines <n>` in the workflow,
  and the same number in the local alias. Documents name the flag, not the
  number.
- **Why:** a coverage figure that is only reported goes down.

### SRC-06 · SHOULD · Coverage depends on `check`, not on `test`

- **Check:** `grep -nA4 "^  coverage:" $W/ci.yml | grep needs`
- **Expect:** `needs: check`.
- **Why:** it runs the whole suite itself; waiting for `test` only adds the
  beta leg's duration to the critical path.

### SRC-07 · MUST · The version gate validates a release version, and never skips

- **Check:** `grep -nA60 "^  version-gate:" $W/ci.yml | grep -nE "if:|base_ref|ref_name|SemVer|Cargo.toml|tag|release-version"`
  and `grep -rln "release-version.py" $W/ scripts/`
- **Expect:** in a release context — a pull request whose base is `main`, or a
  push to `main` — the top changelog version is valid SemVer without build
  metadata, short enough for the image tag with its `-dev` suffix, equals
  `[workspace.package].version`, and is greater than every `v*` tag by SemVer
  precedence. Elsewhere the job passes without checking. It has no job-level
  `if:`. The gate, `release-dispatch.yml` and `auto-release-check.sh` order
  versions through one script, `scripts/release-version.py`, which CI tests.
- **Why:** the image is tagged from the changelog while the binary reports the
  manifest version. And a skipped member fails its gate (`GATE-05`). `sort -V`
  is not SemVer precedence (`PIT-40`), and three copies of an ordering drift.

### SRC-08 · MUST · The version is written by one script, into manifest and lockfile together

- **Check:** `grep -rn "set-workspace-version.sh" $W/` and
  `grep -nE '^\s*[a-z_-]+\s*=\s*\{[^}]*path\s*=[^}]*version\s*=' Cargo.toml */Cargo.toml crates/*/Cargo.toml`
- **Expect:** both release workflows call the script; the second command
  prints nothing — path dependencies carry no `version =`.
- **Why:** a version requirement on a path dependency is a second copy of the
  workspace version. Stamping a release left the requirements behind and
  resolution failed before a test ran.

### SRC-09 · MUST · A `deny.toml` suppression carries an expiry the pipeline enforces

- **Check:** `grep -n "ignore = \[" -A12 deny.toml` and `GATE-09`'s step.
- **Expect:** every ignore entry's `reason` starts with
  `expires YYYY-MM-DD`, and the comment above it argues why the code cannot be
  reached in this project's deployment.
- **Why:** cargo-deny accepts only `id` and `reason`. Without the step the date
  is decoration, and a suppression nobody revisits becomes permanent.

### SRC-10 · MUST · ShellCheck, actionlint and Semgrep run on every push and pull request

- **Check:** `sed -n '/^on:/,/^concurrency:/p' $W/security.yml` and
  `grep -nE "shellcheck --severity|actionlint|--config p/" $W/security.yml`
- **Expect:** triggers `push` (all branches), `pull_request`,
  `workflow_dispatch`; `shellcheck --severity=warning scripts/*.sh`;
  actionlint over the workflows; Semgrep with `p/rust` and `p/secrets`,
  blocking on `ERROR`.
- **Why:** these need no build, so feedback arrives before a pull request
  exists — and the scripts and workflows are what hold the credentials.

### SRC-11 · SHOULD · Suppressed Semgrep findings are stripped before the SARIF upload

- **Check:** `grep -n "suppressions" $W/security.yml`
- **Expect:** a step that removes suppressed results from the SARIF file.
- **Why:** code scanning ignores SARIF's `suppressions` property; a reviewed
  `nosemgrep` finding would stay open in the Security tab forever.

### SRC-12 · SHOULD · Fetching the advisory database is retried

- **Check:** `grep -n "cargo-deny-retry.sh\|cargo deny" $W/ci.yml $W/advisories.yml scripts/deny-new-advisories.sh`
  and `grep -n "timeout-minutes" $W/ci.yml $W/advisories.yml $W/lockfile-maintenance.yml`
- **Expect:** every advisories check whose result counts runs through
  `scripts/cargo-deny-retry.sh` (the report-only reruns after a failure, with
  `|| true`, may call `cargo deny` directly): a time limit per attempt, a new attempt only
  after a time-out (any other exit is returned at once), up to three
  attempts, and after a time-out the git lock files in the advisory-database
  clones removed. Each job's `timeout-minutes` leaves room for every attempt
  of every call.
- **Why:** the fetch hung twice in three days in the origin project
  (2026-12-18): once it skipped the whole release stage, once it blocked the
  housekeeping pull request for three days. A rerun passed both times. A
  killed fetch left `.git/shallow.lock` behind, so a plain retry would fail
  at once. A job limit too short for the retries ends the job as cancelled,
  and the script's error never appears.

### SRC-13 · SHOULD · `cargo-deny` floats, pinned tools are cached

- **Check:** `grep -n "cargo install" $W/ci.yml`
- **Expect:** `cargo install cargo-deny --locked` without a version; other
  cargo tools pinned and cached.
- **Why:** cargo-deny on its latest release keeps picking up new advisory
  classes; everything else should not change under the pipeline.
