# VXLAN / EVPN training lab

Five 40-minute labs. Read the Student Guide and Instructor Guide before deployment.

## Start on your Ubuntu lab server

- Install Docker and Containerlab; import your licensed cEOS image as `arista/ceos:latest`.
- Linux hosts use `ghcr.io/aristanetworks/aclabs/host-ubuntu`; Containerlab pulls the image if missing. No local build is needed.
- Before Day 5, run `sudo modprobe bonding` on the lab server if bonding is not already available.
- Confirm management subnet 172.30.30.0/24 does not overlap existing Docker networks; edit all 11 YAML files if needed, including static mgmt addresses.
- Run `bash scripts/deploy.sh 1 start` and wait for EOS and BGP convergence.
- Enter `bash scripts/cli.sh Leaf1` or `bash scripts/host.sh Host1`.
- Paste the contents of `exercises/dayN/NODE.txt` into the corresponding EOS CLI as directed by the student guide. Do not paste full checkpoint configs into a live CLI.
- Run `bash scripts/validate.sh 1` after completing Day 1. Replace 1 with the day number.
- To begin another day: `bash scripts/reset.sh 2 start`. This destroys the existing training lab and all unsaved changes. All checkpoints use the same lab name, so only one runs at a time.
- For a completed reference state: `bash scripts/reset.sh 2 complete`.
- Remove lab: `bash scripts/destroy.sh`.

## Scope and validation

Static file checks only; no Docker or licensed cEOS runtime is available in the authoring environment. No captures or live command outputs are included. Check the exact release's CLI and data-plane support before class, particularly RFC 8950, EVPN all-active MH, Linux bonding and VXLAN routing. The management login is lab-only (admin/admin); do not expose it outside the isolated lab. Host routes are scoped to tenant and external prefixes to preserve Docker management connectivity. Day 4 changes only Leaf3--Spine1; all other fabric links retain IPv4 /31 addressing. Day 5 uses a locally administered LACP system ID and ES-import RT rather than the earlier illustrative all-zero prefix. Leaf3 retains VLAN 10 for L2 EVPN observation while routing its local VLAN 20. The package does not include the proprietary cEOS image.

References: https://containerlab.dev/manual/kinds/ceos/ ; https://www.arista.com/en/um-eos/eos-vxlan-configuration ; https://www.arista.com/en/um-eos/eos-configuring-evpn ; https://www.arista.com/en/um-eos/eos-sample-configurations ; https://www.rfc-editor.org/rfc/rfc8950.html ; https://lab-it-up.com/arista-vxlan-evpn-bgp-unnumbered/ .

## Version 3 interface numbering
All interfaces follow the revised topology.png. Host2 uses eth1 toward Leaf2 (active on Days 1–4), eth2 toward Leaf1 (enabled on Day 5). Day 4 converts Leaf3 Ethernet1 to Spine1 Ethernet3. Border external ports are Ethernet3. IP addresses and ASNs are unchanged.

## Version 4 topology layout
All eleven topology YAML files reside in `labs/` and reference `../configs/dayN-state/NODE.cfg`. From the package root, deploy directly with `sudo containerlab deploy -t labs/day1-start.clab.yml`, or use the existing management scripts. The cEOS image tag is `arista/ceos:latest`; ensure your licensed local image is tagged accordingly. The Linux host image and network configurations are unchanged.

## Version 7 container names
All topology files use `prefix: ""`. Docker container names are now the node names (e.g. `Leaf1`, `Host1`). The CLI, host and validation scripts use these names. Destroy any previous version using its original topology before deploying version 7. Node names must be unique across running and stopped Docker containers on the server; do not run multiple training fabrics with these names simultaneously.

## Version 10 — expanded 40-minute labs
Day 3 adds an intermediate `day3-asymmetric` checkpoint: `bash scripts/reset.sh 3 asymmetric` (destructive). Normal student workflow is incremental: apply `exercises/day3/asymmetric/` then `exercises/day3/symmetric/`. The previous Day 3 root CLI files remain a direct symmetric-only fallback from day3-start. Existing ten start/complete snapshots are unchanged. Worksheets and `scripts/capture.sh` support the new observation exercises. All new configurations, capture visibility, DF behavior, and convergence require live validation in the provisioned sandbox.

The supervised `scripts/df-probe.sh` temporarily tags VLAN 10 on Host3 and restores Leaf3 Ethernet3 to access VLAN 20. See instructor guide for manual recovery. This probe is not included in startup configs.
