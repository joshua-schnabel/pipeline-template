# Keeping a project in step with the standard

Fixes reach the standard from the projects
([ADR-0002](../docs/adr/0002-templates-are-copies.md)). This file is the other
direction: how a project takes what changed in the standard since it last
looked — new or sharpened requirements, template fixes that came from another
project, changes the maintainer made here first — and how often that happens.
The decision behind it is [ADR-0007](../docs/adr/0007-projects-pull-the-standard.md).

A sync **proposes**. Its result is one pull request into the project's
integration branch, which passes the project's own gates like any other change.

## The marker

The profile's `standard:` key ([`profile.md`](profile.md)) holds the commit of
this repository the project was last synced with and audited against. Every
sync starts from it and ends by moving it.

The repository to compare with is the `repository` in the plugin's manifest,
`${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json`; a reader without the plugin
takes the repository this file is read from.

## When

An agent working in a project runs a sync, without being asked:

- **after every release** of the project, once the release is verified;
- **when the marker is more than 30 days behind** — `DOC-10` fails, in an audit
  or in the short check below;
- **when the maintainer says the standard changed**, or asks to bring the
  project up to date.

The short check costs one public API call, so it can run at the start of any
pipeline work:

```bash
R=$(jq -r .repository "${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json" | sed 's|https://github.com/||')
B=$(grep -m1 -E '^standard:' .github/pipeline-profile.yml | cut -d'"' -f2)
gh api "repos/$R/compare/$B...main" \
  -q '"status=\(.status) ahead=\(.ahead_by) oldest=\(.commits[0].commit.committer.date)"'
```

`identical` means there is nothing to do. `ahead` means there is, and `oldest`
says since when. Anything else — `diverged`, `behind`, an error — means the
marker does not name a commit on `main`; report it instead of guessing one.

The project's agent rules say this in their own words (`DOC-11`). A paragraph
that does:

> **Pipeline standard.** After every release, whenever
> `.github/pipeline-profile.yml`'s `standard:` is more than 30 days behind
> pipeline-template's `main`, and when the maintainer says the standard
> changed, run the `pipeline-sync` skill. It proposes one pull request and
> moves the marker.

## Procedure

1. **Read the project's own rules first.** `AGENTS.md`, `CLAUDE.md`. Where they
   are stricter than this file, they win.
2. **Fix the target.** `T` is the commit `main` points at now. Every later step
   uses `T`, not `main`, so a merge here during the sync changes nothing.
3. **Bring the plugin to `T`.** Agents and skills reach the project through the
   plugin ([ADR-0001](../docs/adr/0001-agents-and-skills-ship-as-a-plugin.md)),
   not through the sync. If the installed copy is older, ask the user to run
   the update for their client. In Claude Code use
   `claude plugin update pipeline@pipeline-template`. In Codex follow the
   [installation steps](../docs/codex.md#install) from the trusted checkout
   at `T`. Start a new session and verify the installed files before continuing.
4. **List what changed.** Read the changes between the marker `B` and `T`,
   from a clone in a scratch directory or through the API:

   ```bash
   gh api "repos/$R/compare/$B...$T" -q '.commits[] | .sha[:7] + " " + (.commit.message | split("\n")[0])'
   git -C <clone> diff --stat "$B" "$T" -- standard templates docs
   ```

   Read each commit message: they say why, and whether the change was taken
   from a project.
5. **Sort every change into one of these kinds**, and handle each:

   | Kind | Where | What to do |
   |---|---|---|
   | requirement | `standard/requirements/`, `standard/engineering/`, `standard/languages/` for the project's languages | run the check of each added or changed requirement against the project; a `FAIL` is work for step 6 or an open item |
   | template | `templates/` | port it, step 6 |
   | maintainer step | `standard/setup.md` | do nothing; list the new step for the maintainer, as [`build.md`](build.md) does |
   | profile | `standard/profile.md` | a new key: add it to the project's profile with the project's value |
   | background | `principles.md`, `pitfalls.md`, `build.md`, `audit.md`, `sync.md`, `standard/README.md`, `docs/` | read it; it acts only through a requirement or a template. A change to `sync.md` itself applies from the next sync |

   A requirement that is now *withdrawn* stops being checked. A deviation in
   the profile whose requirement changed is read again: if the change makes it
   unnecessary, delete it in the same pull request
   ([`profile.md`](profile.md#deviations)).
6. **Port template changes, hunk by hunk.**
   - First check whether the project already has the change. A template fix
     that was taken *from* this project is already there. For a file at the
     same path (below), `git apply -p2 --check -R <patch>` succeeding in the
     project means every hunk is present; otherwise grep for a hunk's added
     lines. Present: move on.
   - Otherwise find the file's destination in the table *What goes where* of
     [`templates/README.md`](../templates/README.md). Not every template is
     copied to the same path, and some are not copied at all:
     - **same path under `templates/`** — workflows, `dependabot.yml`,
       `tool-pins.env`, scripts, `deny.toml`, `.trivyignore.yaml`,
       `.gitattributes`: take one file's diff from the clone and apply it in
       the project,

       ```bash
       git -C <clone> diff "$B" "$T" -- templates/<path> > <scratch>/<name>.patch
       git apply -p2 --reject <scratch>/<name>.patch   # in the project
       ```

       one file at a time. A non-zero exit means something did not apply:
       read the message as well as any `.rej` file, port the rest by hand,
       and delete the `.rej` files. A hunk whose context holds a placeholder
       will not apply; port it by hand, with the names from the profile;
     - **`binary-pins.env`** — keep the project's verified versions and
       checksums. Port any changes to the format by hand.
     - **`.claude/settings.json`** — merge by hand into the project's file;
       keep its `deny` block whole;
     - **`pipeline-profile.yml`** — a new key is added to the project's
       `.github/pipeline-profile.yml` with the project's value;
     - **`rulesets/*.json`** — not in the project; a change is a maintainer
       step;
     - **`templates/README.md`** — background.
   - Keep project-specific fixtures, readiness checks and release advice.
     When a template drops an example, check the project's replacement by hand.
   - A project file that differs from the template on purpose (its own
     integration job, a recorded deviation) keeps its difference. Port the
     intent, not the bytes.
   - `grep -rnE '__[A-Z_]+__' .github scripts` must print nothing afterwards.
7. **Verify** as the project's rules say for a pipeline change — its local
   gates, `actionlint`, `shellcheck`, and its workflow review agent
   (`workflow-auditor`) for any change under `.github/workflows/` or `scripts/`.
8. **Move the marker** to `T` in the same pull request, and add a changelog
   entry if the project records pipeline changes there.
9. **Open one pull request** into the integration branch. Its description
   lists every change from step 5 with what happened to it: ported, already
   present, not applicable (and why), or open. Open items stay visible without
   a list of their own: the next audit reports them as `FAIL`.
10. **Hand over.** Tell the user the pull request, the open items, and the
    maintainer steps from `setup.md` that are now due, in that file's order.

## What a sync never does

- push to the integration or release branch, merge or approve the pull
  request, or push a tag;
- change a setting, a ruleset, an environment, a secret or an app — those
  are listed for the maintainer;
- add a dependency or a third-party action without asking;
- overwrite a project file with its template wholesale, or drop a part of
  the project's file because the template does not have it;
- move the marker past a commit it has not read, or to `main` instead of `T`.
