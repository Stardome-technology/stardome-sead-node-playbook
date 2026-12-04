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

### `docker`

Installs Docker Engine with the Compose and Buildx plugins from Docker's apt
repository, and holds each package at an exact build, so that `apt upgrade`
doesn't change it:

- `docker-ce`, Docker Engine.
- `docker-ce-cli`, the `docker` command.
- `containerd.io`, the container runtime.
- `docker-buildx-plugin`, which builds images.
- `docker-compose-plugin`, which runs `docker compose`.

The role also writes `/etc/docker/daemon.json`, which sets the `iptables`
firewall backend. Docker's rules and the rules that you add to the
`DOCKER-USER` chain then stay in iptables and ip6tables.

The role requires no variables and reads no secrets. Each package's build is a
variable, such as `docker_ce_version`. To install another build, set the
variable in your inventory. The role installs the new build over the hold. For
the variables and the builds that the role installs by default, see
[`roles/docker/meta/argument_specs.yml`](roles/docker/meta/argument_specs.yml).

After you change a build, check that the `FORWARD` chain still sends traffic to
`DOCKER-USER`. The output of each of the following commands must hold
`-A FORWARD -j DOCKER-USER`:

```sh
sudo iptables -S FORWARD
sudo ip6tables -S FORWARD
```

#### Install Docker by hand

To prepare a host without Ansible, run the following commands. Replace each
`<build>` with the package's build from
[`roles/docker/defaults/main.yml`](roles/docker/defaults/main.yml).

Download Docker's apt key, and check its SHA-256:

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /tmp/docker.asc
sum=1500c1f56fa9e26b9b8f42452a553675796ade0807cdce11975eb98170b3a570
echo "$sum  /tmp/docker.asc" | sha256sum -c - &&
  sudo install -m 0644 /tmp/docker.asc /etc/apt/keyrings/docker.asc
```

Add Docker's apt repository:

```sh
printf '%s\n' 'Types: deb' \
  'URIs: https://download.docker.com/linux/ubuntu' \
  'Suites: resolute' 'Components: stable' \
  'Signed-By: /etc/apt/keyrings/docker.asc' \
  | sudo tee /etc/apt/sources.list.d/docker.sources > /dev/null
```

Set the `iptables` firewall backend:

```sh
sudo install -d -m 0755 /etc/docker
printf '{\n  "firewall-backend": "iptables"\n}\n' \
  | sudo tee /etc/docker/daemon.json > /dev/null
```

Install the pinned builds, and hold them:

```sh
sudo apt-get update
sudo apt-get install --no-install-recommends --allow-downgrades \
  --allow-change-held-packages \
  docker-ce=<build> docker-ce-cli=<build> containerd.io=<build> \
  docker-buildx-plugin=<build> docker-compose-plugin=<build>
sudo apt-mark hold docker-ce docker-ce-cli containerd.io \
  docker-buildx-plugin docker-compose-plugin
```

If `daemon.json` changed after Docker started, restart Docker:

```sh
sudo systemctl restart docker
```

### `gateway_tls`

Installs the SEAD gateway's TLS certificate and key as `server.crt` and
`server.key` in the `secrets/` directory of the SEAD stack's clone, which the
gateway mounts. The role creates `secrets/` with mode `0750` and installs both
files with mode `0640`. Root owns all three, and their group is `10001`, the
group that the gateway's image runs as. To use another group, set
`gateway_tls_group`.

`gateway_tls_mode` sets where the certificate comes from:

- `provided`, the default: the role installs the certificate and key that you
  supply, and you renew them. If the host already has a certificate or a key,
  the role doesn't change its content. To replace both, set
  `gateway_tls_overwrite` to `true` for one run.
- `acme_http01`: the role installs certbot from Ubuntu's archive, and certbot
  gets the certificate over HTTP-01 from the certificate authority (CA) that
  `gateway_tls_acme_server` names. certbot's systemd timer then renews it.
  After each renewal, a deploy hook installs the new files and restarts the
  stack's `gateway` service, because the gateway loads its certificate only
  when it starts. If the stack's directory has no `compose.yaml`, the hook
  skips the restart and logs a warning.

With `acme_http01`, the node's domain must point at the host, and port 80 must
stay open to the internet, because certbot uses it for each renewal.

You must set the following variables:

- `gateway_tls_stack_dir`, the path of the SEAD stack's clone on each host.
- With `provided`, `gateway_tls_cert`, the certificate in PEM with its full
  chain, and `gateway_tls_key`, its key. The key is a secret: read it from your
  password manager, as [Private inventory](#private-inventory) shows.
- With `acme_http01`, `gateway_tls_domain`, the node's domain.

For the other variables, such as the email of the ACME account, see
[`roles/gateway_tls/meta/argument_specs.yml`](roles/gateway_tls/meta/argument_specs.yml).

#### Move certbot to its snap

The role installs certbot 4.0.0 from Ubuntu's archive. That version doesn't
support ACME Renewal Information (ARI), which lets a CA ask clients to renew
early. Install certbot from its snap instead if one of the following happens:

- A change at the CA breaks certbot 4.0.0, and Ubuntu doesn't release an
  update.
- The CA revokes certificates in bulk, and hosts keep serving revoked
  certificates because certbot can't learn about the revocation through ARI.
- You need the `tlsserver` or `shortlived` certificate profile.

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
