*VXLAN / BGP EVPN | 5-DAY TRAINING*

# Hands-on lab workbook

Five progressive 40-minute exercises | Arista cEOS + Containerlab. Start each day from its designated checkpoint. The topology and addressing remain consistent; only the overlay and selected underlay adjacency change.

## Getting started — Accessing your Arista Labs environment

Complete this orientation before the timed Day 1 exercise, during the scheduled course orientation or before class. The screenshots show the provisioned sandbox workflow.

### 0.1–0.2 | Invitation and login

Before training, each participant receives a personalized Arista Labs email. Use your own link and password; do not share them.

> Hello __________!
> 
> Your lab module has been provisioned on Arista Labs. Arista Labs is a demonstration environment where you can test-drive Arista software.
> 
> Labs Login Link: [Your personalized link]
> 
> Coder Password: [Your assigned password]
> 
> Use the provided link to gain access to the lab. Further instructions will be provided on the lab’s webpage.
> 
> If you have any questions or need some help getting started, please contact labs-eng@arista.com.
> 
> Have fun and don’t worry! This is your dedicated lab environment; you can’t break a thing.
> 
> labs.arista.com — Arista Networks

Click Labs Login Link. On the Welcome to code-server screen, enter the Coder Password from your email in PASSWORD and click SUBMIT.

![login](lab-access/01-login.png)

### 0.3 | Explore the provisioned workspace

After login, the Sandbox Dashboard opens in browser-based Visual Studio Code. The training files are already present in /sandbox; no import, clone or new project is required.

![workspace](lab-access/02-workspace.png)

Explorer: configs/ contains startup configurations; exercises/ contains student commands; labs/ contains topology YAML; scripts/ contains management tools. Student-Guide.md is the interactive workbook, topology.png is the network drawing, and addressing-plan.csv lists addresses and interfaces.

The example dashboard reports cEOS-lab 4.37.0F, Containerlab 0.83.0, AVD 6.5.0, 16 CPUs, 64 GB RAM and 128 GB storage. Actual provisioned versions may differ.

### 0.4 | Open a terminal

Click the menu in the upper-left corner of VS Code, then choose Terminal > New Terminal.

![new terminal](lab-access/03-new-terminal.png)

A shell opens in an editor tab. Confirm the prompt shows /sandbox (or run pwd). This is the directory containing the training files.

![terminal](lab-access/04-terminal.png)

### 0.5 | Open the workbook beside the terminal

In Explorer, right-click Student-Guide.md and select Open to the Side as shown. If the raw Markdown opens, use Open Preview or the Markdown preview icon to display the formatted guide in the right editor group.

![guide menu](lab-access/05-guide-menu.png)

Keep the terminal on the left and the formatted Student Guide on the right. Scroll the guide independently to follow the exercises.

![guide preview](lab-access/06-guide-preview.png)

### 0.6 | Start Day 1

With the terminal and workbook side by side, scroll to Access and workflow. Deploy only when instructed. If a lab is already running, check with the instructor before resetting it.

![ready](lab-access/07-ready.png)

```bash
bash scripts/deploy.sh 1 start
```

Run the command from /sandbox. Containerlab parses the topology, creates the management network and may pull the Linux host image on first deployment.

![deploying](lab-access/08-deploying.png)

### 0.7 | Verify deployment and access devices

Wait until deployment returns to the shell prompt. The example output lists all 11 devices as running: eight cEOS nodes and three Linux hosts. Running containers do not by themselves prove that BGP or VXLAN is operational.

![deployed](lab-access/09-deployed.png)

Use the following commands in the workspace terminal. Exit each device session before issuing another workspace command, or open another terminal.

```bash
bash scripts/cli.sh Leaf1
bash scripts/host.sh Host1
```

The first command opens the EOS CLI; the second opens a Linux host shell. Use the Day 1 verification commands in the workbook to check underlay reachability. To recover a lab, consult your instructor before running the reset script; it destroys the existing lab and discards unsaved changes.

```bash
bash scripts/reset.sh 1 start
```

---

![Lab topology](topology.png)

### Access and workflow

```text
bash scripts/deploy.sh 1 start
bash scripts/cli.sh Leaf1
bash scripts/host.sh Host1
bash scripts/validate.sh 1
```

From the lab package root, paste the specified exercises/dayN/NODE.txt into the named switch CLI. Do not paste a full startup config into a live CLI. Run Linux commands inside the named host shell. Use a second terminal for tests.

## Day 1 | Manual flood lists

Goal: connect three VLAN 10 endpoints without EVPN and demonstrate BUM ingress replication. Host2 uses Leaf2 only.

### Head-end replication (HER) — why the flood list matters

Head-end replication (HER), also called ingress replication, is the data-plane mechanism used to distribute broadcast, unknown-unicast and multicast (BUM) traffic. The ingress VTEP creates a separate outer unicast VXLAN packet for each remote VTEP in the effective flood list for the VNI. The inner Ethernet frame is unchanged. The routed underlay does not need multicast routing for HER.

**Day 1 packet walk:** Host1 sends an ARP request for Host3 in VLAN 10 / VNI 10010. Leaf1 (10.255.1.11) sends one VXLAN copy to Leaf2 (10.255.1.12) and one to Leaf3 (10.255.1.13), both using UDP destination port 4789. The remote leaves decapsulate and flood locally. Host3 replies; after MAC learning, known unicast normally needs only one remote copy.

**Scaling:** N participating VTEPs require N − 1 remote destinations per VTEP and N × (N − 1) directed manual list entries for a full mesh in one VNI. Three VTEPs require six entries and two remote copies per flooded frame. Day 2 EVPN Type 3 IMET routes automate membership discovery; HER still replicates the remaining BUM traffic. Type 2 routes distribute MAC/IP reachability and may enable ARP suppression when configured.

![VXLAN capability comparison](L2VXLAN.png)

### Orientation and underlay (8 minutes)

```text
show ip bgp summary
show ip route 10.255.1.13
ping 10.255.1.13 source 10.255.1.11
```

On Leaf1, confirm both underlay neighbors and the remote VTEP route. Host1 is .11, Host2 .12, Host3 .13 in 192.168.10.0/24.

### Configure VXLAN (10 minutes)

Paste the Day 1 CLI files on Leaf1, Leaf2 and Leaf3. Each configures VNI 10010 and the two remote VTEPs. Example on Leaf1:

```text
interface Vxlan1
 vxlan source-interface Loopback1
 vxlan udp-port 4789
 vxlan vlan 10 vni 10010
 vxlan vlan 10 flood vtep 10.255.1.12 10.255.1.13
```

### Break before learning (5 minutes)

Before generating traffic toward Host3, remove its entry from Leaf1. Inspect the effective list; other sources can dynamically add a VTEP on some EOS releases. If Leaf3 is already learned, use the instructor recovery notes.

```text
configure terminal
interface Vxlan1
 no vxlan vlan 10 flood vtep
 vxlan vlan 10 flood vtep 10.255.1.12
end
show vxlan flood vtep
```

Host1: run sudo ip neigh flush dev eth1, then ping -c 3 192.168.10.13. Predict the result and compare it with a ping to Host2.

## Day 1 | Observe and restore

### Restore and observe (5 minutes)

```text
configure terminal
interface Vxlan1
 vxlan vlan 10 flood vtep 10.255.1.12 10.255.1.13
end
show vxlan flood vtep
show vxlan address-table
show mac address-table
```

Host1: flush neighbors, ping Host2 and Host3 again. Observe the MAC-to-VTEP table. The ingress VTEP creates one outer unicast VXLAN frame per remote VTEP in the effective flood list for a broadcast.

### Capture and compare HER with known unicast (10 minutes)

Open two additional workspace terminals (not EOS CLI sessions). Start one live capture on each Leaf1 uplink. Run the first command in terminal A and the second in terminal B:

```bash
sudo docker exec -it Leaf1 tcpdump -nn -e -vv -s 0 -i eth1 'udp dst port 4789'
```

```bash
sudo docker exec -it Leaf1 tcpdump -nn -e -vv -s 0 -i eth2 'udp dst port 4789'
```

Keep both captures running. In a third terminal connected to Host1, flush neighbors and ping Host3; then repeat the ping without flushing.

```bash
sudo ip neigh flush dev eth1
ping -c 4 192.168.10.13
ping -c 4 192.168.10.13
```

Press Ctrl+C in both capture terminals when the pings finish. Inspect the live tcpdump output from both uplinks. Identify outer source 10.255.1.11, remote destinations .12 and .13, UDP 4789, VNI 10010, inner broadcast MAC and ARP. Count copies of a single ARP request (expected two across the uplinks), then a single learned unicast echo request (expected one). Do not count replies or duplicate observations as additional replicas. If capture visibility is unavailable, use a verified instructor capture or mark not observed; host-side ARP alone cannot prove the outer VNI. Record results in `worksheets/Day1-HER.md`.

### Knowledge check (2 minutes)

Why does underlay reachability survive an overlay membership error? How many manual entries are required for N fully participating VTEPs? Expected: independent layers; N × (N − 1). Run `bash scripts/validate.sh 1` from the workspace and restore the full flood lists.

## Day 2 | EVPN Layer 2

### Baseline (5 minutes)

```text
show vxlan flood vtep
show vxlan address-table
show bgp evpn summary
```

Start from day2-start. The manual lists are present, but no EVPN peering is active.

### Establish the overlay (12 minutes)

Paste Day 2 CLI files on Spine1 and Spine2, then Leaf1, Leaf2, Leaf3, Border1 and Border2. Split the work across students if possible. Borders peer but do not originate tenant routes yet. Each leaf has a unique RD and a common VLAN 10 RT.

```text
show bgp evpn summary
show bgp evpn route-type imet
show bgp evpn route-type mac-ip
```

Expect two established EVPN peers per leaf and five per spine. Check that IMET routes from the two remote leaves use their originating VTEP IPs.

### Remove static flood lists (5 minutes)

```text
configure terminal
interface Vxlan1
 no vxlan vlan 10 flood vtep
end
show vxlan flood vtep
```

Repeat on all three leaves after EVPN is up. Generate Host1-to-Host2 and Host1-to-Host3 pings.

### Compare forwarding state (6 minutes)

```text
show bgp evpn route-type mac-ip
show bgp evpn route-type imet
show vxlan address-table
show running-config interfaces Vxlan1
```

Record one remote MAC and its next hop, the Type 3 route origin, and the common RT. Confirm no configured static flood list remains. Type 3 supplies membership, Type 2 supplies endpoint reachability; BUM still uses replication.

### Route-target mismatch (7 minutes)

On Leaf3 change only VLAN 10's RT:

```text
configure terminal
router bgp 65103
 vlan 10
  no route-target both 10010:10010
  route-target both 10010:9999
end
show bgp evpn summary
show bgp evpn route-type imet
show bgp evpn route-type mac-ip
show vxlan flood vtep
show vxlan address-table
```

Compare the BGP RIB with installed forwarding and membership. Host1: flush eth1 neighbors and ping Host3; compare Host2. Leaf3 should lose normal service after convergence while BGP remains established. Restore immediately by reversing the two RT commands (remove 10010:9999, add 10010:10010). Verify restored membership and connectivity.

### MAC/IP and ARP suppression (3 minutes)

On Leaf1 inspect `show bgp evpn route-type mac-ip`, `show vxlan address-table`, `show mac address-table`. Record MAC-only and MAC/IP routes if present. Generate fresh ARP on Host1 and observe using the Day 1 capture method if time permits. If suppression is enabled and bindings exist, a local response may avoid remote flooding. Otherwise record observed flooding or unavailable binding; do not assume Type 2 alone enables suppression. This is an observation exercise, not a configuration change. Use `worksheets/Day2-EVPN-Routes.md`.

### Restore and validate (2 minutes)

Confirm matching RTs, no static lists and all three host pings. Run `bash scripts/validate.sh 2`.

## Day 3 | Asymmetric and symmetric IRB

### Confirm L2 EVPN (5 minutes)

```text
show bgp evpn summary
show vxlan flood vtep
```

### Configure asymmetric IRB (8 minutes)

Paste `exercises/day3/asymmetric/LeafN.txt` on each of Leaf1, Leaf2 and Leaf3. Both VLANs and SVIs exist on every participating leaf in TENANT-A, with L2 VNIs 10010/10020 and no L3 VNI. The extra remote SVI uses `no autostate` for the controlled lab; do not use that setting indiscriminately in production. Leaf3 Ethernet3 moves to VLAN 20.

On Host3:

```bash
ip addr flush dev eth1
ip addr add 192.168.20.13/24 dev eth1
ip route replace 192.168.0.0/16 via 192.168.20.1
ip route replace 172.16.100.0/24 via 192.168.20.1
```

On Host1 and Host2 individually:

```bash
ip route replace 192.168.0.0/16 via 192.168.10.1
ip route replace 172.16.100.0/24 via 192.168.10.1
```

Scoped routes preserve the Docker management default. If necessary the instructor can recover to `bash scripts/reset.sh 3 asymmetric` (destructive; allow for deployment time).

### Verify asymmetric forwarding (5 minutes)

Ping Host3 from Host1, and Host1 from Host3. On Leaf1 and Leaf3 inspect `show ip route vrf TENANT-A`, `show ip arp vrf TENANT-A`, `show bgp evpn route-type mac-ip`, `show interfaces Vxlan1`. Repeat the Day 1 manual tcpdump captures on Leaf1 eth1 and eth2 while pinging. Stop both with Ctrl+C; record the asymmetric results before migrating. Expected request VNI 10020, reply VNI 10010; inner destination MAC is the destination host. Record actual results. If forwarding does not work, check SVI state, VNI mapping, neighbor resolution and MAC/IP bindings; consult instructor.

### Migrate to symmetric IRB (10 minutes)

Paste `exercises/day3/symmetric/LeafN.txt` on all three leaves. These remove unnecessary remote SVIs, remove VLAN 20 service from Leaf1/2, and add IP-VRF RD/RT and L3 VNI 50001. Leaf3 retains VLAN 10 L2 membership for observation, but no VLAN 10 SVI. Linux addressing is unchanged. If the asymmetric stage fails, the instructor may reset to day3-complete, or from an untouched day3-start use the original root Day 3 CLI files and host changes above. Do not apply the migration blindly to a partially failed configuration.

### Compare both architectures (7 minutes)

Restart the Day 1 manual tcpdump captures on Leaf1 eth1 and eth2. From Host1 ping 192.168.20.13, from Host3 ping 192.168.10.11. Stop both with Ctrl+C and compare with your asymmetric observations. Expected L3 VNI 50001 both directions for routed flows. Compare inner destination MAC (egress router versus destination host), SVI placement and tenant route tables. Complete `worksheets/Day3-IRB-Comparison.md`. If captures are unavailable, distinguish predicted behavior from evidence.

### Inspect routed EVPN advertisements (3 minutes)

```text
show ip route vrf TENANT-A
show bgp evpn route-type ip-prefix
show bgp evpn route-type mac-ip
show interfaces Vxlan1
```

Identify subnet Type 5 routes, available Type 2 IP bindings, and the IP-VRF RT. Type 5 is not required for every routed host flow.

### Knowledge check and validate (2 minutes)

Explain why symmetric IRB scales better and why the two directions use the same transit VNI. Run `bash scripts/validate.sh 3`. End in the original symmetric configuration for Day 4.

## Day 4 | Underlay and external routing

### Numbered baseline (5 minutes)

On Leaf3, record the IPv4 neighbor 10.0.0.12 on Ethernet1. On Spine1, the peer is 10.0.0.13 on Ethernet3. The other spine path stays numbered.

```text
show ip bgp summary
show ip bgp 10.255.1.11/32
```

### Convert one adjacency (10 minutes)

Paste exercises/day4/Spine1.txt and Leaf3.txt. The old /31 and neighbor are removed. IPv6 link-local peering and extended next-hop encoding are activated in IPv4 unicast AF.

```text
show ipv6 interface
show bgp neighbors
show ip bgp summary
show ip bgp 10.255.1.11/32
show ip route 10.255.1.11
```

Identify the fe80:: next hop and associated interface. If only the numbered path is selected, inspect the BGP paths and briefly shut Leaf3 Ethernet2 with instructor approval; restore immediately. VTEP transport remains IPv4.

### Border routing (8 minutes)

Paste Day 4 files on Border1, Border2 and ExtRTR. ExtRTR advertises 172.16.100.0/24. The borders import it into TENANT-A and export EVPN Type 5; tenant subnet prefixes return via BGP.

```text
show ip bgp vrf TENANT-A
show bgp evpn route-type ip-prefix
show ip route vrf TENANT-A
```

### Verify external connectivity (5 minutes)

Host1: `ping -c 4 172.16.100.1`. Check tenant route, Type 5 next hops and ExtRTR return routes. On Leaf3 record available paths to 10.255.1.11, noting that multipath selection depends on BGP attributes and capability.

### Underlay failure (5 minutes)

From Host3 run `ping -i 0.2 192.168.10.11`. On Leaf3:

```text
configure terminal
interface Ethernet1
 shutdown
end
show ip bgp summary
show ip route 10.255.1.11
show bgp evpn summary
show bgp evpn route-type ip-prefix
```

Compare the remaining spine path and EVPN routes. Record lost probes and recovery; restore Ethernet1 with `no shutdown` and wait for convergence before proceeding.

### External border failure (5 minutes)

Host1: run `ping -i 0.2 172.16.100.1`. On Border1 shut Ethernet3. Observe `show ip bgp vrf TENANT-A` on Border1 and `show bgp evpn route-type ip-prefix`, `show ip route vrf TENANT-A` on Leaf1. Compare the withdrawal of the affected direct path and continued Border2 reachability. Restore Ethernet3. Record actual loss and approximate recovery (ping interval is 0.2 seconds; not a precision measurement). Use `worksheets/Day4-Convergence.md`.

### Restore and validate (2 minutes)

Confirm both failed interfaces are restored, BGP reconverged and all routes are available. Run `bash scripts/validate.sh 4`.

## Day 5 | EVPN multihoming

### Inspect the baseline (5 minutes)

Host2 uses only Leaf2 Ethernet3 / eth1. Its Leaf1 Ethernet4 / eth2 link is down. Identify both independent VTEP addresses.

### Build shared Ethernet segment (12 minutes)

Paste Day 5 CLI files on Leaf1 and Leaf2. The shared ESI is 0000:0000:0000:0000:0010; ES import RT 02:00:00:00:00:10; LACP system ID 0200.0000.0010. Both use Port-Channel10 and VLAN 10. All-active is EOS default. In Host2 management shell, paste exercises/day5/Host2.sh. This removes IP addresses from member ports and creates an 802.3ad bond.

```text
cat /proc/net/bonding/bond0
ip addr show bond0
```

### Inspect control plane (5 minutes)

```text
show port-channel summary
show lacp neighbor
show bgp evpn route-type auto-discovery
show bgp evpn route-type ethernet-segment
show bgp evpn route-type mac-ip
show bgp evpn instance vlan 10
```

Record the ESI, DF and the two LACP member states. On Leaf3 inspect Host2 reachability and aliasing; actual path display depends on EOS.

### Fail an access member (6 minutes)

Run `ping -i 0.2 192.168.20.13` on Host2. Shut Leaf1 Ethernet4, inspect LACP and EVPN A-D withdrawal, then restore with `no shutdown`. Record lost probes; verify both bond members return before proceeding.

### Examine aliasing (4 minutes)

On Leaf3 inspect `show bgp evpn route-type mac-ip`, `show bgp evpn route-type auto-discovery`, `show bgp evpn route-type ethernet-segment`, `show vxlan address-table` and `show ip route vrf TENANT-A`. Correlate Host2's ESI with eligible PE paths. Record what the installed state actually shows; route display or traffic hashing may not demonstrate two paths on this image.

### Observe designated forwarding (4 minutes)

On Leaf1 and Leaf2 inspect `show bgp evpn instance vlan 10` and Type 4 routes; identify DF if displayed. The instructor may use the reversible remote BUM probe below to test actual overlay-to-segment flooding. Leaf3 retains VLAN 10 L2 membership, but Host3 normally belongs to VLAN 20. The probe temporarily adds a tagged VLAN 10 interface on Host3, preserving its native VLAN 20 connectivity.

From the workspace terminal, run:

```bash
bash scripts/df-probe.sh
```

The script captures on both Host2 bond member interfaces while Host3 generates ARP in VLAN 10 for unused address 192.168.10.254. It then removes the temporary VLAN interface and restores the Leaf3 access port. Compare the same request across the two interfaces; the DF should deliver remote BUM once per original request. Repeated requests are not duplicates. Verify output and capture visibility; if the probe is unsupported, discuss the predicted result and mark it not observed. Never infer DF behavior solely from a local Host1 broadcast.


### Fabric isolation (2 minutes)

With instructor approval, on Leaf1 shut both Ethernet1 and Ethernet2 while Ethernet4 remains up. Observe `cat /proc/net/bonding/bond0` on Host2 and continuous ping to Host3; inspect Leaf3 EVPN reachability. Do not assume automatic core-isolation protection or lossless forwarding. Restore both uplinks immediately using `no shutdown`; if convergence exceeds the time box, stop faults and recover.

### Restore and validate (2 minutes)

Verify all links, both bond members, EVPN sessions and end-to-end reachability; run `bash scripts/validate.sh 5`. Complete `worksheets/Day5-Multihoming.md`. If a result was not visible, mark it not observed rather than claiming success.
