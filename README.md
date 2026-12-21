# `stardome-sead-node-playbook`

This repository is the Ansible collection `stardome.sead_node`, which prepares
hosts to run a SEAD node, then installs, updates, rolls back, and removes its
SEAD stack. Its `site` playbook applies the host-preparation roles to the hosts
in your inventory, and each other role has its own playbook.

To contribute to the collection, see [CONTRIBUTING.md](CONTRIBUTING.md).

## Requirements

- ansible-core 2.22 or later on the machine that runs the playbook.
- Hosts that run Ubuntu 26.04, which the roles are tested on.
- SSH access to each host as a user who can run commands with `sudo`.
- One SEAD stack on each host. Two clones of the
  [SEAD stack](https://github.com/Stardome-technology/stardome-sead) on one
  host aren't supported. The stack's `compose.yaml` fixes the names of the
  volume `stardome-sead_edge_data` and the network `sead-network`, so a second
  clone shares both with the first, even under another `COMPOSE_PROJECT_NAME`.
  The volume holds `edge.db`, edge-service's XMSS key index. Two edge-services
  on one `edge.db` are two writers on one index, so they reuse XMSS leaves, and
  a reused leaf can let others forge the edge's signatures.

## Install

To install the collection from a release tag of this repository, run the
following command, with the tag in place of `<tag>`:

```sh
ansible-galaxy collection install \
  'git+https://github.com/Stardome-technology/stardome-sead-node-playbook.git,<tag>'
```

To install a commit that no release includes yet, use the commit's full SHA in
place of `<tag>`.

## Quick start

Copy `examples/inventory.example` into your
[private inventory](#private-inventory) as `inventory.yml`, and list your hosts
in it. Copy `examples/group_vars/example.yml` into the inventory's
`group_vars/` directory, and replace each placeholder. Then run the playbook:

```sh
ansible-playbook -i inventory.yml stardome.sead_node.site
```

Don't run the playbook with `--check` on a host that it hasn't prepared yet.
Some tasks need what earlier tasks install, such as Docker's apt repository,
so the dry run fails. After the first run, `--check` reports what a run would
change.

## Private inventory

Keep your inventory in a private Git repository of plain YAML files. Keep one
inventory for each set of hosts, shared by everyone who runs the playbook on
them, because two inventories for the same hosts undo each other's changes.

In the repository's `requirements.yml`, pin the collection to a release tag or
to a commit's full SHA, in place of `<tag>`:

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

## Demo

To create a demo node on a fresh host in one run, run the `demo_create`
playbook:

```sh
ansible-playbook -i inventory.yml stardome.sead_node.demo_create
```

The playbook runs the `site` playbook, then the [`demo_keys`](#demo_keys)
role, which generates a new edge signing key and a new token key pair, then
the `install` role with those keys. Each run generates new keys and never
reuses an earlier run's. The create stops before enrollment: every service but
edge-service runs. It writes the edge's ID, its public key, and its token
public key to `edge_id.hex`, `edge_public_key.hex`, and `token_public_key.hex`
in `demo_keys_edge_dir`, on the machine that runs the playbook, and never
writes a secret key there.

The demo needs:

- Docker on the machine that runs the playbook, since the `demo_keys` role
  runs SEAD's keygen there in a container. Each create runs keygen twice, both
  runs at once, and one run takes about 13 minutes on a recent laptop.
- An inventory that sets what the `site`, `install` and `remove` playbooks
  require, sets `remove_demo_org: true`, and sets `demo_keys_edge_dir` and
  `demo_enroll_envelope_dir`. It leaves out `install_edge_id`,
  `install_edge_signing_key`, `install_token_signing_key` and
  `install_token_public_key`, which the `demo_keys` role sets. The role fails,
  naming the variable, if the inventory sets either signing key.

### Enroll the demo

Each create makes a new edge. To enroll it, sign its edge authorization and
its token-key authorization on the offline machine that holds the org's key,
then run the `demo_enroll` playbook.

If any edge of the org ever ran a SEAD release before 1.4.0, the offline
`org-key-index.db` can be behind, and signing from it can reuse a leaf, which
leaks the org's key. Before you sign anything, bring the file up to date, as
step 2 of the cutover order in SEAD's
[Token-key cutover](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/token-key-cutover.md)
describes.

To enroll the demo:

- Copy `edge_id.hex`, `edge_public_key.hex` and `token_public_key.hex` from
  `demo_keys_edge_dir` to the offline machine, into the directory that holds
  the org genesis envelope, `org-genesis.hex`, and the org key's
  `org-key-index.db`. An envelope's event_id is characters 27 to 90 of its
  hex.

- Sign the edge authorization, as step
  [3c of SEAD's README](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/README.md#3c--authorize-the-edge-edgeauthorization)
  describes:

  ```sh
  docker run --rm --user "$(id -u):$(id -g)" -v "$(pwd):/data" \
    ghcr.io/stardome-technology/stardome-sead/gen-bootstrap:1.4.4 \
    edge-authorization \
    --org-id <org_id_hex> \
    --org-signing-key <org_secret_key_hex> \
    --org-public-key <org_public_key_hex> \
    --genesis-event-id "$(cut -c 27-90 org-genesis.hex)" \
    --edge-id "$(cat edge_id.hex)" \
    --edge-pk "$(cat edge_public_key.hex)" \
    --key-index-db /data/org-key-index.db \
    --out-file /data/edge-authorization.hex
  ```

- Once that command has exited, sign the token-key authorization, as step
  [3c-bis of SEAD's README](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/README.md#3c-bis--authorize-the-token-key-tokensigningkeyauthorization)
  describes:

  ```sh
  docker run --rm --user "$(id -u):$(id -g)" -v "$(pwd):/data" \
    ghcr.io/stardome-technology/stardome-sead/gen-bootstrap:1.4.4 \
    token-signing-key-authorization \
    --org-id <org_id_hex> \
    --org-signing-key <org_secret_key_hex> \
    --org-public-key <org_public_key_hex> \
    --edge-id "$(cat edge_id.hex)" \
    --token-public-key "$(cat token_public_key.hex)" \
    --edge-authorization-event-id "$(cut -c 27-90 edge-authorization.hex)" \
    --not-before "$(date +%s)" \
    --not-after 0 \
    --key-index-db /data/org-key-index.db \
    --out-file /data/token-key-authorization.hex
  ```

  Each signature spends one of the org key's leaves. Sign with the one
  `org-key-index.db`, one signature at a time, as
  [Step 3 of SEAD's README](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/README.md#step-3--bootstrap-genesis)
  describes, and back the file up after each.

- Copy `org-genesis.hex`, `edge-authorization.hex` and
  `token-key-authorization.hex` to `demo_enroll_envelope_dir`, on the machine
  that runs the playbook, then run the `demo_enroll` playbook on the demo's
  host:

  ```sh
  ansible-playbook -i inventory.yml --limit <host> stardome.sead_node.demo_enroll
  ```

The playbook runs the [`demo_enroll`](#demo_enroll) role. Each create starts
an empty sead-core, so the role posts the org genesis again, which needs no
signature, then both authorizations. It then turns on edge-service in `.env`
and starts the stack, waiting until every service is healthy. If sead-core
refuses an envelope, the role fails, naming the envelope, and changes nothing
on the node.

To remove the demo, run the `remove` playbook on the demo's host alone:

```sh
ansible-playbook -i inventory.yml --limit <host> stardome.sead_node.remove
```

With `remove_demo_org: true`, the `remove` role deletes the node without
waiting for the edge's revocation, since no peer needs to revoke a demo's
edge. Set `remove_demo_org` only in an inventory for a demo org.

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

### `firewall`

Filters the traffic that arrives on the host's external interfaces, so that
only TCP ports 22, 80, 30080, and 31002 answer, over IPv4 and IPv6, even when a
container publishes another port:

- The `DOCKER-USER` chain filters the traffic to the ports that containers
  publish, where Docker forwards it.
- The `SEAD-INPUT` chain filters the traffic to the host itself, including the
  IPv6 connections that Docker's userland proxy takes for a container on an
  IPv4-only network.

Both chains allow established connections. `SEAD-INPUT` also allows ICMP,
ICMPv6, and DHCPv6 replies from link-local addresses. The rules are in
`/etc/sead-firewall/rules.v4` and `/etc/sead-firewall/rules.v6`. The
`sead-firewall` systemd unit loads them before Docker starts. Docker requires
the unit, so Docker doesn't start if the rules fail to load.

You must set `firewall_external_interfaces`, the list of interfaces to filter,
such as `[ens3]`. The role doesn't guess them, and it doesn't filter any
other interface. List every interface that reaches a network you don't
control, including a provider's private network that other tenants share,
because the provider might not filter that network. The role reads no secrets.

To let only some sources reach port 30080 or port 31002, set
`firewall_port_30080_sources` or `firewall_port_31002_sources` to a list of
IPv4 or IPv6 ranges in CIDR notation. By default, every source can reach both
ports. For the other variables, see
[`roles/firewall/meta/argument_specs.yml`](roles/firewall/meta/argument_specs.yml).

The role fails, and names the firewall manager, if ufw, `nftables.service`, or
`netfilter-persistent` is active on the host, because each manager replaces
the rules of the others. Turn the manager off, and then run the role again.

You can add two optional layers outside the playbook:

- Your provider's security groups or dashboard firewall, which filter traffic
  before it reaches the host.
- Bind addresses in the SEAD stack's Compose files, which publish a port only
  on the addresses that you choose.

The role's next run replaces any change that you make to the rules files.
On a host that you manage by hand, reload the rules after you change them:

```sh
sudo systemctl reload sead-firewall
```

#### Set up the firewall by hand

To prepare a host without Ansible, run the following commands. Replace `ens3`
with each external interface, and repeat the interface's lines for each one.

Write the IPv4 rules:

```sh
sudo install -d -m 0755 /etc/sead-firewall
sudo tee /etc/sead-firewall/rules.v4 > /dev/null << 'RULES'
*filter
:DOCKER-USER - [0:0]
:SEAD-INPUT - [0:0]
-F DOCKER-USER
-F SEAD-INPUT
-A DOCKER-USER -m conntrack --ctstate RELATED,ESTABLISHED -j RETURN
-A SEAD-INPUT -m conntrack --ctstate RELATED,ESTABLISHED -j RETURN
-A SEAD-INPUT -i ens3 -p icmp -j RETURN
-A SEAD-INPUT -i ens3 -p tcp --dport 22 -j RETURN
-A DOCKER-USER -i ens3 -p tcp -m conntrack --ctorigdstport 80 -j RETURN
-A SEAD-INPUT -i ens3 -p tcp --dport 80 -j RETURN
-A DOCKER-USER -i ens3 -p tcp -m conntrack --ctorigdstport 30080 -j RETURN
-A SEAD-INPUT -i ens3 -p tcp --dport 30080 -j RETURN
-A DOCKER-USER -i ens3 -p tcp -m conntrack --ctorigdstport 31002 -j RETURN
-A SEAD-INPUT -i ens3 -p tcp --dport 31002 -j RETURN
-A DOCKER-USER -i ens3 -j DROP
-A SEAD-INPUT -i ens3 -j DROP
COMMIT
RULES
```

Write the IPv6 rules, which are the same except that each interface allows
ICMPv6 instead of ICMP, and DHCPv6 replies:

```sh
icmp='^(-A SEAD-INPUT -i [^ ]+ )-p icmp -j RETURN$'
dhcpv6='\1-p udp -s fe80::\/10 --dport 546 -j RETURN'
sed -E "s/$icmp/\1-p ipv6-icmp -j RETURN\n$dhcpv6/" \
  /etc/sead-firewall/rules.v4 | sudo tee /etc/sead-firewall/rules.v6 > /dev/null
```

To limit a port to some sources, add `-s <range>` to its two `RETURN` lines,
and repeat the lines for each range, putting each range in the file of its IP
version.

Write the unit that loads the rules before Docker starts:

```sh
sudo tee /etc/systemd/system/sead-firewall.service > /dev/null << 'UNIT'
[Unit]
Description=Firewall of a SEAD node: the DOCKER-USER and SEAD-INPUT chains
DefaultDependencies=no
Before=network-pre.target docker.service
Wants=network-pre.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/iptables-restore --wait --noflush \
  /etc/sead-firewall/rules.v4
ExecStart=/bin/sh -c 'iptables --wait --check INPUT --jump SEAD-INPUT \
  2>/dev/null || iptables --wait --insert INPUT --jump SEAD-INPUT'
ExecStart=/usr/sbin/ip6tables-restore --wait --noflush \
  /etc/sead-firewall/rules.v6
ExecStart=/bin/sh -c 'ip6tables --wait --check INPUT --jump SEAD-INPUT \
  2>/dev/null || ip6tables --wait --insert INPUT --jump SEAD-INPUT'
ExecReload=/usr/sbin/iptables-restore --wait --noflush \
  /etc/sead-firewall/rules.v4
ExecReload=/bin/sh -c 'iptables --wait --check INPUT --jump SEAD-INPUT \
  2>/dev/null || iptables --wait --insert INPUT --jump SEAD-INPUT'
ExecReload=/usr/sbin/ip6tables-restore --wait --noflush \
  /etc/sead-firewall/rules.v6
ExecReload=/bin/sh -c 'ip6tables --wait --check INPUT --jump SEAD-INPUT \
  2>/dev/null || ip6tables --wait --insert INPUT --jump SEAD-INPUT'

[Install]
WantedBy=multi-user.target
RequiredBy=docker.service
UNIT
sudo systemctl daemon-reload
sudo systemctl enable --now sead-firewall
```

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
  The restart also needs the stack's `.env` file, because Compose reads the
  required variables of every service in `compose.yaml`. Without `.env`, the
  hook installs the new files but can't restart the gateway, and certbot logs
  the error.
  The hook restarts the `gateway` service of the Compose project in the stack's
  directory, which the stack's `compose.yaml` names `stardome-sead`. This is
  one more reason to run only one SEAD stack on each host, as
  [Requirements](#requirements) says.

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

Stardome's own guides, SEAD's
[remote VPS deployment](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/setup-vps.md#6-nginx-reverse-proxy)
and the IPFS node's
[setup guide](https://github.com/Stardome-technology/stardome-ipfs/blob/0b0c8f877782896d7bb69402871bca0a4bf8ec0d/SETUP.md#1-nginx-reverse-proxy),
install certbot from its snap to get ARI. The role stays on Ubuntu's package
because none of the preceding events has happened yet.

### `install`

Installs and starts the SEAD stack on a host that the `site` playbook has
prepared. The role carries out SEAD's
[Install on a fresh host](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/README.md#install-on-a-fresh-host)
procedure, at the commit that `install_sead_ref` pins.

If any edge of the org ever ran a SEAD release before 1.4.0, the offline
`org-key-index.db` can be behind, and signing from it can reuse a leaf, which
leaks the org's key. Before you sign anything for this node, bring the file up
to date, as step 2 of the cutover order in SEAD's
[Token-key cutover](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/token-key-cutover.md)
describes.

Each of the procedure's steps maps to what the role does:

- Step 1, clone the stack: the role installs `compose.yaml` and
  `compose.production.yaml` from that commit of the [SEAD
  repository](https://github.com/Stardome-technology/stardome-sead).
- Step 2, fill in `.env`: the role writes `.env`. It points Compose at those
  two files and at the key files, and sets the node's IDs, its gossip settings,
  gossip-node's identity directory, `install_gossip_identity_dir`, and the
  Compose project name, `install_compose_project_name`, `stardome-sead` by
  default. When `install_ipfs_api_base_url` is set, `.env` also points
  pin-service at that IPFS endpoint. Until the edge is authorized, `.env`
  leaves the `edge` profile out, and the gateway's health check leaves out
  edge-service.
- Step 3, write the key files: the role writes in `install_key_dir` the key
  files that the pinned `compose.yaml` asks for, and `.env` points Compose at
  each. At the default commit, those are `edge_signing_key.hex`,
  `token_signing_key.hex` and `token_public_key.hex`.
- Step 4, write the gateway's secrets: the role writes the gateway's auth
  secret and metrics token as `sead_auth_secret` and `gateway_metrics_token` in
  the stack's `secrets/` directory.
- Step 5, install the gateway's certificate and key: the `gateway_tls` role
  does this step. The `install` role doesn't change the pair.
- Step 6, create the `edge_data` volume and start the stack: the role creates
  the volume `stardome-sead_edge_data` if it's missing, and then starts the
  stack with `docker compose up --wait`. The role finishes when every service
  it started is healthy, and gossip-node, which has no health check, is
  running. Compose waits up to 10 minutes, `--wait-timeout 600`, for each
  service to get there, and the role fails if one doesn't. That limit doesn't
  cover pulling the images or creating and starting the containers. SEAD's
  Start section also gives each new volume to `10001` with a helper container
  before the first `up`. At the default commit, the role doesn't need to: each
  image that mounts a volume creates its `/data` owned by `10001`, and Docker
  copies that owner into a volume that is still empty when a container mounts
  it.
- Step 7, enroll the org and the edge: you enroll them by hand, as
  [Enroll the edge](#enroll-the-edge) describes. Then set
  `install_edge_authorized` to `true` and run the role again. This time `.env`
  sets `COMPOSE_PROFILES='edge'` and adds edge-service to the gateway's health
  check, and the role starts edge-service. Leave the variable set to `true`, so
  that later runs keep the `edge` profile and edge-service in the gateway's
  health check.

The secret and key files belong to `10001`, the user that the stack's images
run as, and have mode `0400`. Root owns the Compose files and `.env`, with mode
`0644`.

The role writes the commit it installed to `.sead-ref` in the stack's
directory, which the `update` role records before it updates.

`install_compose_project_name` names only the stack's project. The volume
`stardome-sead_edge_data` and the network `sead-network` keep their fixed
names whatever it is, so any other SEAD stack on the host shares them. See
[Requirements](#requirements).

The default `install_sead_ref` comes after SEAD's
[token-key cutover](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/token-key-cutover.md),
so the role puts no org key on the host. Before you move a node to it, run
sead-core 1.4.2 or later on every node, and mint and authorize the edge's
token key, as steps 0 to 2 of the cutover order describe. Step
[3c-bis of SEAD's README](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/README.md#3c-bis--authorize-the-token-key-tokensigningkeyauthorization)
shows how to sign and post the authorization.

To keep a node on the layout from before the cutover, set `install_sead_ref` to
`47e799c2789c2ad9c9f0a5f5684ed972fbcd846e`, and set `install_org_signing_key`
and `install_org_public_key` instead of the token keys. The role then writes
the org's signing key on every host that it runs on, so run it only on the
org's edge hosts. Once you start step 2 of the cutover order for the org, don't
run the role with `install_edge_authorized` set to `true` on a node that stays
at that commit: the role starts edge-service again, which signs with the org's
key and can reuse a leaf.

At a commit from before SEAD 1.4.2, such as that one, a fresh install's CID
tracker doesn't start, since root owns pin-service's `/data`. To fix it, update
the node to SEAD 1.4.2 or later, such as the default `install_sead_ref`.

The role deletes no key file. When the [`update`](#update) role moves a node
across the cutover, it deletes `org_signing_key.hex` and `org_public_key.hex`
from `install_key_dir`, as step 4 of the cutover order requires. When you move
a node across the cutover with this role instead, delete both files by hand;
until you do, the `update` role fails at the same `install_sead_ref`, naming
them. Never move a node back across the cutover, since its edge would sign with
the org's key again and can reuse a leaf.

The role creates no directory. It writes into the stack's directory, `keys/`
and `secrets/`, which the `directories` and `gateway_tls` roles create, and
fails, naming the path, if one is missing. The `site` playbook doesn't run the
role. Run the `install` playbook after `site`:

```sh
ansible-playbook -i inventory.yml stardome.sead_node.install
```

You must set the following variables:

- `install_stack_dir`, the same path as `gateway_tls_stack_dir`, and
  `install_key_dir`, the same path as `directories_key_dir`.
- `install_org_id`, the org's ID.
- `install_edge_id`, the edge's ID, `install_token_public_key`, the public key
  of the edge's token key, and `install_gossip_advertise`, the multiaddr that
  other nodes reach the host's gossip on. Each host has its own.
- The secrets `install_edge_signing_key`, `install_token_signing_key`,
  `install_sead_auth_secret` and `install_gateway_metrics_token`. Read each
  from your password manager, as [Private inventory](#private-inventory) shows.
  Each host has its own `install_edge_signing_key` and
  `install_token_signing_key`.

If you set `directories_gossip_identity_dir`, set `install_gossip_identity_dir`
to the same path. For the other variables, such as the gossip peers, see
[`roles/install/meta/argument_specs.yml`](roles/install/meta/argument_specs.yml).

#### Enroll the edge

Never copy `org-key-index.db` to a host that runs the default
`install_sead_ref` or any other commit from after the token-key cutover. The
file holds the org's full secret key, and the offline machine keeps signing
with it, while edge-service creates its own `edge.db`.

If any edge of the org ever ran a SEAD release before 1.4.0, don't sign with
the offline `org-key-index.db` yet. That edge also signed with the org's key,
so the file can be behind, and signing from it can reuse a leaf, which leaks
the org's key. First bring the file up to date, as step 2 of the cutover order
in SEAD's
[Token-key cutover](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/token-key-cutover.md)
describes. The step has you stop edge-service on every edge of the org, and
keep it stopped until that edge runs 1.4.2 or later with its token key.

If that step has you rotate the org's key, because the `edge.db` of an edge that
signed with it is lost or was restored from a backup, the org gets a new ID, and
each edge that the rotation covers gets a new ID, new keys, and its
authorizations. Set the new values in your inventory, and for those edges do
only the last of the following steps.

At a commit from after the cutover, enroll the edge as follows. Run every
signing command on the offline machine that holds the org's key, with the same
`org-key-index.db`, and never two at once, because they can reuse a leaf. SEAD's
commands name the `gen-bootstrap` image without a version, which runs `latest`,
a tag for development: use `gen-bootstrap:1.4.4` instead. On Linux, also pass
`--user "$(id -u):$(id -g)"` to each one, so that they can all write the same
`org-key-index.db`.

1. Register the org on the node. For the org's first edge, do steps 3a and 3b
  of SEAD's
  [README](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/README.md#3a--generate-the-module-endorsement-signature),
  and keep the org genesis envelope and its event_id. For a later edge, don't
  sign a new genesis: post the envelope that you kept, as step 3b shows. If the
  node already has it, sead-core answers that the event exists.
2. Sign and post the edge's authorization, as step
  [3c](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/README.md#3c--authorize-the-edge-edgeauthorization)
  describes.
3. Sign and post the authorization of the edge's token key, as step
  [3c-bis](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/README.md#3c-bis--authorize-the-token-key-tokensigningkeyauthorization)
  describes. For `--edge-authorization-event-id`, pass the event_id of the
  authorization from the previous step, which is characters 27 to 90 of its
  envelope's hex.
4. Set `install_edge_authorized` to `true` for that host, and run the role
  again.

At a commit from before the cutover, such as
`47e799c2789c2ad9c9f0a5f5684ed972fbcd846e`, edge-service signs with the org's
key and has no token key to authorize. Enroll only the org's first edge this
way:

1. Do steps 3a to 3c of SEAD's README at that commit.
2. Once the last signing command has exited, copy `org-key-index.db` into the
  `stardome-sead_edge_data` volume as `edge.db`, so that edge-service doesn't
  reuse the leaves that those steps spent.
3. Give the volume's directory and `edge.db` to `10001:10001`, and set the
  file's mode to `0600`. Otherwise edge-service, which runs as `10001`, can't
  write its database.
4. Set `install_edge_authorized` to `true` for that host, and run the role
  again.

From then on, edge-service advances the org key's index in its own `edge.db`.
Don't sign with the offline `org-key-index.db` again until you bring it up to
date, as this section's warning says, and don't copy it to a second edge,
because either can reuse a leaf.

### `update`

Updates the SEAD stack on a host that the `install` role set up, as SEAD's
[Update to a release](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/update-runbook.md#update-to-a-release)
procedure does, to the commit that `install_sead_ref` pins. Move
`install_sead_ref` in your inventory, then run the `update` playbook:

```sh
ansible-playbook -i inventory.yml stardome.sead_node.update
```

The role takes the `install` role's variables, and runs that role to install
the new files and start the stack. When the stack's Compose files are already
those at `install_sead_ref`, it changes nothing: it finishes, or it fails,
naming the files, when `install_key_dir` still holds an org key file that the
Compose files at that commit don't read. Otherwise it:

1. installs `sqlite3` from Ubuntu's archive;
2. backs up `sead.db`, `sourcedata.db`, and `pin-service.db` with the stack's
  own `scripts/backup_databases.sh`, at `install_sead_ref`, into a new
  directory under `update_backup_dir`, `/var/backups/sead` by default. It
  never copies `edge.db`;
3. records in that directory the commit, the images, and the Compose files the
  node ran before, as `pre-update-commit`, `pre-update-images`,
  `pre-update-compose.yaml`, and `pre-update-compose.production.yaml`, and
  each table's row count, as `row-counts-before`;
4. pulls the new images while the stack still runs;
5. runs the `install` role, which starts the stack and waits for each service
  to be healthy;
6. counts the rows again, as `row-counts-after`, and fails, naming each table
  with its counts, when a table has fewer rows than before or is gone. Before
  it fails, it writes `update-result`, holding `failed`, into the backup's
  directory;
7. when the Compose files at `install_sead_ref` come after SEAD's
  [token-key cutover](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/token-key-cutover.md),
  deletes `org_signing_key.hex` and `org_public_key.hex` from
  `install_key_dir`, as step 4 of the cutover order requires. An update
  between two commits from before the cutover keeps them.

Before you update a node across the cutover, the offline `org-key-index.db` can
be behind, because the org's edges signed with the org's key too. Signing from
it can then reuse a leaf, which leaks the org's key. Before you sign anything,
bring the file up to date, as step 2 of the cutover order in SEAD's
[Token-key cutover](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/token-key-cutover.md)
describes.

Do steps 0 to 2 of the cutover order before the update: run sead-core 1.4.2 or
later on every node, mint the edge's token key, and authorize it with the org's
key. No role does step 0 alone, since each role moves all of a node's images
together; [Move sead-core alone to 1.4.4](#move-sead-core-alone-to-144) shows
how to do it by hand. The authorization stays a hand step too: sign it on the offline
machine that holds the org's key, then post it to sead-core, as step
[3c-bis of SEAD's README](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/README.md#3c-bis--authorize-the-token-key-tokensigningkeyauthorization)
describes. Then set `install_token_signing_key` and `install_token_public_key`
in your inventory, and move `install_sead_ref`.

The role fails, naming both variables, and changes nothing, when the Compose
files at `install_sead_ref` come after the cutover and
`install_token_signing_key` or `install_token_public_key` isn't set.

Don't update a node to edge-service 1.4.0 or 1.4.1. SEAD deprecates both for
every node, whenever its edge was enrolled. They can refuse to start when
another key's row in `edge.db`'s `key_index` is higher than the edge key's, as
[stardome-sead#79](https://github.com/Stardome-technology/stardome-sead/issues/79)
describes. Pin a commit whose images are 1.4.2 or later, which fixes it. The
[`rollback`](#rollback) role refuses to roll a node back to either.

A node that has crossed the cutover never rolls back to a commit before it, so
the [`rollback`](#rollback) role can't roll back a failed update across the
cutover. See SEAD's
[Across the token-key cutover (`sead_v1.4.0`)](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/update-runbook.md#across-the-token-key-cutover-sead_v140).

If an update across the cutover stops after it installs the new Compose files
and before it deletes the org's key files, a rerun fails, naming the files,
since the Compose files alone don't show that the update finished, and the
stack may still run the commit before it. First count each table's rows on the
host with the `row_counts` function in step 3 of SEAD's
[update runbook](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/update-runbook.md#3-count-every-tables-rows),
and keep the output. Copy and run only that function, not the step's whole
block, whose last line writes `row-counts-before` into `$BACKUP` and can
overwrite a backup's counts. The function needs `sqlite3` on the host, which
you install if it's missing, and access to Docker.

When `update_backup_dir` holds a backup, compare each table's rows with
`row-counts-before` in the newest one that holds it before you run the
`install` playbook. When a table has fewer rows or is gone, stop there: don't
run `install`, take no further writes, and keep the files. The stack may still
run the commit in that backup's `pre-update-commit`, so a rollback may still be
possible. The [`rollback`](#rollback) role accepts that commit, set as
`install_sead_ref`, only when it pins edge-service 1.4.4 or later, since
releases before 1.4.3 have a revocation defect that 1.4.3 fixed. It refuses
1.4.0 to 1.4.3, and a commit from before the cutover, since the Compose files
are already those from after it. When `update_backup_dir` holds no backup with
`row-counts-before`, as on a node moved across the cutover with the `install`
playbook, your first count is the only one to compare with.

If `COMPOSE_FILE` in `.env` still names `compose.step0-sead-core.yml`, take it
out, and if the file is still in the stack's directory, delete it, since the
`install` playbook fails until you do both. Then set
`install_token_signing_key` and `install_token_public_key`, run the `install`
playbook, which starts the stack at `install_sead_ref`, and count again.
Compare each table's rows with your first count, and with that
`row-counts-before` if there is one. When every table has at least as many
rows, delete the files by hand. When a table has fewer rows or is gone, the
update lost data: take no further writes, keep the files, and don't update
again until you understand why, since the [`rollback`](#rollback) role refuses
a rollback across the cutover.

The role fails, and changes nothing, when `install_compose_project_name`
isn't `stardome-sead`, since the backup script reads only that project's
volumes. It also fails, and changes nothing, when the stack's directory holds
no `.sead-ref`, as on a node installed before the `install` role wrote it,
since a backup without the commit the node ran can't be rolled back to. Run
the `install` playbook at the commit the node runs, then update. On a node with
the override that [Move sead-core alone to 1.4.4](#move-sead-core-alone-to-144)
adds, where the `install` playbook fails, write the full SHA of the commit that
the node's Compose files come from into `.sead-ref` by hand instead.

If the update fails because a table lost rows, roll it back with the
[`rollback`](#rollback) role, which deletes the backup's `update-result` once
no table has fewer rows than in `row-counts-before`. Until then, every run of
the `update` role fails, naming that file, and changes nothing. That includes
a run at the commit the node ran before the update. If the rollback stops
halfway, run it again, and don't delete `update-result` by hand: without it,
an update would take a new backup, and a later rollback would restore that one
instead of the one taken before the failed update.

Don't run the `install` playbook at the earlier commit instead of the
rollback. It restores no database, and the `rollback` role then finds the
stack already at that commit, so it only counts the rows. If you did, run
`install` at the commit you updated to, then run the rollback.

Delete `update-result` by hand in two cases only:

- the failed update crossed the token-key cutover, so the `rollback` role
  refuses, and SEAD's update runbook gives no recovery for it. Delete the file
  only once each table has at least as many rows as in the backup's
  `row-counts-before`;
- you choose not to roll back, and keep the update without the rows it lost.

The role reads no variable you must set beyond the `install` role's. For its
own, see
[`roles/update/meta/argument_specs.yml`](roles/update/meta/argument_specs.yml).

#### Move sead-core alone to 1.4.4

Step 0 of the cutover order in SEAD's
[Token-key cutover](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/token-key-cutover.md)
asks for sead-core 1.4.2 or later on every node before any edge of the org
crosses the cutover. On a node whose `install_sead_ref` pins an earlier
sead-core, such as `47e799c2789c2ad9c9f0a5f5684ed972fbcd846e`, a third Compose
file moves sead-core alone and leaves every other service at that commit. Run
the following commands on the host, in the stack's directory,
`install_stack_dir`.

Write `compose.step0-sead-core.yml`, which sets only sead-core's image, by
the digest that
[`compose.production.yaml`](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/compose.production.yaml)
pins at the default `install_sead_ref`:

```sh
sudo tee compose.step0-sead-core.yml > /dev/null << 'COMPOSE'
services:
  sead-core:
    image: ghcr.io/stardome-technology/stardome-sead/sead-core:1.4.4@sha256:379865296dffbaad6c758e5306db2aeaf2475eb782666eaaa0c81b24f4cc92f6
COMPOSE
```

Add the file at the end of `COMPOSE_FILE` in `.env`, after the two standard
files:

```sh
sudo sed -i -f - .env << 'SED'
s/^COMPOSE_FILE=.*/COMPOSE_FILE='compose.yaml:compose.production.yaml:compose.step0-sead-core.yml'/
SED
```

Pull sead-core's image, then start sead-core alone:

```sh
sudo docker compose pull sead-core
sudo docker compose up -d sead-core
```

Once `sudo docker compose ps sead-core` shows it `healthy`, the node has
done step 0.

The override is only for step 0, and it's one-way. Once its sead-core has
opened the node's database, don't move the node to a commit that pins a
sead-core older than 1.4.2, the earliest that step 0 allows, even after you
delete the file. A sead-core older than 1.4.0 still opens the database, since
later versions only add tables and columns to it, but it doesn't know token-key
authorizations (event type 12). It ignores those that the database holds, and
the node silently goes back to its state before the cutover.

While the override is in place:

- Don't run the `install` playbook. The role fails, and changes nothing, while
  `compose.step0-sead-core.yml` is in the stack's directory or `.env` names
  it. Otherwise it would write `.env` again with only the two standard files,
  and sead-core would go back to the version that `install_sead_ref` pins.
- The node doesn't run the images that its `install_sead_ref` pins. The
  `update` and `rollback` roles still take it for a node at that commit,
  since they tell which commit a node is at from its Compose files, not from
  the images it runs.

Remove the override when you move the node to a commit that pins SEAD 1.4.4
or later, such as the default `install_sead_ref`. The `update` role runs the
`install` role, which then doesn't refuse and writes `.env` again without the
override, so you only delete `compose.step0-sead-core.yml` from the stack's
directory afterwards. Until you delete it, the `install` playbook fails.

### `rollback`

Rolls the SEAD stack back on a host that the `update` role updated, as SEAD's
[rollback runbook](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/rollback-runbook.md)
describes, to the commit that `install_sead_ref` pins. Set `install_sead_ref`
in your inventory back to the commit the node ran before the update, and keep
it there, so a later `install` run doesn't put the newer commit back without a
backup. Then run the `rollback` playbook:

```sh
ansible-playbook -i inventory.yml stardome.sead_node.rollback
```

The role allows a rollback only to 1.4.4 or later, the floor that the runbook
sets, since releases before 1.4.3 have a revocation defect that 1.4.3 fixed.
The role refuses a commit that pins edge-service 1.4.0 to 1.4.3, and 1.4.0 and
1.4.1 can also refuse to start, as [`update`](#update) describes.
With its refusal of a rollback across the token-key cutover, a node after the
cutover rolls back only to 1.4.4 or later. Until SEAD pins a release after
1.4.4, a node on 1.4.4 has no earlier SEAD release to roll back to. It can
still roll back to another commit that pins 1.4.4, such as
`e6d4b09ebd64f90eb8192d44da55161645285c56`, which differs from the default
commit only in its gateway, 0.2.1 instead of 0.2.2. A node on 0.1.0 can still
roll back to another commit that pins 0.1.0, which the runbook doesn't allow.
When the node ran a release
before 1.4.4, update it to a later release that fixes the problem instead. If the
failed update left `update-result` in its backup, a table lost rows, and the
`update` role refuses to run. Delete that file by hand only in the two cases that
[`update`](#update) gives.

The role takes the `install` role's variables, and runs that role to install
the previous files and start the stack. When the stack's Compose files are
already those at `install_sead_ref` and every service runs healthy, it
restores and restarts nothing, and does only steps 1, 3, 8, and 9. Otherwise
it:

1. picks the newest backup under `rollback_backup_dir`, `/var/backups/sead` by
  default, whose `pre-update-commit` is `install_sead_ref`;
2. checks, as the runbook's `diff` does, that the Compose files at
  `install_sead_ref` are those the backup recorded, and that they resolve,
  with the stack's `.env`, to the images in its `pre-update-images`;
3. installs `sqlite3` from Ubuntu's archive;
4. pulls the previous images while the stack still runs;
5. stops the stack;
6. restores `sead.db` and `sourcedata.db` from that backup, and
  `pin-service.db` when the backup holds it, then checks each with SQLite's
  `integrity_check`. It never touches `edge.db`;
7. runs the `install` role, which starts the stack and waits for each service
  to be healthy;
8. counts the rows, as `row-counts-rollback` in the backup's directory, and
  fails, naming each table with its counts, when a table has fewer rows than
  in `row-counts-before` or is gone;
9. deletes `update-result`, the marker of a failed update, from the backup's
  directory, so the [`update`](#update) role runs again. When step 8 fails,
  the marker stays.

The role always restores the databases, while the runbook restores them only
when needed. **The restore drops every row written since the update's
backup.**

When the stack's Compose files are already those at `install_sead_ref` but a
service isn't running or isn't healthy, as after a rollback whose start
failed, a rerun starts the stack and counts the rows, and doesn't restore the
databases again.

The role fails, and changes nothing, when:

- `install_compose_project_name` isn't `stardome-sead`, since the backup holds
  only that project's volumes;
- `install_sead_ref` pins edge-service `1.4.0` to `1.4.3`, whatever the node
  runs, even when the stack already runs at `install_sead_ref`, since the role
  rolls back only to 1.4.4 or later;
- no backup in `rollback_backup_dir` records `install_sead_ref` as the commit
  the node ran before an update, even when the stack already runs at
  `install_sead_ref`, as when you haven't set it back. Set `install_sead_ref`
  to that commit;
- that backup lacks `pre-update-images`, either Compose file it recorded,
  `row-counts-before`, `sead.db` or `sourcedata.db`, or holds one empty;
- the Compose files at `install_sead_ref` differ from those the backup
  recorded, or resolve to other images than its `pre-update-images`;
- the node runs edge-service `1.4.0` or later and `install_sead_ref` pins an
  edge-service before `1.4.0`, since a rollback never crosses SEAD's
  [token-key cutover](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/token-key-cutover.md).
  An edge-service image at `install_sead_ref` with no version tag counts as
  before `1.4.0`;
- the node's own edge-service image has no version tag, since the role can't
  then tell whether the rollback crosses the cutover.

In check mode, the role reports the pending rollback and stops before the
pull. When the stack already runs at `install_sead_ref`, it stops before it
counts the rows.

The runbook expects the stack to be healthy within 5 minutes. The `install`
role waits up to 600 seconds, so a slow rollback on a real node still
succeeds.

The role reads no variable you must set beyond the `install` role's. For its
own, see
[`roles/rollback/meta/argument_specs.yml`](roles/rollback/meta/argument_specs.yml).

### `remove`

Removes the SEAD node from a host, as step 4 of SEAD's
[Remove a Node](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/remove-node-runbook.md#4-stop-the-node-and-delete-its-volumes-and-key-files-removed-node)
procedure does. The role deletes the node's data and keys for good, so the
`site` playbook doesn't run it. Run the `remove` playbook on the removed host
alone:

```sh
ansible-playbook -i inventory.yml --limit <host> stardome.sead_node.remove
```

Steps 1 to 3 of the procedure, which revoke the node's edge on every peer,
stay by hand. The role fails, and changes nothing, unless one of these
variables is `true`:

- `remove_edge_revocation_accepted`, once step 3 shows that every peer lists
  the revocation. Set it in the removed host's `host_vars` only, and only
  after step 3.
- `remove_demo_org`, for an org that exists only for a demo, whose edge no
  peer needs to revoke.

The role reads `.env` in `remove_stack_dir` for the Compose project name and
the paths it names, and deletes:

- every container of the project, whatever its profile;
- the project's named volumes, and the volume `stardome-sead_edge_data`,
  which holds `edge.db`;
- the key files that `.env` names, and `edge_signing_key.hex`,
  `org_signing_key.hex`, `org_public_key.hex`, `token_signing_key.hex` and
  `token_public_key.hex` in `remove_key_dir`, but no other file there;
- gossip-node's identity key, `gossip-identity.key` in `GOSSIP_IDENTITY_DIR`;
- the gateway's auth secret and metrics token, `sead_auth_secret` and
  `gateway_metrics_token` in the stack's `secrets/` directory;
- `.env`, last.

It keeps the gateway's certificate and key, which the `gateway_tls` role owns,
the Compose files, and the directories that the `directories` and
`gateway_tls` roles create.

While a container of another Compose project uses `stardome-sead_edge_data`,
the role fails, naming that container, and deletes nothing, since two
edge-services on one `edge.db` reuse XMSS leaves. See
[Requirements](#requirements). Remove that container, then run the role
again.

If a line of `.env` isn't blank, a comment, or `NAME='value'`, the form the
`install` role writes, the role fails, naming the line by number, and deletes
nothing, since it can't tell what that line names. Fix the line, or run the
`install` playbook again to write `.env` anew, then run the role again.

If a run fails partway, run it again: `.env` goes last, so the next run still
finds what it names. If `.env` is lost, the role can't tell the node's
containers from another project's, so it fails while any container uses
`stardome-sead_edge_data`. Once none does, it deletes the five key files with
fixed names in `remove_key_dir`, the gateway's two secret files and
`stardome-sead_edge_data`. The project's containers and named volumes and
gossip-node's identity key stay; delete them by hand, as step 4 describes.

Then do step 5 of the procedure through the inventory: take the host out of
it, take the host's multiaddr out of each peer's `install_gossip_bootstrap`,
and run the `install` playbook on the peers one at a time, with `--limit`, as
[step 5](https://github.com/Stardome-technology/stardome-sead/blob/ded6a0983ebcfa29b98db5ae15b3b1a68f012fe0/docs/remove-node-runbook.md#5-drop-the-node-from-its-peers)
staggers the restarts.

You must set `remove_stack_dir`, the same path as `install_stack_dir`, and
`remove_key_dir`, the same path as `install_key_dir`. The role reads no
secret. For the other variables, see
[`roles/remove/meta/argument_specs.yml`](roles/remove/meta/argument_specs.yml).

### `demo_keys`

Generates a demo edge's keys for the `demo_create` playbook, which runs the
role before the `install` role. The `site` playbook doesn't run it. The role
runs SEAD's keygen twice at once on the machine that runs the playbook, from
the image that `demo_keys_keygen_image` pins by its digest. One run makes a
new edge signing key and the other a new token key pair. The role then sets
`install_edge_id`, `install_edge_signing_key`, `install_token_signing_key` and
`install_token_public_key` for the `install` role. It writes the edge's ID,
its public key, and its token public key to `demo_keys_edge_dir`, and keeps
the secret keys only in memory. Whether the keygen runs succeed or fail, the role
deletes the results that Ansible keeps of each run, which hold the keys.

You must set `demo_keys_edge_dir`, a directory on the machine that runs the
playbook. The role reads no secret. For its other variables, see
[`roles/demo_keys/meta/argument_specs.yml`](roles/demo_keys/meta/argument_specs.yml).

### `demo_enroll`

Enrolls a demo node's edge for the `demo_enroll` playbook, as
[Enroll the demo](#enroll-the-demo) describes. The `site` playbook doesn't run
it. From the node, the role posts to its own gateway the org genesis, then the
edge authorization, then the token-key authorization, which it reads from
`demo_enroll_envelope_dir` on the machine that runs the playbook. It stops,
naming the envelope, when sead-core refuses one, and takes an org or an edge
that sead-core already holds as posted, so you can run it again. It then sets
`COMPOSE_PROFILES='edge'` and adds edge-service to `GATEWAY_HEALTH_BACKENDS` in
`.env`, as the `install` role writes them with `install_edge_authorized:
true`, and starts the stack.

You must set `demo_enroll_envelope_dir`. The role reads the stack's directory
and the gateway's auth secret from `install_stack_dir` and
`install_sead_auth_secret`. For its other variables, see
[`roles/demo_enroll/meta/argument_specs.yml`](roles/demo_enroll/meta/argument_specs.yml).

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
