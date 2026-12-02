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

## Scan for secrets

To scan the staged changes for secrets, such as API keys and tokens, run the
following command:

```sh
make secret-scan
```

The first time it runs, the command downloads
[betterleaks](https://github.com/betterleaks/betterleaks) into `.tools/` and
checks the download against the SHA-256 checksum that the `Makefile` records. It
supports macOS on Apple silicon and Linux on x86-64.

The command fails if it finds a secret, and prints the rule, file and line of
each finding, with the secret redacted. If a finding is a real secret, remove it
from your change. If you've already pushed it, also revoke it, because removing
it doesn't remove it from the history. If a finding isn't a secret, add a
`betterleaks:allow` comment to its line.

In CI, the `secret-scan` job scans every commit of the pull request, because a
secret that one commit adds and a later commit removes stays public in the pull
request's history.

## Write a pull request title

Pull requests are squash-merged, so each pull request's title becomes a commit
message on `main`. The title must follow Conventional Commits, such as
`fix: correct the inventory path`. The `pr-title` job checks it on each pull
request.

To check a title before you open the pull request, run the following command:

```sh
PR_TITLE='fix: correct the inventory path' make pr-title
```

## Run the checks before each commit

To run the checks before each commit, install the Git hooks with the following
command:

```sh
make hooks
```

Before each commit, the hooks run `make lint` and `make secret-scan`, and then
check that the commit message follows
[Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/). While
they run, the hooks set aside unstaged changes, so `make lint` checks the
tracked files as you're about to commit them, and `make secret-scan` checks only
the staged changes. CI still runs both commands on each pull request, because
anyone can skip the hooks.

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
