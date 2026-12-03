# `stardome-sead-node-playbook`

This repository is the Ansible collection `stardome.sead_node`, which prepares
hosts to run a SEAD node. Its `site` playbook applies the collection's roles to
the hosts in your inventory.

To contribute to the collection, see [CONTRIBUTING.md](CONTRIBUTING.md).

## Requirements

- ansible-core 2.22 or later on the machine that runs the playbook.
- Hosts that run Ubuntu 26.04, which the roles are tested on.
- SSH access to each host as a user who can run commands with `sudo`.

## Install

To install the collection from a release tag of this repository, run the
following command, with the tag in place of `<tag>`:

```sh
ansible-galaxy collection install \
  'git+https://github.com/Stardome-technology/stardome-sead-node-playbook.git,<tag>'
```

## Quick start

Copy `examples/inventory.example` into your
[private inventory](#private-inventory) as `inventory.yml`, and list your hosts
in it. Copy `examples/group_vars/example.yml` into the inventory's
`group_vars/` directory, and replace each placeholder. Then run the playbook:

```sh
ansible-playbook -i inventory.yml stardome.sead_node.site
```

## Private inventory

Keep your inventory in a private Git repository of plain YAML files. Keep one
inventory for each set of hosts, shared by everyone who runs the playbook on
them, because two inventories for the same hosts undo each other's changes.

Pin the collection to a release tag in the repository's `requirements.yml`:

```yaml
collections:
  - name: https://github.com/Stardome-technology/stardome-sead-node-playbook.git
    type: git
    version: <tag>
```

To install the pinned version, run the following command:

```sh
ansible-galaxy collection install -r requirements.yml
```

Don't store secrets in the inventory. Instead, read each secret when the
playbook runs, with a command that prints it from your password manager, and
wrap the lookup in `register_secret`, so that Ansible masks the secret in its
output. Keep each lookup on one line:

```yaml
api_token: "{{ lookup('pipe', '<command that prints it>') | register_secret }}"
```

## Run from AWX

AWX can't run a collection's playbook by its name. To run the collection from
AWX, add the following playbook to your inventory's repository, and select it
in the job template:

```yaml
---
- ansible.builtin.import_playbook: stardome.sead_node.site
```

AWX installs the collection when the repository lists it in
`collections/requirements.yml`, in the same form as `requirements.yml` in
[Private inventory](#private-inventory).

## Roles

### `directories`

Creates the host directories that the SEAD stack mounts, with the owners that
its containers and its backup script need, and mode `0700`:

- The gossip identity directory, `/var/lib/sead/gossip-keys` by default, owned
  by `10001:10001`, the user that the stack's images run as.
- The key-file directory, owned by `10001:10001`.
- The backup directory, `/var/backups/sead` by default, owned by root, because
  the backup script runs as root.

You must set `directories_key_dir`, the path of the `keys/` directory in the
SEAD stack's clone on each host. The role reads no secrets. For its other
variables, see
[`roles/directories/meta/argument_specs.yml`](roles/directories/meta/argument_specs.yml).

## Variables

Each role lists the variables that it reads in its `meta/argument_specs.yml`.
To print a role's variables, with their descriptions, types, and defaults, run
the following command with the role's name:

```sh
ansible-doc -t role stardome.sead_node.directories
```

The `group_vars` and `host_vars` in your inventory override the role defaults.

## License

This project is licensed under the Apache License 2.0. For details, see
[LICENSE](LICENSE).
