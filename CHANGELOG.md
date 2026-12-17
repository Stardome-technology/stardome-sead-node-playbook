# Changelog

This file lists the notable changes to the `stardome.sead_node` collection,
newest first. Its sections use the change types of
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and its versions
follow [Semantic Versioning](https://semver.org/). Each release on GitHub gives
its date and details.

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
