# Changelog

This file lists the notable changes to the `stardome.sead_node` collection,
newest first. Its sections use the change types of
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and its versions
follow [Semantic Versioning](https://semver.org/). Each release on GitHub gives
its date and details.

## 0.3.0

### Changed

- The `install` role installs gateway 0.2.2 by default, with SEAD 1.4.4 as
  before. Gateway 0.2.2 rejects a pin whose token isn't bound to a payload
  hash, or whose request doesn't carry the matching hash, as with pins from a
  pin-service before SEAD 1.4.4. It also fixes how `/verify` decodes
  attestations, and `/verify` now answers `ATTESTATION_UNDECODABLE` for one
  that it fetches but can't decode.
- The `install` role fails, before it changes anything, on a node that holds
  the override from step 0 of the token-key cutover: while
  `compose.step0-sead-core.yml` is in the stack's directory or `.env` names it.
  To move such a node on, run the `update` playbook to SEAD 1.4.4 or later with
  the file still in place, then delete the file, as "Move sead-core alone to
  1.4.4" in the README describes. The `update` and `rollback` roles don't
  refuse such a node.

## 0.2.0

### Added

- The `install` role and playbook, which install and start the SEAD stack,
  SEAD 1.4.4 and gateway 0.2.1 by default. Edge-service starts once you enroll
  the node's edge by hand.
- The `update` role and playbook, which back up the databases and update the
  stack to the commit that `install_sead_ref` pins, also across the token-key
  cutover.
- The `rollback` role and playbook, which roll an updated stack back to the
  commit it ran before. The role refuses a commit that pins edge-service 1.4.0
  to 1.4.3, so a node after the token-key cutover rolls back only to 1.4.4 or
  later. Releases before 1.4.3 have a revocation defect that 1.4.3 fixed, and
  1.4.0 and 1.4.1 can also refuse to start.
- The `remove` role and playbook, which remove the SEAD node and its data and
  keys from a host.
- The `demo_create` and `demo_enroll` playbooks, with the `demo_keys` and
  `demo_enroll` roles, which create a demo node and enroll its edge.

### Fixed

- The `directories` role creates a missing parent of a directory it manages as
  `root:root` with mode `0755`, and leaves an existing parent unchanged. On a
  host that 0.1.0 prepared, the stack directory and `/var/lib/sead` can be
  `10001:10001` with mode `0700`: set both to `root:root` with mode `0755` by
  hand.

## 0.1.0

### Added

- The `directories`, `firewall`, `docker`, and `gateway_tls` roles, and the
  `site` playbook that applies them.
