# TEST — Tests

Rules for the project's own tests. That they run, on which toolchains, and the
floor for coverage are `SRC-02` and `SRC-05`. Form and admission:
[ADR-0005](../../docs/adr/0005-engineering-rules-join-the-standard.md).

### TEST-01 · MUST · A test waits for a condition, not for a time

- **Check:** the language file's (`RUST-10`) for the test code, and
  `grep -rnE '^ *sleep ' scripts/ --include='*test*'` for the test scripts.
- **Expect:** each wait is a loop with a deadline that asks for the condition. A
  fixed wait is allowed in two cases, each with a comment that says so: the test
  shows that something does *not* happen, such as a process that keeps running, or
  the pause is part of what a stand-in sends.
- **Why:** a fixed wait fails on a loaded runner and wastes time on every other one.
  One of 150 ms did, under a parallel build (huginn.io).

### TEST-02 · MUST · No test needs a service outside the project's control

- **Check:** search the test code, the test configurations and the test scripts for
  host names, addresses and image references, and follow those that are connected
  to or looked up while the test runs.
- **Expect:** connections go to the machine itself, to a container the test started
  or to a mock. A name that is only parsed is no finding, best one reserved for it,
  such as `example.com`. Downloading images and tools to set the test up is not
  meant. Where the real service is the thing to be proven, that is a recorded
  deviation.
- **Why:** otherwise somebody else's outage blocks a release.

### TEST-03 · MUST · What depends on the process is tested on the built program

- **Check:** find the tests that start the compiled program, and list what they
  assert.
- **Expect:** at least that it keeps running after the start, that it answers on its
  health endpoint, and that it ends in order when asked to (`ARCH-06`). They run in
  the pipeline (`TEST-06`).
- **Why:** a program whose main function returned at once monitored nothing for
  months while every test passed. The tests ran its code inside their own process,
  which lived on (huginn.io).

### TEST-04 · MUST · Tests that change shared state do not run beside each other

- **Check:** the language file's (`RUST-11`).
- **Expect:** a test that changes the environment, the working directory or another
  thing the whole process shares holds a lock while it does, and restores it. Best
  is a test that passes the value in and needs neither.
- **Why:** test runners use several threads, and the failure then appears in
  whichever other test happened to run.

### TEST-05 · SHOULD · A test's name says what is expected

- **Check:** the language file's (`RUST-12`).
- **Expect:** the name reads as a statement about the behaviour, so that the list of
  failed tests says what is broken.
- **Why:** the name is the first and often the only thing read in a red run.

### TEST-06 · MUST · A test that did not run is not reported as passed

- **Check:** the language file's (`RUST-14`), and the same question for the test
  scripts: what happens when a tool or a service they need is missing.
- **Expect:** a missing precondition fails the test in the pipeline. On a
  developer's machine it may be skipped, but the result says so.
- **Why:** a test that returns early counts as passed. Nobody then notices when the
  pipeline stops providing what it needs.
