# stardome-sead-node-playbook

This repository is the home of an Ansible playbook that prepares hosts to run
a SEAD node. Its first content is the set of checks that every pull request
must pass.

## Before you begin

Install the following tools:

- GNU Make 3.81 or later
- curl
- [uv](https://docs.astral.sh/uv/) 0.13.10, which installs Python 3.14 and
  the Python tools when it first runs

## Run the checks

To check every YAML file that Git tracks with yamllint, and check that
`.gitignore` and `.gitignore.override` match their checksums, run the following
command:

```sh
make lint
```

The command fails on any error or warning. CI runs the same command on each
pull request.

## Run the checks before each commit

To run `make lint` before each commit, install the Git hook with the following
command:

```sh
make hooks
```

The hook checks only the files that Git tracks, and sets aside unstaged changes
while it runs. CI still runs `make lint` on each pull request, because anyone
can skip the hook.

## Update the ignore rules

`make gitignore` writes `.gitignore` from the gitignore.io templates that the
`GITIGNORE_TEMPLATES` variable in the `Makefile` lists, followed by the rules in
`.gitignore.override`.

`make gitignore` also writes `.gitignore.sha256`, the SHA-256 checksums of
`.gitignore` and `.gitignore.override`, which `make lint` checks. Commit all
three files together.

To add a rule, add it to `.gitignore.override`, and then run the following
command:

```sh
make gitignore
```

This command needs network access to gitignore.io.

Don't edit `.gitignore` directly, because `make gitignore` overwrites it. If
`make lint` reports a failed checksum, move any rule you added to `.gitignore`
into `.gitignore.override`, and then run `make gitignore`.

## License

This project is licensed under the Apache License 2.0. For details, see
[LICENSE](LICENSE).
