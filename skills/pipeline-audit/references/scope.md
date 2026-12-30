# Which check needs what

An audit has two halves. The split is by what a check reads, so that each half
can run without the other's access.

## Settings half — reads the GitHub API

Needs a token that can read rulesets, environments, secret and variable
names, and Actions settings. Agent: `settings-auditor`.

| Area | Requirements |
|---|---|
| BR | BR-01, BR-05, BR-07 |
| GATE | GATE-01 |
| REL | REL-16, REL-17 |
| CRED | CRED-01, CRED-02, CRED-03, CRED-16, CRED-18, CRED-19 |
| SIG | SIG-01, SIG-05, SIG-06, SIG-07 |
| DEP | DEP-12 |
| MON | MON-06 |
| SET | SET-01 to SET-08 |

`CRED-15` has a half on each side: the workflow files show how actions are
pinned, the API shows whether pinning is enforced. Report one row, with both
pieces of evidence; whichever auditor runs alone reports its half and names
the other as not checked.

`CRED-19` and `SET-07` are facts only the maintainer can confirm. Without that
confirmation they are `UNCLEAR`.

## File half — reads the tree

Needs only the repository at the audited ref. Agent: `conformance-auditor`.

Every other requirement: the rest of `BR`, `GATE`, `REL`, `CRED`, `SIG`,
`DEP`, `MON`, and all of `SRC`, `IMG`, `AUTO`, `DOC`, `CODE`, `SEC`, `TEST`, `CONT`, `ARCH` and the areas of the
project's languages (`RUST`). `RUST-01` to `RUST-03` are read from CI's result; the
language file says when they may be compiled instead.

`DOC-10` also calls the API, but only the standard's public compare endpoint;
it needs no rights on the project and stays in this half. `BR-09` reads the merged
pull requests through the API, which takes no more than read access.

## Requirements with a precondition

| Requirement | Needs | Otherwise |
|---|---|---|
| SIG-05, SIG-06 | at least one release | `N/A` |
| SET-06 | a published image | `N/A` |
| MON-06 | the scheduled workflows on the default branch | `FAIL`, with pitfall `PIT-05` |
| GATE-07 (image half) | a published `:dev` image | passes by construction: everything counts as new |

## The authority

The list above is an index. If it disagrees with the requirement files in
`${CLAUDE_PLUGIN_ROOT}/standard/requirements/`, `engineering/` or `languages/`,
the requirement files are right, and the disagreement is a bug in this file.
