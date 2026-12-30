# CONT — The container

Rules for the image a project ships and the way it tells its users to run it. How
the image is built, scanned and published is `IMG`. A project without an image
records these as deviations. Form and admission:
[ADR-0005](../../docs/adr/0005-engineering-rules-join-the-standard.md).

### CONT-01 · MUST · The image runs as an unprivileged user

- **Check:** `grep -n '^USER' Dockerfile`
- **Expect:** the last one, in the final stage, names a user that is not root.
- **Why:** whoever takes over the process is then not root in the container, and a
  file written to a mount does not belong to root.

### CONT-02 · MUST · The documented way to run it takes away what it does not need

- **Check:** read every compose file and every `docker run` the project offers its
  users for running the service. A one-off command such as a check of the
  configuration is not meant.
- **Expect:** a read-only root file system, all capabilities dropped,
  `no-new-privileges`, never `--privileged`. A path it has to write is a `tmpfs` or a
  volume, named one by one. What a project has to add back is a decision with a
  record.
- **Why:** users copy the example. What is missing there is missing in production.

### CONT-03 · MUST · The system test runs the container with the same restrictions

- **Check:** compare the options in the test's compose file or script with those of
  `CONT-02`.
- **Expect:** the same four. Better still, the test reads them back with
  `docker inspect`.
- **Why:** a read-only file system broke a command that wrote to `/tmp`, and only
  the restricted test showed it (muninn.io). The other project's test ran without
  restrictions while the documentation promised them (huginn.io).

### CONT-04 · MUST · The image checks its own health, with its own program

- **Check:** `grep -nA2 '^HEALTHCHECK' Dockerfile`
- **Expect:** a command in exec form that calls the shipped program. It needs no
  shell and no `curl`, and reads the same configuration as the service.
- **Why:** a second tool in the image is one more to patch, and a port written down
  twice comes apart.

### CONT-05 · MUST · A host path is mounted read-only

- **Check:** read the `volumes` and `-v` of the files from `CONT-02`.
- **Expect:** each host path ends in `:ro`. Mounts that expose more than the
  project's own files, such as the host's root or the Docker socket, are explained in
  its documentation with what they give away. `:ro` does not limit the Docker socket.
- **Why:** the configuration and the secrets come from the host, and the process has
  no reason to change them.
