# MON — Watchdog and scheduled scans

Principle [P8](../principles.md#principles): silence must mean "all clear".
Decision: [D-16](../principles.md#d-16--one-issue-not-one-mail-per-failure).

A gate runs when something is pushed. An advisory is the one verdict that
changes about a tree nobody touched — so what the gates measure once, these
measure daily.

### MON-01 · MUST · Advisories are checked daily against `dev` and `main`

- **Check:** `grep -nE "cron|ref: \[|cargo deny" $W/advisories.yml`
- **Expect:** a daily schedule plus `workflow_dispatch`; a matrix over
  `[dev, main]`, each checked out by name; `cargo deny check advisories`.
- **Why:** a quiet branch is an unmeasured one. Nine advisories once applied
  to an untouched `dev` before anything said so.

### MON-02 · MUST · The published images are scanned daily

- **Check:** `grep -nE "cron|tag: \[|image-ref|trivyignores|ref:" $W/image-scan.yml`
- **Expect:** daily; `:latest` and `:dev`, per platform, read from the ghcr
  mirror; the blocking pass of `IMG-03`, with the `.trivyignore.yaml` of the
  branch each image came from (`main` for `:latest`, `dev` for `:dev`).
- **Why:** `ci.yml` scans an image once, when it is built. A CVE published
  later, or a fix that makes an unfixable finding fixable, went unseen.

### MON-03 · MUST · One issue reports everything that needs the maintainer

- **Check:** `grep -nE "cron|issues: write|watchdog.sh" $W/watchdog.yml`,
  the header comment of `scripts/watchdog.sh`, and
  `grep -n "newest_job " scripts/watchdog.sh` against
  `grep -c "cron:" $W/*.yml` — every workflow with more than one `cron:`
  has a `newest_job` call per scheduled job that the other schedule skips.
- **Expect:** daily, after the daily scans. One issue labelled
  `watchdog`, assigned to the repository owner: created at the first problem,
  edited in place, commented on when a new problem appears, closed with
  "All clear". It reports at least:
  - an update pull request (Dependabot's, the lockfile's or the tool pins',
    from this repository) open longer than ten days, a release pull request
    into `main` or the housekeeping pull request into `dev` open longer than
    two;
  - the newest push or dispatch run of `ci.yml` or `security.yml` on `dev` or
    `main` that is not green — a cancelled one does not count;
  - a failed newest run of every other scheduled or release workflow;
  - for a workflow with more than one schedule, a failed newest run of each
    scheduled job — the weekly lockfile `cargo update` among them — or none
    in the recent runs. The newest run of the workflow is not enough: a green
    daily run hides a red weekly one from the same morning (`PIT-44`);
  - a workflow GitHub disabled for inactivity;
  - a suppression on `dev` expiring within 21 days.
- **Why:** an edit notifies nobody, a comment does; one issue is read.

### MON-04 · MUST · The watchdog fails closed

- **Check:** `grep -nE "set -e|pipefail|workflows" scripts/watchdog.sh | head` and
  `grep -nA12 "if: failure()" $W/watchdog.yml`
- **Expect:** the workflow list is read first and without a fallback, so an
  API error fails the run. A failed run comments on the issue, or opens it,
  with a link to itself.
- **Why:** an error read as "nothing to report" is the failure this exists to
  prevent.

### MON-05 · MUST · The issue names runs and pull requests, never a vulnerability

- **Check:** read what `scripts/watchdog.sh` writes into the issue body.
- **Expect:** links and names only; no advisory id, CVE id or package name.
- **Why:** issues in a public repository are public before a fix is released.

### MON-06 · MUST · Scheduled workflows are active on the default branch

- **Check:** `gh workflow list -R "$R" --all --json name,state -q '.[]|[.name,.state]|@tsv'`
- **Expect:** every workflow `active`. Then `gh run list -R "$R" --workflow <file> --limit 1`
  for each scheduled one shows a run within its interval.
- **Why:** a schedule runs the default branch's copy of the file, so a new
  schedule does nothing until it has been released; and GitHub disables
  schedules in a public repository after 60 days without activity.

### MON-07 · SHOULD · Schedules are off the hour and in dependency order

- **Check:** `grep -rn "cron:" $W/`
- **Expect:** no minute `0`; the scans run before the watchdog; within the
  week: lockfile update, then its cooldown, then the automatic release.
- **Why:** runs queued on the hour start late, and the watchdog should report
  this morning's scan, not yesterday's.

### MON-08 · SHOULD · A red scheduled run says what to do

- **Check:** `grep -n "What to do" -A4 $W/advisories.yml`
- **Expect:** on failure, a summary page with the findings and the steps for
  that branch. Third-party text — advisory titles — goes to the summary file
  only, never to the log.
- **Why:** a log line starting with `::` is a workflow command.

### MON-09 · MAY · The watchdog has a dry run

- **Check:** `grep -n "dry-run" scripts/watchdog.sh`
- **Expect:** `--dry-run` prints the issue body and changes nothing.
- **Why:** it makes the script testable from a workstation that has GNU
  `date`.

### MON-10 · SHOULD · No step hides a failure

- **Check:** `grep -nE "\| *(tee|grep -q|head)|\$\(.*GITHUB_OUTPUT" $W/*.yml scripts/*.sh`,
  then the `shell:` of each step and the `set` line of each script found.
- **Expect:** a pipe whose first command can fail runs with pipefail
  (`shell: bash` in a step, `set -o pipefail` in a script), or its result is
  checked afterwards. Under pipefail no pipe ends in a reader that stops
  early (`| grep -q`, `| head -1`). A command substitution is assigned before
  it is written to `$GITHUB_OUTPUT`.
- **Why:** the watchdog sees red runs only. A failed `cargo update` behind a
  `tee` once reported "nothing to propose", green, and a lockfile that stops
  moving says nothing (PIT-38). The opposite also happens: `| head -1` under
  pipefail turns a normal run red at random (PIT-39), and a second `grep` in a
  pipe turns it red whenever the first finds nothing (PIT-45).
