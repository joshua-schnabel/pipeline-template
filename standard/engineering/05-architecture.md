# ARCH — Architecture principles

Principles, not a design: which modules exist is the project's own decision. Form
and admission:
[ADR-0005](../../docs/adr/0005-engineering-rules-join-the-standard.md).

### ARCH-01 · MUST · Dependencies between modules point one way, as documented

- **Check:** the language file's (`RUST-13`), compared with the project's description
  of its architecture.
- **Expect:** no cycle. The documentation names the direction, and the code has the
  same one. The module that holds the shared types depends on none of the others.
- **Why:** a module can then be read, tested and changed without the ones above it.

### ARCH-02 · MUST · Each module has one responsibility, written down

- **Check:** read the module table in the project's architecture description or
  `AGENTS.md`, and compare it with the modules that exist.
- **Expect:** every module is there with one line about its task, and none that no
  longer exists.
- **Why:** where new code belongs is otherwise decided anew each time.

### ARCH-03 · MUST · A decision that constrains later work has a record

- **Check:** `ls docs/adr/`, and read the records' headings. Then look for choices
  the documentation calls deliberate without linking one.
- **Expect:** numbered records with status, date, context, decision, consequences and
  the alternatives that were rejected. A number is never used twice.
- **Why:** without the reason, the next person or agent undoes the decision as an
  apparent mistake.

### ARCH-04 · MUST · A check that failed never reports a healthy value

- **Check:** follow each value the product reports back to the check behind it, and
  read what is reported when that check could not be carried out: an error, a timeout,
  an answer that makes no sense. Find the tests for it.
- **Expect:** the failure is visible as one, and the value is absent or says "failed".
  It is not zero and not a default that looks fine. A last good value is kept only
  with the time it is from beside it. A test covers it.
- **Why:** "0 updates pending" after a failed check cannot be told from good news, and
  no alarm rule can repair that afterwards.

### ARCH-05 · MUST · The configuration is checked completely before work starts

- **Check:** follow the start from reading the configuration to the first connection,
  listener for users or child process.
- **Expect:** an invalid value ends the program before that, with a message that names
  the key, and an exit code other than zero. That holds for values from the
  environment as well as from the file. A port that is taken ends it too.
- **Why:** an error at the start is seen by whoever started it. The same one an hour
  later is seen by nobody.

### ARCH-06 · MUST · The program ends in order when it is asked to

- **Check:** find where the termination signal is handled, and what happens until the
  process ends. Find the test that sends the signal to the built program.
- **Expect:** `SIGTERM` is handled, not only Ctrl+C. Work in progress is finished or
  handed over within a limit of time, and the exit code is zero.
- **Why:** `docker stop` sends `SIGTERM` and kills the process ten seconds later. What
  was not written by then is lost, with every update of the image.

### ARCH-07 · MUST · Liveness speaks about the process alone

- **Check:** read what the liveness endpoint looks at.
- **Expect:** whether the process still works, and nothing about the systems it
  watches or writes to. Those are reported elsewhere, as readiness or as metrics.
- **Why:** a monitor that is restarted because the thing it watches is down is
  missing exactly when it is needed.
