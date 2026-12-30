---
name: release-watch
description: Watch a running release of a project that follows the pipeline standard from the release pull request to the verified Release, diagnose a failure on the way, and report the outcome. Use when the user says a release is running, was started, should be observed or watched, or asks whether a release went through.
---

# Watch a release through

In Codex, resolve `${CLAUDE_PLUGIN_ROOT}` from this trusted skill's directory
(`../..`). Keep the target project as the working directory.
In Codex, use [pipeline-agent](../pipeline-agent/SKILL.md) to locate
role instructions for both delegated and inline checks.

A release passes through four stages. Watch each to its end, and say plainly
where it stands. You observe and report; the only thing you may restart is a
job that failed for an infrastructure reason, and only if the project's rules
allow it.

```text
1  release-dispatch.yml   opens PR release/vX.Y.Z → main, auto-merge
2  the PR's checks        Source gate · Image gate · Security gate, then the merge
3  ci.yml on main         gates → push → publish → attest → tag
4  release.yml on the tag resolve → test-report, image → github-release → prepare-dev
```

The reasons for this shape are in
`${CLAUDE_PLUGIN_ROOT}/standard/requirements/05-release.md`.

## Steps

1. **Find the release.**
   `gh run list --workflow release-dispatch.yml --limit 3`, and the same for
   `security-release.yml`, whose run contains the dispatch when a security fix is
   released (`AUTO-09`). Then the pull
   request it opened: `gh pr list --base main --state all --limit 3`. Note
   the version.
2. **Stage 1 and 2.** Wait for the dispatch run, then for the pull request's
   checks and its merge:
   `gh pr view <n> --json state,mergedAt,mergeCommit,statusCheckRollup`.
3. **Stage 3.** The `ci.yml` run on `main` for the merge commit:
   `gh run list --workflow ci.yml --branch main --limit 3 --json databaseId,headSha,status,conclusion`.
   Wait with `gh run watch <id> --exit-status`, in the background if you can.
4. **Stage 4.** The `release.yml` run whose branch is the tag `vX.Y.Z`:
   `gh run list --workflow release.yml --limit 3 --json databaseId,headBranch,status,conclusion`.
5. **Verify.** When `release.yml` has finished, run the checks of
   `release-verifier` — as that agent, if the project's rules or the user ask
   for subagents; otherwise its seven checks yourself.
6. **Report**: the version, each stage's result, the verification, and what
   is still open — usually the housekeeping pull request into `dev`, which
   merges by itself.
7. **Sync.** A finished release is the first trigger in
   `${CLAUDE_PLUGIN_ROOT}/standard/sync.md`. Run its short check; if the
   project is behind the standard, go on with the `pipeline-sync` skill.

Wait by watching a run, not by sleeping. Do not poll faster than a run can
change.

## When something fails

1. **Diagnose before touching anything.** Read only the failed step
   (`gh run view <id> --log-failed --job <job>`, through `tail`), or use
   `ci-triage`.
2. **Decide by the class:**

   | Class | Examples | Action |
   |---|---|---|
   | infrastructure | network timeout, rate limit, advisory-database or vulnerability-database download, runner loss | `gh run rerun <id> --failed`, once; say that you did |
   | advisory | a new RUSTSEC id or CVE in strict mode, an expired suppression | stop; the release needs a fix on `dev` first |
   | defect | a test, a lint, a version-gate failure | stop; report file and line |
   | credentials | an app token cannot be minted, a registry login fails | stop; this is the maintainer's |

3. **A gate job only aggregates.** Report the job underneath.
4. **A failure after publication** — `tag`, or anything in `release.yml` — is
   a partial release, not a failed one. The image is out. `release.yml` can be
   started by hand for the existing tag and creates nothing twice; say so, and
   leave starting it to the user unless they asked you to finish the release.

## What you never do

- merge or approve the release pull request, or any other;
- push, move or delete a `v*` tag;
- rerun a job a second time for the same failure — a failure that repeats is
  not infrastructure;
- change a setting, a secret or a ruleset to get past a failure;
- write an unfixed vulnerability's id into an issue, a pull request or a
  commit. Tell the user directly.
