# SIG — Signing and attestation

Decision: [D-12](../principles.md#d-12--commits-are-signed-by-being-created-through-the-api).

### SIG-01 · MUST · Both protected branches require signed commits

- **Check:** `gh api "repos/$R/rulesets" -q '.[]|select(.target=="branch").id' | while read -r id; do gh api "repos/$R/rulesets/$id" -q '[.name,([.rules[].type]|index("required_signatures")!=null)]|@tsv'; done`
- **Expect:** `true` for both.
- **Why:** a merged commit can then be traced to an account or an app.

### SIG-02 · MUST · Pipeline commits are created through the Git database API and verified before the branch moves

- **Check:** `grep -n "verified" scripts/push-signed.sh $W/lockfile-maintenance.yml $W/tool-pins.yml $W/security-updates.yml $W/binary-pins.yml`
- **Expect:** the commit is created with an app token and no author or
  committer of its own; `verification.verified` is read back; the ref is moved
  only when it is `true`.
- **Why:** an unsigned commit opens a pull request whose checks all pass and
  whose merge stays blocked with nothing failing.

### SIG-03 · MUST · No signing key in the pipeline

- **Check:** `grep -rnE "gpg --|signingkey|GPG_[A-Z]|ssh-keygen" $W/ scripts/`, and
  `grep -rhoE "secrets\.[A-Z0-9_]+" $W/ | sort -u` for the secrets the
  workflows read.
- **Expect:** the first command prints nothing. The second lists registry
  and app credentials only; none of them is a key registered on a person's
  account.
- **Why:** such a key makes the pipeline act as that person.

### SIG-04 · MUST · Every published manifest gets signed build provenance

- **Check:** `grep -nA22 "^  attest:" $W/ci.yml`
- **Expect:** a job that runs `actions/attest-build-provenance` for the
  manifest digest `publish` produced and nothing else — no checkout, no
  secret, no environment — with `id-token: write` and `attestations: write`.
  It runs for `:dev` as well.
- **Why:** a registry tag can be overwritten by anyone holding the registry
  token; an image pushed that way has no provenance from this repository.

### SIG-05 · MUST · A released image verifies against the repository, on both registries

- **Check:** with the image names from the [profile](../profile.md) and the
  newest released version `V`:
  ```bash
  gh attestation verify "oci://docker.io/<user>/<image>:$V" --repo "$R" \
    --signer-workflow "$R/.github/workflows/ci.yml" --source-ref refs/heads/main
  gh attestation verify "oci://ghcr.io/<owner>/<image>:$V" --repo "$R" \
    --signer-workflow "$R/.github/workflows/ci.yml" --source-ref refs/heads/main
  ```
- **Expect:** both exit 0, for the same image digest.
- **Why:** the attestation is keyed by digest, so the mirror proves the same
  thing — if it is the same image.

### SIG-06 · MUST · A published Release verifies

- **Check:** `gh release verify "v$V" -R "$R"` and
  `gh release view "v$V" -R "$R" --json isDraft,isImmutable`
- **Expect:** exit 0; `isDraft: false`, `isImmutable: true`.
- **Why:** `REL-17` is a setting; this is its effect on an actual Release.

### SIG-07 · SHOULD · Secret scanning and push protection are on

- **Check:** `gh api "repos/$R" -q '.security_and_analysis|[.secret_scanning.status,.secret_scanning_push_protection.status]|@tsv'`
- **Expect:** `enabled	enabled`.
- **Why:** it catches the one mistake no workflow can undo.
