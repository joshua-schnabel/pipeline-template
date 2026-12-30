# IMG — Image stage

Principle [P2](../principles.md#principles): the bytes that were tested are the
bytes that ship.

### IMG-01 · MUST · The image is built once per architecture, into an artefact

- **Check:** `grep -n "image.tar" $W/ci.yml`
- **Expect:** `build` writes `image.tar` (`outputs: type=docker,dest=…`) and
  uploads it; `scan`, `integration` and `push` read that file. No other job
  builds an image.
- **Why:** when the scanner built its own image, the scanned image was never
  the published one.

### IMG-02 · SHOULD · Each architecture builds and tests on its native runner

- **Check:** `grep -nA8 "matrix:" $W/ci.yml | grep -nE "runner:|platform:"`
- **Expect:** one runner label per platform; no QEMU setup action anywhere.
- **Why:** [D-17](../principles.md#d-17--native-runners-no-emulation).

### IMG-03 · MUST · Trivy runs twice: a full report that never blocks, and a blocking pass

- **Check:** `grep -nE "format:|severity:|ignore-unfixed:|trivyignores:|exit-code:" $W/ci.yml`
- **Expect:** a SARIF pass (`ignore-unfixed: false`, `exit-code: "0"`) uploaded
  to code scanning; a JSON pass on `CRITICAL,HIGH` with `ignore-unfixed: true`
  and `trivyignores: .trivyignore.yaml`, whose verdict a later step decides
  according to the gate mode.
- **Why:** a gate that blocks on findings nobody can act on is a gate that gets
  switched off; a report that hides them is a report nobody trusts.

### IMG-04 · MUST · Only the blocking pass reads the suppression file

- **Check:** `grep -n "trivyignores" $W/ci.yml $W/image-scan.yml`
- **Expect:** the option appears on the blocking pass and on the scan of its
  comparison base — never on the SARIF pass.
- **Why:** a suppressed finding must stay visible in the Security tab.

### IMG-05 · MUST · An image suppression carries an expiry and a reachability argument

- **Check:** `grep -nE "^  - id:|expired_at:|statement:" .trivyignore.yaml`
- **Expect:** every entry has `expired_at` and a `statement`, and the comment
  above it argues — with a date — why the vulnerable code cannot be reached in
  this project's deployment. "Not fixed upstream" alone is not an argument.
- **Why:** a suppression with no expiry is a decision nobody revisits.

### IMG-06 · MUST · The integration test runs against the built artefact

- **Check:** `grep -nE "docker load|--no-build|integration-test.sh" $W/ci.yml`
- **Expect:** `docker load -i …/image.tar`, then compose with `--no-build`,
  then the project's integration script.
- **Why:** a compose file that builds would test a second image.

### IMG-07 · MUST · An SBOM is produced from the artefact

- **Check:** `grep -n "cyclonedx" $W/ci.yml $W/release.yml`
- **Expect:** a CycloneDX SBOM in `scan`, and one generated from the **digest**
  in `release.yml`.
- **Why:** a document about `:x.y.z` names a mutable pointer; one about a
  digest names bytes.

### IMG-08 · MUST · Base images are pinned by tag and digest

- **Check:** `grep -n "^FROM" Dockerfile`
- **Expect:** every `FROM` reads `<image>:<tag>@sha256:<64 hex>`.
- **Why:** the tag tells Dependabot what to propose, the digest fixes what is
  built.

### IMG-09 · MUST · Container images the workflows run are pinned by digest, in the pin file

- **Check:** `grep -nE "container:|docker run" $W/*.yml` and
  `grep -nE "_IMAGE=" .github/tool-pins.env`
- **Expect:** no `container:` image. Every `docker run` takes its image from
  `.github/tool-pins.env` through `scripts/tool-pins.sh get`, and every
  image there reads `<image>:<tag>@sha256:<64 hex>`, the digest of the
  multi-arch index.
- **Why:** Dependabot does not update these references (PIT-18), and an
  untagged image is `:latest`. In the pin file, `tool-pins.yml` moves them
  (`DEP-13`). A `container:` image starts before the job's first step, so it
  could only come from another job's output — `docker run` keeps it simple.

### IMG-10 · SHOULD · A failed vulnerability-database download is retried once from another registry

- **Check:** `grep -n "TRIVY_DB_REPOSITORY" $W/ci.yml $W/image-scan.yml`
- **Expect:** the first scan in `ci.yml`'s `scan` job (the one that fetches
  the database) and the daily scan each have a second attempt that prefers
  another database mirror. The later scans in `scan` reuse the fetched
  database and have none.
- **Why:** rate limits on the default registry are the most frequent
  infrastructure failure of this stage.

### IMG-11 · SHOULD · A branch can publish a test image, on request

- **Check:** read the `workflow_dispatch` inputs of `$W/ci.yml` and the job they
  switch on.
- **Expect:** a run started by hand on a work branch publishes an image only if
  its parameter is set and both gates passed. The tag carries the branch's name,
  so it can be neither `:dev`, `:latest` nor a version. The job has no environment
  and no secret besides `GITHUB_TOKEN`.
- **Template:** job `branch-image` in `ci.yml`, for `feature/`, `fix/` and `chore/`
  branches, to ghcr.io only. Run once in muninn.io (2026-12-30).
- **Why:** an unfinished feature has to be tried out before it reaches `dev`
  (`BR-10`).
