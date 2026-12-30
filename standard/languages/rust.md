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

It compiles the project, `build.rs` of every dependency included, so run it only
on a project you trust. Code behind `#[cfg(unix)]` is seen only on a Unix target.
If it cannot run, the result is `UNCLEAR`.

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
  for the tests, which it leaves out.
- **Expect:** no finding from `allow_attributes_without_reason`. In a test, a
  comment beside the attribute is enough. No `#![allow(…)]` for a whole crate of
  product code.
- **Why:** `CODE-03`.

### RUST-04 · MUST · `rustfmt` runs with its defaults

- **Check:** `git ls-files | grep -E '(^|/)\.?rustfmt\.toml$'`
- **Expect:** nothing.
- **Why:** `CODE-04`.

### RUST-05 · SHOULD · Libraries return typed errors, `anyhow` stays in the binary

- **Check:** `git grep -nE '\banyhow\b' -- '*.rs'`, without the binary crate and the
  tests.
- **Expect:** nothing. A library crate has an error type of its own, for example
  with `thiserror`.
- **Why:** `CODE-05`.

### RUST-06 · MUST · CI runs these lints

- **Check:** `grep -nE "unwrap_used|unsafe_code" $W/ci.yml .cargo/config.toml`
- **Expect:** the run at the top of this file is a step of a job behind the source
  gate, on Linux, and has a local alias (`DOC-09`).
- **Template:** none yet (2026-12-30). It is built in a project first.
- **Why:** until 2026-12-30 both projects had `RUST-01` only as a sentence in
  `AGENTS.md`. The code followed it, but a violation would have passed CI.
