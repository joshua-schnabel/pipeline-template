# RUST — The engineering rules in Rust

The Rust form of [`../engineering/`](../engineering/), and what checks it. An
audit reads this file when the [profile](../profile.md) lists `rust` under
`languages`.

The checks of `RUST-01` to `RUST-03` are one run of Clippy over the product code.
`--lib --bins` leaves the tests out, which may do all of this:

```bash
cargo clippy --workspace --lib --bins --all-features --locked --keep-going -- \
  -D clippy::unwrap_used -D clippy::expect_used -D clippy::panic \
  -D clippy::unreachable -D clippy::todo -D clippy::unimplemented \
  -D unsafe_code -D clippy::undocumented_unsafe_blocks \
  -D clippy::allow_attributes_without_reason
```

**An auditor reads the result from CI** where CI runs it (`RUST-06`): a green
source gate on the audited commit is the evidence. The run compiles the project,
which executes the `build.rs` of every dependency with the rights of whoever starts
it. An auditor therefore starts it only for the project's own `dev` or `main`, and
only if the caller asked for that. Otherwise the result is `UNCLEAR`. Code behind
`#[cfg(unix)]` is seen only on a Unix target.

An argued exception carries its reason in the attribute, at the statement:

```rust
#[expect(clippy::expect_used, reason = "the semaphore is never closed")]
```

`#[expect(…)]` rather than `#[allow(…)]`: it reports itself once the exception is no
longer needed. The ordinary Clippy run of `SRC-01` accepts it, although it does not
enable these lints. Where a lint fires on one platform only, `#[allow]` is right.

### RUST-01 · MUST · No `unwrap()`, `expect()` or `panic!` outside tests

- **Check:** the run above.
- **Expect:** no finding from `unwrap_used`, `expect_used`, `panic`,
  `unreachable`, `todo` or `unimplemented`. Each exception to one of them states an
  invariant (`CODE-01`). A `panic!` in a `const fn` that is evaluated only at compile
  time is such a case: it fails the build, not the program.
- **Why:** `CODE-01`.

### RUST-02 · MUST · `unsafe` is denied, and each exception has a `// SAFETY:` comment

- **Check:** the run above.
- **Expect:** no finding from `unsafe_code` or `undocumented_unsafe_blocks`.
- **Why:** `CODE-02`.

### RUST-03 · MUST · Every `#[allow]` and `#[expect]` has a reason

- **Check:** the run above, and `grep -rnE '#!?\[(allow|expect)\(' --include='*.rs' .`
  for the tests, which it leaves out. For the whole project:
  `grep -rnE '^\[(workspace\.)?lints|"-A' --include=Cargo.toml --include=config.toml .`
  and `grep -nE -- 'clippy.* -A ' $W/ci.yml`.
- **Expect:** no finding from `allow_attributes_without_reason`. In a test, a
  comment beside the attribute is enough. No `#![allow(…)]` for a whole crate of
  product code, and no lint switched off in a manifest, in the Cargo configuration
  or on CI's command line.
- **Why:** `CODE-03`.

### RUST-04 · MUST · `rustfmt` runs with its defaults

- **Check:** `find . -name target -prune -o \( -name rustfmt.toml -o -name .rustfmt.toml \) -print`
- **Expect:** nothing.
- **Why:** `CODE-04`.

### RUST-05 · SHOULD · Libraries return typed errors, `anyhow` stays in the binary

- **Check:** `grep -rnw anyhow --include='*.rs' .`, without the binary crate and the
  tests.
- **Expect:** nothing. A library crate has an error type of its own, for example
  with `thiserror`.
- **Why:** `CODE-05`.

### RUST-06 · MUST · CI runs these lints

- **Check:** `grep -nE "lint-code|unwrap_used|unsafe_code" $W/ci.yml .cargo/config.toml`
- **Expect:** the run at the top of this file is a step of a job behind the source
  gate, on Linux. Best it calls the local alias (`DOC-09`), so the list of lints
  exists once. Then read the alias and compare it with the run above; if it is
  missing or lacks a lint, that is a `FAIL`.
- **Template:** `ci.yml` (job `check`), which calls the alias `lint-code`. The alias
  goes into the project's `.cargo/config.toml`, in the same pull request as the
  step. A project without a library crate drops `--lib`, which Cargo refuses there:

  ```toml
  [alias]
  lint-code = """clippy --workspace --lib --bins --all-features --locked --keep-going -- \
    -D clippy::unwrap_used -D clippy::expect_used -D clippy::panic \
    -D clippy::unreachable -D clippy::todo -D clippy::unimplemented \
    -D unsafe_code -D clippy::undocumented_unsafe_blocks \
    -D clippy::allow_attributes_without_reason"""
  ```

- **Why:** until 2026-12-30 both projects had `RUST-01` only as a sentence in
  `AGENTS.md`. The code followed it, but a violation would have passed CI.

### RUST-07 · MUST · Every configuration struct denies unknown fields

- **Check:** `grep -rnE -A4 'derive\(.*Deserialize' --include='*.rs' .`
- **Expect:** `#[serde(deny_unknown_fields)]` on every struct the configuration
  file is read into. A struct that picks out single fields instead of being the full
  parse, or an answer of another program, does not need it.
- **Why:** `SEC-06`. Serde ignores an unknown field by default.

### RUST-08 · MUST · OpenSSL is banned in `deny.toml`

- **Check:** `grep -nE '^\s*\{ *(name|crate) = "openssl(-sys)?"' deny.toml`
- **Expect:** both, with a reason. TLS, if the project needs it, is `rustls`.
- **Template:** `deny.toml`.
- **Why:** `SEC-08`. `cargo deny` stops it when a dependency brings it in.

### RUST-09 · MUST · Outside text is escaped before `%` or a message logs it

- **Check:** `grep -rnE '(= *|[(,] *)%[a-z_]' --include='*.rs' .` for the `%` fields, and
  a look at the log messages that insert a value. Follow those that hold text from
  outside, errors that quote it included.
- **Expect:** the field is written `body = ?text`, or the text was escaped before.
- **Why:** `SEC-05`. `tracing-subscriber` writes a `%` field as it is, line breaks and
  escape sequences included. It escapes the message, but not line breaks in it.
  Measured on 2026-12-30.

### RUST-10 · MUST · A `sleep` in a test is the pause of a loop with a deadline

- **Check:** `grep -rnE 'sleep\(' --include='*.rs' .`, and look at those in test code.
- **Expect:** none that a later assertion relies on, except in the two cases
  `TEST-01` names. `tokio::time::timeout` around a receiver or a loop does the same. In a test of time
  itself, `tokio::time::pause` replaces waiting.
- **Why:** `TEST-01`.

### RUST-11 · MUST · Tests that call `set_var` or `set_current_dir` hold a lock

- **Check:** `grep -rnE 'set_var|remove_var|set_current_dir' --include='*.rs' .`
- **Expect:** none, or all of them behind one `Mutex` for the test binary.
- **Why:** `TEST-04`. `cargo test` runs the tests of one binary on parallel threads.

### RUST-12 · SHOULD · Test names are sentences, without `test_` or `should_`

- **Check:** `grep -rnE 'fn (test|should)_' --include='*.rs' .`
- **Expect:** none that is a test. `rejects_an_unknown_key`, not `test_config_2`.
- **Why:** `TEST-05`.

### RUST-13 · MUST · Crates depend on each other in the documented direction

- **Check:** `grep -nE '^<prefix>[a-z-]* *=|^<prefix>[a-z-]*\.workspace' */Cargo.toml crates/*/Cargo.toml`,
  with the prefix the workspace's crates share.
- **Expect:** `ARCH-01`. Cargo refuses a cycle, but not a direction nobody wanted.
  Only the binary crate depends on all others.
- **Why:** `ARCH-01`.

### RUST-14 · MUST · No test returns early for want of something

- **Check:** `grep -rniE 'skip' --include='*.rs' .`, and look for `return` in tests.
- **Expect:** the precondition's absence panics when the variable `CI` is set, or the
  test carries `#[ignore = "<what it needs>"]` and something runs it with
  `--include-ignored`.
- **Why:** `TEST-06`. `cargo test` hides the output of a test that passed, so a
  printed "SKIP" is never seen.
