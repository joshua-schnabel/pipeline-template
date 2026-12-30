# REL — Release flow

```text
release-dispatch.yml ──▶ PR release/vX.Y.Z → main (auto-merge, merge commit)
        merge ──▶ ci.yml on main: gates → push → publish → attest → tag
                                                              │ tag push, as the release app
                                                              ▼
        release.yml: resolve → test-report ┐
                             → image ──────┴▶ github-release → prepare-dev
                                                                  │
                                              PR release/prepare-after-vX.Y.Z → dev
```

Decisions:
[D-02](../principles.md#d-02--publishing-is-a-job-in-the-ci-workflow),
[D-03](../principles.md#d-03--the-release-tag-is-the-pipelines-output-not-an-entry-into-it),
[D-15](../principles.md#d-15--a-release-is-a-draft-until-its-assets-are-attached).

### REL-01 · MUST · Publishing jobs run only on a push, or on a dispatch on `dev`

- **Check:** `grep -nA12 -E "^  (push|publish|attest):" $W/ci.yml | grep "if:"`
- **Expect:** each reads
  `github.event_name == 'push' || (github.event_name == 'workflow_dispatch' && github.ref == 'refs/heads/dev')`.
- **Why:** registry credentials are then never reachable from a pull request,
  and a dispatch on another ref runs the gates alone, apart from the
  test image of `IMG-11`.

### REL-02 · MUST · `ci.yml` does not run on tags

- **Check:** `sed -n '/^on:/,/^concurrency:/p' $W/ci.yml | grep -n "tags"`
- **Expect:** no `tags:` key — only the comment explaining its absence.
- **Why:** [D-03](../principles.md#d-03--the-release-tag-is-the-pipelines-output-not-an-entry-into-it).

### REL-03 · MUST · The image is pushed by digest from the artefact, and published without new bytes

- **Check:** `grep -n "skopeo" $W/ci.yml`
- **Expect:** `push` copies the tarball to a staging tag with skopeo and
  records the digest; `publish` assembles the multi-arch manifest from the
  digests, mirrors it with `skopeo copy --all`, and deletes the staging tags.
- **Why:** both registries then carry byte-identical images from one build.

### REL-04 · MUST · `publish` validates what it was handed

- **Check:** `grep -nE '\[0-9a-f\]\{64\}' $W/ci.yml`
- **Expect:** the number of digest files equals the number of platforms and
  each name matches a bare sha256 digest, before either reaches a command.
- **Why:** an artefact is data from another job; its file names end up in a
  registry reference.

### REL-05 · MUST · The tag is pushed by a job of its own, on `main` only, for a new version only

- **Check:** `grep -nA8 "^  tag:" $W/ci.yml`
- **Expect:** `needs: [publish, attest]`,
  `if: github.event_name == 'push' && needs.publish.outputs.create-tag == 'true'`,
  `environment: release-tag`.
- **Why:** a job of its own can have an environment of its own, which is what
  lets a tag ruleset admit one identity. Needing `attest` means no release is
  tagged without provenance.

### REL-06 · MUST · The tag is annotated with the image digest

- **Check:** `grep -n "image-digest" $W/ci.yml $W/release.yml`
- **Expect:** `git tag "$TAG" -m "Release $TAG" -m "image-digest: $DIGEST"`
  after the digest matched `^sha256:[0-9a-f]{64}$`; `release.yml` reads it
  back.
- **Why:** it is the only thing that lets the release workflow prove which
  build it is describing.

### REL-07 · MUST · `release.yml` starts on a `v*.*.*` tag, or by hand with an existing tag

- **Check:** `sed -n '/^on:/,/^permissions:/p' $W/release.yml`
- **Expect:** `push: tags: ["v*.*.*"]` and `workflow_dispatch` with a tag
  input. A `resolve` job validates the tag and every later job reads
  `needs.resolve.outputs.tag` — never `github.ref_name` or `github.sha`.
- **Why:** on a dispatch those two describe the branch the button was pressed
  on, which makes "the tag must be on main" vacuous.

### REL-08 · MUST · The release stops if the registry no longer serves the recorded digest

- **Check:** `grep -nA40 "Resolve and verify the released image digest" $W/release.yml | grep -nE "error|mismatch|exit 1"`
- **Expect:** a mismatch between the tag's digest and what `:x.y.z` resolves
  to fails the job.
- **Why:** otherwise the notes and the SBOM describe an image nobody gated.

### REL-09 · MUST · A tag that is not on `main` is refused

- **Check:** `grep -n "merge-base --is-ancestor" $W/release.yml`
- **Expect:** one check in `github-release`, before the Release is created.
- **Why:** a tag on any other commit would release ungated code.

### REL-10 · MUST · The Release is created as a draft, gets its assets, and is published last

- **Check:** `grep -nE "gh release (create|upload|edit)" $W/release.yml`
- **Expect:** `create … --draft --verify-tag`, uploads with `--clobber`, then
  an `edit` that publishes. A rerun refreshes a draft and leaves a published
  Release alone.
- **Why:** [D-15](../principles.md#d-15--a-release-is-a-draft-until-its-assets-are-attached).

### REL-11 · MUST · The Release carries a test report and an SBOM, produced by jobs that cannot write

- **Check:** `grep -nA7 -E "^  (test-report|image|github-release):" $W/release.yml | grep -nE "contents:|name:"`
- **Expect:** `test-report` and `image` hold `contents: read` and upload
  artefacts; `github-release` holds `contents: write` and only downloads them.
- **Why:** cargo and Trivy are third-party code (`CRED-06`).

### REL-12 · MUST · After a release, `dev` is reopened by an auto-merging pull request

- **Check:** `grep -nE "reopen-changelog.sh|set-workspace-version.sh|push-signed.sh|gh pr (create|merge)|\^\{commit\}|origin/main" $W/release.yml`
- **Expect:** `prepare-dev` merges `main` into a `release/prepare-after-v…`
  branch, reopens `## [Unreleased]` through the script, bumps the workspace
  version, and opens a pull request into `dev` with `gh pr merge --auto --merge`.
  It does so only when the tag's commit is the tip of `main`, checked before
  the app token is minted; for an older tag it leaves a notice and does
  nothing (`PIT-42`).
- **Why:** a clean merge of `main` is not a correct changelog — git files
  entries merged during the release under the released heading. The script
  moves them. `--merge` keeps the ancestry the next release needs.

### REL-13 · MUST · A release is started by one dispatch that chooses the bump

- **Check:** `sed -n '/^on:/,/^permissions:/p' $W/release-dispatch.yml` and
  `grep -nE "ACTOR|OWNER|gh pr merge" $W/release-dispatch.yml`
- **Expect:** `workflow_dispatch` with `bump` ∈ `patch|minor|major`; a first
  step that fails unless the actor is the repository owner; an auto-merging
  pull request into `main` with `--merge`.
- **Why:** the only manual decision is the version number.

### REL-14 · MUST · A release that documents nothing is refused

- **Check:** `grep -niE "unreleased|already exists" $W/release-dispatch.yml`
- **Expect:** an empty `## [Unreleased]` and an existing tag both stop the run.
- **Why:** the changelog is what tells an operator whether to upgrade.

### REL-15 · MUST · Changelog sections are extracted by prefix comparison, never by a regex built from the version

- **Check:** `grep -rn 'substr(' $W/ scripts/` and
  `grep -rnE 'awk[^|]*"[^"]*\\\[[^"]*"' $W/ scripts/`
- **Expect:** `substr($0,1,n) == …` in every extraction; the second command
  finds no dynamic `\[` pattern.
- **Why:** gawk mis-compiles a dynamic regex containing `\[` and `\]`: the
  version's dots open a character class.

### REL-16 · MUST · Release tags can be created, moved and deleted by the release app alone

- **Check:**
  `gh api "repos/$R/rulesets" -q '.[]|select(.target=="tag").id' | while read -r id; do gh api "repos/$R/rulesets/$id" -q '[(.conditions.ref_name.include|join(",")),([.rules[].type]|sort|join(",")),(.bypass_actors|map(.actor_type)|join(","))]|@tsv'; done`
- **Expect:** `refs/tags/v*` · `creation,deletion,non_fast_forward,update` ·
  one `Integration` bypass actor.
- **Why:** a tag push runs `release.yml` from the tagged commit, so anyone able
  to push a tag could push one on a commit carrying an edited workflow.

### REL-17 · MUST · Published Releases are immutable

- **Check:** `gh api "repos/$R/immutable-releases" -q .enabled`
- **Expect:** `true`.
- **Why:** assets and tag of a published Release can then not be replaced, and
  GitHub attests the Release itself.

### REL-18 · SHOULD · `release.yml` can finish a partial release without creating anything twice

- **Check:** `grep -nE "gh release view|--clobber|refs/tags/" $W/release.yml`
- **Expect:** creation is guarded by `gh release view`; uploads clobber. The
  jobs check out `refs/tags/<tag>`, not a bare name a branch could shadow. An
  older tag finishes its Release without touching `dev` (`REL-12`).
- **Why:** a failed run cannot be rerun after 30 days, and a tag pushed by the
  wrong token starts nothing.
