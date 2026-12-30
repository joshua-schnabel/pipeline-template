# Building the pipeline

How to bring a project from "no pipeline" to conforming, in an order in which
every step can be verified before the next one depends on it. Steps marked
**maintainer** are in [`setup.md`](setup.md); an agent stops there and hands
over a list.

All work lands as pull requests into `dev` from a `feature/`, `chore/` or
`docs/` branch. Nothing is pushed to a protected branch.

## 0. What the project must already have

The templates assume these; without one, record a deviation in the profile or
create it first.

| Needed | Used by |
|---|---|
| A Cargo workspace; `[workspace.package]` with `version` and `rust-version`; path dependencies without `version =` | version gate, MSRV, version stamp |
| `Cargo.lock` committed | every `--locked` job |
| A `Dockerfile` whose `FROM` lines carry tag and digest | build, Dependabot, automatic release |
| `docker-compose.integration.yml` with health checks for services that need time to start, and `scripts/integration-test.sh` | integration job |
| `CHANGELOG.md` in Keep-a-Changelog shape: `## [Unreleased]` on top, compare links at the bottom | version gate, release, housekeeping |
| `.cargo/config.toml` with aliases for the gate commands, `lint-code` of [`RUST-06`](languages/rust.md) among them | local runs, documentation |
| `main` as default branch and `dev` beside it | everything |

## Versions in the templates

The [templates](../templates/README.md) carry starting pins.
The project owns the versions after adoption. What moves each pin:

| Pin | Moved by |
|---|---|
| Actions (`uses: …@<sha> # vX`) | the project's Dependabot, `github-actions` ecosystem — nothing to do |
| Base images in the project's `Dockerfile` | the project's Dependabot, `docker` ecosystem — nothing to do |
| The Rust toolchain (`toolchain: stable`, the beta leg, the MSRV read from the manifest) | nothing: each run takes the current one |
| `cargo install cargo-deny --locked`, without a version | nothing: it floats on purpose (`SRC-13`) |
| `CARGO_LLVM_COV`, `ACTIONLINT_IMAGE` and `SEMGREP_IMAGE` in `.github/tool-pins.env` | the project's `tool-pins.yml`, as a weekly pull request the maintainer merges (`DEP-13`) — nothing to do once it is in place |
| Version and checksums in `binary-pins.env` | the project's `binary-pins.yml`, which merges a patch or minor by itself (`DEP-17`) |
| The Trivy database tag (`trivy-db:2`) in `TRIVY_DB_REPOSITORY`, `ci.yml`, `image-scan.yml` and `security-updates.yml` | **by hand**, but rarely: it is the database's schema version, and moves only when Trivy announces a new one |
| `shellcheck` in `security.yml` | nothing: it is the runner's, and changes when the runner image does |

Dependabot does not read `container:`, `docker run`, a `cargo install` line
or an environment value (PIT-18). That is why the tool versions sit in
`.github/tool-pins.env`, where `tool-pins.yml` moves them; until that workflow
runs in the project (step 7), they stay at the template's values. The Trivy
database tag is the one pin left to a human.

## 1. Profile and agent rules

1. Copy `templates/pipeline-profile.yml` to `.github/pipeline-profile.yml` and
   fill in every value ([`profile.md`](profile.md)).
2. Merge `templates/.claude/settings.json` into `.claude/settings.json`. Keep
   the `deny` block whole. For Codex, follow the
   [separate setup](../docs/codex.md) before granting credentialed access.
3. Add the five hard rules to `AGENTS.md` (`DOC-03`), and there and in the
   contributor guide that `dev` takes finished work only (`BR-10`).
4. Copy `templates/.gitattributes`.

*Verify:* `DOC-01`, `DOC-03`, `DOC-04`, `BR-10`.

## 2. The gates, without publishing

1. Copy `ci.yml` and `security.yml`, `deny.toml`, `.trivyignore.yaml`,
   `.github/tool-pins.env`, and the scripts they call: `changelog-version.sh`,
   `deny-new-advisories.sh`, `cargo-deny-retry.sh`, `trivy-new-findings.sh`,
   `tool-pins.sh`, `release-version.py` and its test, `test-release-version.py`.
2. Replace the placeholders ([`templates/README.md`](../templates/README.md)).
3. Rewrite the `integration` job's service setup for the project. Keep its
   shape (`IMG-06`).
4. Adjust `deny.toml`: licences the tree actually uses, crates the project
   bans beside the two of `RUST-08`.
5. Run locally: the gate commands, `python3 scripts/test-release-version.py`,
   `shellcheck --severity=warning scripts/*.sh`, `actionlint`, `cargo deny check`.

Before that, add the alias `lint-code` of
[`RUST-06`](languages/rust.md) to `.cargo/config.toml`: `ci.yml` calls it.

On a pull request the `push`, `publish`, `attest` and `tag` jobs skip, so
nothing needs a secret yet. In compare mode the image scan looks for a
published `:dev` image; until one exists, every finding counts as new
(`GATE-07`).

*Verify:* the pull request shows `Source gate`, `Image gate` and
`Security gate`. `GATE-02` to `GATE-13`, `SRC-*`, `IMG-*`.

## 3. **Maintainer:** settings, apps, environments

[`setup.md`](setup.md) steps 1 to 3. Then merge step 2's pull request.

## 4. First publication of `:dev`

The merge into `dev` runs the release stage for the first time: `push`,
`publish`, `attest`.

*Verify:* both registries serve `:dev`; `gh attestation verify` passes for it.
**Maintainer:** [`setup.md`](setup.md) step 4 (branch rulesets) and step 5
(package visibility).

## 5. Dependency updates

1. Copy `dependabot.yml`, `dependabot-auto-merge.yml`, `dev-catchup.yml`,
   `auto-pr.yml`, `action-update.sh`.
2. Remove ecosystems the project does not have.

*Verify:* `BR-02` to `BR-04`, `BR-08`, `DEP-01` to `DEP-07`.

## 6. Release

1. Copy `release.yml`, `release-dispatch.yml` and `set-workspace-version.sh`,
   `reopen-changelog.sh`, `push-signed.sh`, `test-report.sh`,
   `auto-release-check.sh`. Also `binary-pins.env`, `security-release.yml`,
   `security-release-due.sh` and `security-findings.sh`: the last step of
   `dev-catchup.yml` reads the first and starts the second on `main`, and fails
   every hour without them.
2. Replace the placeholders.
3. Write the release runbook the profile names.

Then the first release, started by the **maintainer**: Actions → *Release
(dispatch)* → run on `main` with a bump. The pull request it opens merges by
itself; `ci.yml` on `main` publishes and tags; `release.yml` creates the
Release and the housekeeping pull request.

*Verify:* the checks of `REL-*` and `SIG-04` to `SIG-06`, or the
`release-verifier` agent. **Maintainer:** [`setup.md`](setup.md) step 6 (tag
ruleset).

## 7. Unattended operation

1. Copy `lockfile-maintenance.yml`, `update-lockfile.sh`, `tool-pins.yml`, `advisories.yml`,
   `image-scan.yml`, `watchdog.yml` and `watchdog.sh`, `security-updates.yml` and
   `security-update.sh`, and, if the image downloads a program,
   `binary-pins.yml`, `binary-pins.sh` and the fetch script for that program.
   Populate `binary-pins.env` with verified pins before enabling the workflow.
   The optional Telegraf example uses `fetch-telegraf.sh`.
2. Release once more. Schedules run the default branch's copy, so these
   workflows do nothing until a release contains them.

*Verify:* `MON-*`, `AUTO-*`, `DEP-08` to `DEP-11`, `DEP-13` to `DEP-15`,
`DEP-17`. `DEP-16` only in part. Start each scheduled
workflow once by hand on `main` and read its run.

## 8. Documentation

Write the two remaining documents the profile names — the pipeline's shape and
setup, and every workflow explained — from the project's actual files.
*Verify:* `DOC-02`, `DOC-07`.

## 9. Audit

Add the rule that says when to sync ([`sync.md`](sync.md#when)) to the
project's agent rules (`DOC-11`). Then run the full audit
([`audit.md`](audit.md)) and record the standard's commit under `standard:` in
the profile. From then on the project keeps up by syncing.

## What not to do

- **Do not copy everything and push.** Scheduled jobs then fail for want of
  environments, and required checks that never reported block the repository.
- **Do not rename the three gates.**
- **Do not "simplify" a template** before reading [`pitfalls.md`](pitfalls.md).
  The odd-looking parts are the ones that were learned.
- **Do not add a secret at repository level** to get a job running. A job that
  cannot read its secret is missing `environment:` or running on a ref the
  environment does not admit.
- **Do not work around a maintainer step.** List it and stop.
