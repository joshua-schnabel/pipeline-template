# CODE — Code and errors

Rules for the product's own code that name no language. How each one looks in a
language, and what checks it there, is in [`../languages/`](../languages/). Why
they are here: [ADR-0005](../../docs/adr/0005-engineering-rules-join-the-standard.md).

`D` below stands for the directories under `workspace.source_dirs` in the
[profile](../profile.md).

### CODE-01 · MUST · An expected failure is returned, never answered by aborting

- **Check:** the language file's (`RUST-01`).
- **Expect:** product code hands a failure to its caller. It aborts only where the
  condition cannot occur, and a comment at that place says why it cannot. Tests
  may abort.
- **Why:** both projects are supervisors or monitors that run unattended. A
  bad answer from outside must not take down the process that reports it.

### CODE-02 · MUST · Bypassing the language's safety checks is an argued exception

- **Check:** the language file's (`RUST-02`).
- **Expect:** none, or a few places, each with a comment that says why there is no
  safe way and why this use is sound.
- **Why:** the compiler no longer vouches for that code, so somebody has to.

### CODE-03 · MUST · A silenced warning names its reason

- **Check:** the language file's (`RUST-03`).
- **Expect:** a warning is fixed. Where it is silenced instead, that is done at
  the one place it concerns, not for the whole project, with one line of reason.
- **Why:** without the reason nobody can tell later whether it still applies.

### CODE-04 · MUST · Formatting follows the language's standard tool, unconfigured

- **Check:** the language file's (`RUST-04`), and `SRC-01`, which runs the tool.
- **Expect:** no formatter configuration in the project.
- **Why:** the format is then no subject of review, and the same in every project.

### CODE-05 · SHOULD · A library's errors have a type its caller can tell apart

- **Check:** the language file's (`RUST-05`).
- **Expect:** libraries return errors by kind. Only the program's outermost layer
  may reduce them to text.
- **Why:** a caller that gets text cannot decide whether to retry, to report or to
  stop.
