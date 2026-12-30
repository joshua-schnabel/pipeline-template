# SEC — Secrets and data from outside

Rules for the product's own code. The pipeline's secrets are `CRED`, commits are
`SIG`. Form and admission: [ADR-0005](../../docs/adr/0005-engineering-rules-join-the-standard.md).

A *secret* is a value that gives access: a password, a token, a private key.

### SEC-01 · MUST · A secret is configured as a file path, never as a value

- **Check:** list the configuration's keys, environment variables and
  command-line options whose name holds `password`, `token`, `secret` or `key`, and
  those that take a URL, and read what each one takes.
- **Expect:** each takes a path. No configuration key, variable or option takes
  the value. A user name or password inside a URL is refused, or at least warned
  about and masked wherever the URL is shown. The project's documentation says so. A password in a compose file for
  a test that is destroyed with its containers is not a finding.
- **Why:** an environment variable is shown by `docker inspect`, inherited by
  every child process and readable in `/proc`. A value in the configuration ends up
  in version control.

### SEC-02 · MUST · A missing, unreadable or empty secret file stops the start

- **Check:** read the function that loads a secret, and find the tests for the
  missing and the empty file. Private keys count, also when only their path is
  handed on to another program.
- **Expect:** all three are errors, never "no secret configured". Both tests exist.
- **Why:** an empty token file was once accepted as an empty token (huginn.io). The
  process looked healthy and lost all of its data.

### SEC-03 · MUST · A secret appears in no output

- **Check:** follow each secret from the function that loads it to its last use:
  log lines, error messages, the types that hold it, commands that print the
  configuration, output taken over from a child process.
- **Expect:** errors name the path, not the content. A type that holds a secret
  cannot print it. A test proves that a rejected secret with content is not in the error. The one exception is an
  option the operator has to ask for by name, which warns before it prints.
- **Why:** logs are copied to places with other readers than the file has.

### SEC-04 · SHOULD · A secret file others can read causes a warning

- **Check:** read the same function for the file's mode.
- **Expect:** a warning at start that names the path. Not an error: secret stores
  mount files in ways the operator cannot always change.
- **Why:** a file left readable for everyone in a mount said nothing.

### SEC-05 · MUST · Data from outside is made safe for the format it is written into

- **Check:** find the places that write text for another program — line protocol,
  metric labels, HTML, log lines, terminal output — and follow the values back to their source.
- **Expect:** a value that a remote host, a container or a file supplied passes a
  function that escapes or replaces what the format gives a meaning to, line breaks
  and control characters included. A test covers it. A logging library counts
  only for what it is seen to escape (`RUST-09`).
- **Why:** a mail server's greeting reached the console, the database and every HTTP
  client with its control bytes intact (huginn.io).

### SEC-06 · MUST · An unknown configuration key stops the start

- **Check:** the language file's (`RUST-07`).
- **Expect:** a misspelt key is an error that names it. Answers of other programs are
  no configuration; they may hold more than the project reads.
- **Why:** a misspelt security option would otherwise leave the unsafe default in
  place, silently.

### SEC-07 · MUST · Certificates are verified, and every exception is a decision

- **Check:** `grep -rniE "insecure|skip_verify|danger|ServerCertVerifier"` over the
  product code and the configuration's reference.
- **Expect:** nothing, or an exception that is off by default and warned about when
  switched on, or one with a decision record saying why no secret and no trusted data
  travels on that connection.
- **Why:** an unverified connection hands the token to whoever answers.

### SEC-08 · MUST · One TLS implementation, in the project's own language where there is one

- **Check:** the language file's (`RUST-08`).
- **Expect:** the pipeline refuses a dependency that brings in another one.
- **Why:** each further TLS library is one more to patch in the image.
