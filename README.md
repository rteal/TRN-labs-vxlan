# VXLAN / EVPN training lab

Five 30-minute labs. Read the Student Guide and Instructor Guide before deployment.

## Start on your Ubuntu lab server

- Install Docker and Containerlab; import your licensed cEOS image as `ceos:4.33.11.2M`.
- Run `bash scripts/preflight.sh` (builds the Linux host image, loads bonding).
- Confirm management subnet 172.30.30.0/24 does not overlap existing Docker networks; edit all 10 YAML files if needed, including static mgmt addresses.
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
