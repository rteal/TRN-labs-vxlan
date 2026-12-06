# Instructor delivery & recovery

VXLAN / BGP EVPN | Version 10 | Five 180-minute days, including 40-minute labs.

## Preparation and timing

Use the separate Version 10 teaching package: blocks 1–5 remain 20 minutes; blocks 6–7 are 15 minutes; break 60–70; lab 140–180. Complete access orientation and verify images before the timed lab (students may follow the illustrated guide during orientation). No extra time is added. Start each exercise from its designated checkpoint. Assign devices to pairs where appropriate, particularly Day 2's seven switch configurations. Prepare validated captures on the exact classroom image in case packet visibility is unavailable. The original ten start/complete configurations remain unchanged.

Before class verify `arista/ceos:latest`, the Arista Ubuntu host image, management subnet 172.30.30.0/24, short container names, sufficient CPU/RAM, and Linux bonding support (`sudo modprobe bonding` where required). Pre-test all 11 checkpoints, including the new intermediate Day 3. The licensed image is not included. The original user screenshot demonstrated deployment of all 11 nodes, not BGP or VXLAN correctness.

```bash
bash scripts/deploy.sh 1 complete
bash scripts/validate.sh 1
bash scripts/reset.sh 2 complete
bash scripts/validate.sh 2
bash scripts/reset.sh 3 asymmetric
bash scripts/validate.sh 3
bash scripts/reset.sh 3 complete
bash scripts/validate.sh 3
```

Repeat for Days 4–5. The asymmetric checkpoint must also be verified by capture, since validate.sh 3 only checks host connectivity and BGP. Reset destroys the current lab and unsaved changes; preserve evidence first. Use `bash scripts/reset.sh DAY complete` for recovery; use `bash scripts/reset.sh 3 asymmetric` only for the intermediate stage. Only one checkpoint runs at a time. Stop a fault exercise if it exceeds its time box; restore links or deploy the completed checkpoint before the next day. Do not promise lossless convergence.

## Day 1 — Manual HER and capture

**Time:** 0–8 underlay; 8–18 VXLAN; 18–23 flood-list break; 23–28 restore; 28–38 packet comparison; 38–40 validation.

Verify both underlay peers and remote VTEP routes. No Vxlan1 initially; VLAN 10 access is staged and Leaf1 Ethernet4 is shut. Manual lists: Leaf1 .12/.13; Leaf2 .11/.13; Leaf3 .11/.12. Break before Host3 traffic: cached ARP/MAC or dynamically learned VTEPs may mask the fault. Verify the effective list; if necessary reset Day 1 and configure Leaf3 last while Host3 is quiet. If membership persists, discuss the actual behavior.

After restoring lists, capture on both Leaf1 uplinks using `scripts/capture.sh`. Host1 ARP for Host3 should produce two separate outer unicast copies (10.255.1.12 and .13; source .11; UDP 4789; VNI 10010). After learning, one known-unicast request should traverse the tunnel toward Leaf3. Count per original frame, not every ping or reply. Inspect actual cEOS Linux interface mapping if capture fails; host capture only proves inner frames. Use validated instructor captures or mark unavailable. Three VTEPs require six directed static entries; adding a fourth updates three existing lists and adds one new list. EVPN automates discovery, not replication itself.

![VXLAN capability comparison](L2VXLAN.png)

The graphic compares this L2-only static lab with the course's EVPN IRB design. Static VXLAN may coexist with other routing designs, Type 5 is not mandatory for every routed flow, and ARP suppression is conditional.

Recovery: restore both static destinations on each leaf and validate; reset Day 1 complete if necessary.

## Day 2 — EVPN L2 and route import

**Time:** 0–5 baseline; 5–17 overlay; 17–22 remove lists; 22–28 compare routes; 28–35 RT fault; 35–38 MAC/IP/ARP; 38–40 restore.

Day2-start equals Day1-complete. Two EVPN peers per leaf and five per spine; borders peer but have no tenant service. IMET routes originate only from participating leaves. Verify next-hop preservation and extended communities. Type 2 supplies MAC/IP reachability; Type 3 supplies membership. If peering fails check Lo0 reachability, ASN, AF, communities, multihop. If routes exist but forwarding fails check RT, VNI, VLAN and effective lists.

RT mismatch on Leaf3 changes VLAN 10 service import/export but not BGP peer state. Inspect BGP RIB versus installed service state. Restore RT 10010:10010 (remove 10010:9999); verify Host3 connectivity. ARP suppression observation is conditional: MAC-only routes may coexist with MAC/IP routes; inspect bindings and actual ARP traffic. Do not claim suppression merely because Type 2 is present. If unconfigured or unsupported, discuss instead of changing global behavior. Recover to Day 2 complete if necessary.

## Day 3 — Asymmetric to symmetric IRB

**Time:** 0–5 baseline; 5–13 asym setup; 13–18 asym verify; 18–28 migration; 28–35 captures; 35–38 route inspection; 38–40 validate.

Asymmetric stage: both L2 VNIs and SVIs exist on all three leaves in TENANT-A, without L3 VNI or IP-VRF EVPN route targets. Remote SVIs use no autostate in this controlled lab; verify they are operational. Host3 moves to VLAN 20 and all hosts use scoped tenant routes, preserving management default. Apply the staged snippets in `exercises/day3/asymmetric/`. Recovery checkpoint: `bash scripts/reset.sh 3 asymmetric`. Test local gateway, ARP/MAC/IP binding, IMET membership, and cross-subnet ping. A captured Host1 request should use 10020 and Host3 reply 10010; inner DMAC is endpoint MAC. Validate behavior against the exact cEOS image before class.

Migration: apply `exercises/day3/symmetric/` to each leaf only after confirming the asymmetric stage. Remove nonlocal SVIs, VLAN 20 service on Leaf1/2; add L3 VNI 50001 and IP-VRF RD/RT. Leaf3 retains VLAN 10 L2 membership without an SVI, matching the original Day 3 complete snapshot. Host addresses stay unchanged. Both directions of routed traffic should use L3 VNI 50001 and egress router MAC. Check `show ip route vrf TENANT-A`, local gateways, Type 2 and Type 5, VTEP reachability. If symmetric path fails, check SVI placement and route import. If asym support or time is insufficient, deploy Day 3 complete or apply the original direct-symmetric CLI files to an untouched Day 3 start, and use validated captures or conceptual comparison for asymmetric IRB. Do not mix incomplete migration stages. Type 5 subnet routes are expected in the completed checkpoint; not universally required for every host flow.

Reference: https://www.arista.com/en/um-eos/eos-integrated-routing-and-bridging

## Day 4 — RFC 8950 and two failure domains

**Time:** 0–5 baseline; 5–15 convert; 15–23 borders; 23–28 external verify; 28–33 underlay failure; 33–38 external failure; 38–40 restore.

Leaf3 Ethernet1 to Spine1 Ethernet3 uses IPv6 link-local BGP after conversion; other path stays numbered. Verify IPv4 NLRI, negotiated extended next-hop capability, IPv6 next hop plus interface. If rejected, recover to day3-complete and demonstrate external routing with only the three border/external files; do not claim RFC 8950 works. Borders advertise external Type 5 172.16.100.0/24; ExtRTR needs return routes for both tenant subnets. Check external BGP, prefix filters, tenant RT and return routing.

Fail Leaf3 Ethernet1, record remaining path and overlay reachability. Restore before failing Border1 Ethernet3. Compare loss of transport path with external prefix path withdrawal. Depending on best path and redistribution, observe actual routes rather than assuming two installed equal-cost paths. Record ping probes lost and approximate interruption; not precision convergence. Restore both links and validate. Use Day 4 complete for recovery.

## Day 5 — All-active multihoming and isolation

**Time:** 0–5 baseline; 5–17 ESI/LACP; 17–22 route evidence; 22–28 access fault; 28–32 aliasing; 32–36 DF; 36–38 isolation; 38–40 restore.

Both Host2 bond members should be in the same active aggregator; matching ESI, ES-import RT and shared LACP system ID. Type 1 and Type 4 routes should be present. Do not connect both unbonded links. If LACP fails check actor/partner IDs, keys, member state, driver and access VLAN; if ES routes fail check ESI, ES-import RT, peers and forwarding support. Type 2 may be learned through one or both leaves; correlate ESI and per-EVI A-D paths rather than assuming two FIB entries. DF is service-dependent; controls applicable overlay BUM delivery, not all unicast. Split horizon prevents return to the originating segment.

Access failure: shut Leaf1 Ethernet4, verify remaining bond member and A-D withdrawal; restore. DF probe is temporary: `scripts/df-probe.sh` changes Leaf3 Ethernet3 to trunk (native VLAN20, tagged VLAN10), adds Host3 eth1.10 with 192.168.10.13/24 and generates ARP for unused .254. Capture both Host2 physical members; compare copies of the same original request. The script cleans up on exit, but verify Host3 eth1.10 is absent and Leaf3 Ethernet3 is access VLAN20. If cleanup fails, run `sudo docker exec Host3 ip link del eth1.10` from the workspace (only if it exists) and paste `exercises/day5/DF-Probe-Leaf3-Restore.txt` into Leaf3. The companion `DF-Probe-Leaf3.txt` contains the manual setup commands. Alternatively reset Day 5 complete. If probe or DF display is unsupported, record not observed; use verified captures or explanation. Do not present local Host1 traffic as proof of remote DF behavior.

Fabric isolation: with both bond links active, shut Leaf1 Ethernet1 and Ethernet2, leave Ethernet4 up. Inspect LACP membership and actual loss to Host3, and remote EVPN routes. Without core isolation handling, Host2 may keep sending to the isolated leaf. Do not assume any particular platform protection or zero loss. Restore both uplinks immediately, allow convergence, then validate. If time is short, make isolation an instructor demonstration. Reset Day 5 complete for recovery.

## Validation boundary and references

Static checks only; all new EOS commands, capture visibility, temporary VLAN probe, asymmetric forwarding, RFC 8950, multihoming, and timing need live validation. No synthetic captures or observed convergence results are included. References: Arista EOS VXLAN and EVPN manuals, integrated routing and bridging, RFC 7348/7432/8365/9135/9136/8950/8584, Containerlab cEOS documentation (links in README).
