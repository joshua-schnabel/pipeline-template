#!/usr/bin/env bash
#
# The weekly full `cargo update`: every crate in the graph to its newest
# release that is at least 48 hours old and builds on `rust-version`.
#
# The wait is Cargo's own. `registry.global-min-publish-age`, stable since
# Rust 1.100, makes the resolver pass over younger releases, which is what
# Dependabot's `cooldown` does for its updates. Until 2026-12 the pull request
# waited in the project instead, for three days.
#
# It is set here and not in .cargo/config.toml, because a developer's build
# and an update that must not wait should not inherit it.
#
# ── Nothing moves backwards ───────────────────────────────────────────────
# With a minimum age set, `cargo update` DOWNGRADES a locked crate that is
# younger: `syn` 3.0.12, out for 21 hours, went back to 3.0.10 in the first
# trial (2026-12-28, Cargo 1.100.1). A release is locked that early only on
# purpose — a fix for a critical vulnerability — and the weekly run would
# quietly take it out again. So a crate that would move backwards is held at
# its locked version and the update is resolved again without it, until
# nothing does.
#
# Usage: scripts/update-lockfile.sh <log file>
#   Run at the workspace root. Rewrites Cargo.lock; the log file receives
#   Cargo's output for the result.

set -euo pipefail

log=${1:?usage: update-lockfile.sh <log file>}

export CARGO_REGISTRY_GLOBAL_MIN_PUBLISH_AGE="48 hours"
# The newest release that builds on `rust-version`, not the newest outright;
# see the MSRV note in lockfile-maintenance.yml.
export CARGO_RESOLVER_INCOMPATIBLE_RUST_VERSIONS=fallback
# The toolchain action sets `always`, and colour codes would hide the lines
# this script and the pull request read out of the log.
export CARGO_TERM_COLOR=never

# An older Cargo ignores the setting without a word, and the wait with it.
version=$(cargo --version)
if ! [[ $version =~ ^cargo\ ([0-9]+)\.([0-9]+)\. ]] \
   || [ "$(( BASH_REMATCH[1] * 1000 + BASH_REMATCH[2] ))" -lt 1100 ]; then
  echo "::error::this needs Cargo 1.100 or newer for the minimum release age, found: $version" >&2
  exit 1
fi

original=$(mktemp)
held=$(mktemp)
trap 'rm -f "$original" "$held"' EXIT
cp Cargo.lock "$original"

# Every crate from a registry, as name@version. Workspace members have no
# `source` line and are not Cargo's to update.
crates() {
  awk '/^\[\[package\]\]/ { name = ""; version = "" }
       /^name = /    { name = $3;    gsub(/"/, "", name) }
       /^version = / { version = $3; gsub(/"/, "", version) }
       /^source = "(registry|sparse)\+/ { print name "@" version }' "$original"
}

resolve() {
  if ! cargo update "$@" > "$log" 2>&1; then
    cat "$log" >&2
    return 1
  fi
}

resolve
while backwards=$(sed -nE 's/^ *Downgrading ([^ ]+) v([^ ]+) -> .*/\1@\2/p' "$log"); [ -n "$backwards" ]; do
  # A crate already held cannot move; if one does, looping would not end.
  if grep -qxFf "$held" <<< "$backwards"; then
    echo "::error::a held crate still moves backwards" >&2
    cat "$log" >&2
    exit 1
  fi
  echo "Held at the locked version, newer than the minimum age allows: $(tr '\n' ' ' <<< "$backwards")"
  printf '%s\n' "$backwards" >> "$held"
  cp "$original" Cargo.lock
  mapfile -t rest < <(crates | grep -vxFf "$held")
  [ "${#rest[@]}" -gt 0 ] || break
  resolve "${rest[@]}"
done

cat "$log"
