# Contributing to `stardome-sead-node-playbook`

This file describes how to set up the tools, run the checks and tests, and
open a pull request. To install and run the collection, see the
[README](README.md).

## Before you begin

Install the following tools:

- GNU Make 3.81 or later
- curl
- unzip
- [uv](https://docs.astral.sh/uv/), in the version that `required-version` in
  `pyproject.toml` sets, which installs Python 3.14 and the Python tools when
  it first runs

To run the Molecule tests on macOS with Apple silicon, also install the
following tools:

- [Vagrant](https://developer.hashicorp.com/vagrant/install) 2.4.9, the
  version that the `Makefile` pins
- [VirtualBox](https://www.virtualbox.org/wiki/Downloads) 7.2

## Run the checks

To run the checks, run the following command:

```sh
make lint
```

The command does the following:

- Checks that `.gitignore` and `.gitignore.override` match their checksums.
- Checks that every file that Git tracks follows the layout rules in
  `.editorconfig`, such as UTF-8, LF line endings, a final newline, and no
  trailing whitespace, with
  [editorconfig-checker](https://github.com/editorconfig-checker/editorconfig-checker).
- Checks every YAML file that Git tracks with
  [ansible-lint](https://docs.ansible.com/projects/lint/), using its
  `production` profile. ansible-lint runs yamllint's rules with the settings in
  `.yamllint`, and checks the syntax of each playbook.
- Checks that every JSON file that Git tracks parses.
- Checks that the `verify.yml` file of each Molecule scenario holds at least one
  `ansible.builtin.assert` task.
- Checks the GitHub Actions workflows with
  [actionlint](https://github.com/rhysd/actionlint), which also checks each
  `run:` script with [ShellCheck](https://www.shellcheck.net/), and with
  [zizmor](https://docs.zizmor.sh/), which looks for weaknesses such as script
  injection. zizmor runs offline, so its result doesn't depend on a GitHub
  token.
- Checks the structure of every Markdown file that Git tracks with
  [rumdl](https://github.com/rvben/rumdl), using markdownlint's rules.
- Checks the prose of every Markdown file that Git tracks with
  [Vale](https://vale.sh/) and its style for the
  [Google developer documentation style guide](https://developers.google.com/style).
- Checks that every secret lookup in `examples/` and `README.md` is wrapped in
  `| register_secret` on the same line, so that Ansible masks the secret in its
  output.

The first time it runs, the command downloads
[yq](https://github.com/mikefarah/yq), Vale with its Google style, and
editorconfig-checker into `.tools/`, and checks each download against the
SHA-256 checksum that the `Makefile` records.

The command fails on any error or warning. Vale's suggestions don't fail it; to
see them, run `.tools/vale README.md`. CI runs the same command on each pull
request.

## Format YAML files

To format the YAML files that Git tracks, run the following command:

```sh
make fmt
```

The command runs `ansible-lint --fix`, which can also change more than the
formatting, so review the diff before you commit it.

## Test in a virtual machine

Each Molecule scenario under `molecule/` creates a virtual machine with
Vagrant, applies its playbook, applies it again to check that nothing changes,
runs it in check mode, and runs its `verify.yml` checks. Each role has a
scenario named after it.

To run a scenario, run the following command, with the scenario's directory
name as `ROLE`:

```sh
make test ROLE=directories
```

On macOS, the virtual machine runs on VirtualBox with the arm64 Ubuntu 26.04
box. The command fails if the installed Vagrant isn't the version that the
`Makefile` pins. The first run downloads the box, over 3 GB, from the URL
in `molecule/shared/box-catalog.json`, and Vagrant checks it against the
SHA-256 checksum listed there.

In CI, the `scenario` jobs run every scenario in parallel on x86-64 runners,
with libvirt and the amd64 box, and the `molecule` check passes only when all
of them pass. Each job installs the pinned Vagrant package after checking its
SHA-256 checksum.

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

The command fails if it finds a secret, and prints the rule, file, and line of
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
