*VXLAN / BGP EVPN | 5-DAY TRAINING*

# Hands-on lab workbook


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

*The screenshots in this orientation show the earlier 40-minute workbook; Day 2 now runs for 90 minutes.*

### 0.6 | Start Day 1

With the terminal and workbook side by side, scroll to Access and workflow. Deploy only when instructed. 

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

### Orientation and underlay

```text
show ip bgp summary
show ip route 10.255.1.13
ping 10.255.1.13 source 10.255.1.11
```

On Leaf1, confirm both underlay neighbors and the remote VTEP route. Host1 is .11, Host2 .12, Host3 .13 in 192.168.10.0/24.

### Configure VXLAN

Paste the Day 1 CLI files on Leaf1, Leaf2 and Leaf3. Each configures VNI 10010 and the two remote VTEPs. Example on Leaf1:

```text
interface Vxlan1
 vxlan source-interface Loopback1
 vxlan udp-port 4789
 vxlan vlan 10 vni 10010
 vxlan vlan 10 flood vtep 10.255.1.12 10.255.1.13
```

### Break before learning

Before generating traffic toward Host3, remove its entry from Leaf1. Inspect the effective list; other sources can dynamically add a VTEP on some EOS releases. 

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

### Restore and observe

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

### Capture and compare HER with known unicast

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

Press Ctrl+C in both capture terminals when the pings finish. Inspect the live tcpdump output from both uplinks. Identify outer source 10.255.1.11, remote destinations .12 and .13, UDP 4789, VNI 10010, inner broadcast MAC and ARP. Count copies of a single ARP request (expected two across the uplinks), then a single learned unicast echo request (expected one). Do not count replies or duplicate observations as additional replicas. 
Record results in `worksheets/Day1-HER.md`.

### Knowledge check

Why does underlay reachability survive an overlay membership error? How many manual entries are required for N fully participating VTEPs? Expected: independent layers; N × (N − 1). Run `bash scripts/validate.sh 1` from the workspace and restore the full flood lists.

## Day 2 | BGP EVPN Layer 2

**Student lab workbook • 90 minutes • Arista cEOS / Containerlab**


### Objectives

- Migrate traditional VXLAN from manual flood lists to BGP EVPN.
- Distinguish IPv4 underlay sessions from EVPN overlay sessions and trace next-hop preservation.
- Correlate Type 3 IMET membership and Type 2 MAC/IP advertisements with installed forwarding state.
- Use Wireshark through the Containerlab extension to inspect EVPN signaling, dynamic HER and known-unicast forwarding.
- Diagnose a route-target mismatch and an overlay peering failure independently.
- Restore the original Day 2 completed state for Day 3.

### Lab topology and preparation

![Version 14 lab topology](topology.png)

The eight cEOS devices and three Linux hosts utilize the same interfaces from Day 1. VLAN 10 maps to VNI 10010. Host2 uses Leaf2 only and its second link remains down. 

No tenant VRF, anycast gateway or external routing is needed today.

<div class="pagebreak"></div>

### Reference information

| Device | BGP Loopback0 | VTEP Loopback1 | ASN |
|---|---|---|---:|
| Spine1 | 10.255.0.1 | — | 65000 |
| Spine2 | 10.255.0.2 | — | 65000 |
| Leaf1 | 10.255.0.11 | 10.255.1.11 | 65101 |
| Leaf2 | 10.255.0.12 | 10.255.1.12 | 65102 |
| Leaf3 | 10.255.0.13 | 10.255.1.13 | 65103 |
| Border1 | 10.255.0.21 | 10.255.1.21 | 65201 |
| Border2 | 10.255.0.22 | 10.255.1.22 | 65202 |

| Host | Tenant IP /24 | Attachment |
|---|---|---|
| Host1 | 192.168.10.11 | Leaf1 Ethernet3 / eth1 |
| Host2 | 192.168.10.12 | Leaf2 Ethernet3 / eth1 |
| Host3 | 192.168.10.13 | Leaf3 Ethernet3 / eth1 |

Common RT: `10010:10010`. Each leaf will use its own Loopback0 address followed by `:10010` as its RD. Leaf1 uplinks Ethernet1 and Ethernet2 correspond to Linux eth1 and eth2 inside its cEOS container.

### Access and workflow

Log in using your individual Arista Labs invitation. In the Sandbox Dashboard, 
open Terminal > New Terminal and confirm `pwd` shows `/sandbox`. 

Open this Markdown guide in preview beside the terminal. Refer to the Getting started section of this handbook for illustrated login steps.

Deploy only if no lab is running; otherwise, reset to the Day 2 starting checkpoint. Reset destroys unsaved work.

```bash
bash scripts/deploy.sh 2 start
## OR, if a lab is already running:
bash scripts/reset.sh 2 start
```

Use `bash scripts/cli.sh Leaf1` to access EOS, or `bash scripts/host.sh Host1` to access a Linux host. Substitute the device name as needed. 

Run EOS commands in the switch CLI, Linux commands in the named host shell, and Docker commands in the workspace terminal. 


<div class="pagebreak"></div>

### Wireshark in the Containerlab extension

Use the provisioned VS Code workspace rather than launching tcpdump or a capture script. Before the timed exercise, confirm the extension can open a capture.

1. Select the **Containerlab** icon in the left Activity Bar. Expand the running `vxlan-training` lab, then expand **Leaf1** to reveal its interfaces.
2. Select the capture/Wireshark icon beside `eth1`, or right-click the interface and choose **Capture**. If prompted for a capture method, choose **Wireshark VNC** (browser-based Wireshark). The exact menu label may differ with the installed extension version.
3. Repeat for `eth2`; if the extension supports selecting multiple interfaces in a single capture, select both instead. Keep both capture views available because ECMP can distribute flows across uplinks.
4. In Wireshark, use the display filter bar (not the capture filter) to enter the filters below. Press Enter. Expand protocol details in the packet-details pane. Stop via the red square when finished.

| Display filter | What to inspect |
|---|---|
| `bgp` | BGP messages on the captured links |
| `bgp && ip.addr == 10.255.0.11` | Leaf1 loopback-based overlay sessions |
| `bgp.type == 2` | BGP UPDATE messages (inspect NLRI to distinguish address families) |
| `vxlan` | VXLAN packets and VNI |
| `vxlan && arp` | Encapsulated ARP requests/replies |
| `vxlan && icmp` | Encapsulated ICMP traffic |
| `vxlan.vni == 10010` | VLAN 10 overlay traffic |

If no capture window opens, check that the lab is running and refresh the extension.

Extension reference: [Containerlab VS Code extension](https://containerlab.dev/manual/gui/vsc-extension/) and [packet capture workflow](https://containerlab.app/guides/labs/). Menu wording is version-dependent. 

<div class="pagebreak"></div>

### Step 1 | Establish the EVPN overlay

**Goal:** Build the control plane while retaining the existing static flood lists.

Before applying any overlay configuration, start Wireshark captures on Leaf1 eth1 and eth2 as described above. Apply the display filter `bgp && ip.addr == 10.255.0.11`. Keep the captures running during configuration.

Open the files in `exercises/day2/` in Explorer. Paste each complete incremental CLI file into its matching switch, in this order: Spine1, Spine2, Leaf1, Leaf2, Leaf3, Border1, Border2. Do not paste full startup configs.

Review the following excerpt from `exercises/day2/Leaf1.txt` before applying that file:

```text
router bgp 65101
 neighbor 10.255.0.1 remote-as 65000
 neighbor 10.255.0.1 update-source Loopback0
 neighbor 10.255.0.1 ebgp-multihop 3
 neighbor 10.255.0.1 send-community extended
 vlan 10
  rd 10.255.0.11:10010
  route-target both 10010:10010
  redistribute learned
 exit
 address-family evpn
  neighbor 10.255.0.1 activate
```

This is an explanation excerpt, not the full configuration; the actual file also includes Spine2. The existing IPv4 peers use numbered links and the EVPN peers use Loopback0. 

The spine files configure `next-hop-unchanged` on overlay neighbors so the originating VTEP remains the next hop rather than a spine.

On Leaf1, Spine1 and Border1:

```text
show ip bgp summary
show bgp evpn summary
show running-config section router bgp
```

On Leaf1:

```text
show ip route 10.255.0.1
show ip route 10.255.1.13
show bgp evpn route-type imet
```

| Device | Expected IPv4 peers | Expected EVPN peers | Observed EVPN peers |
|---|---:|---:|---|
| Leaf1 | 2 | 2 | |
| Spine1 | 5 | 5 | |
| Border1 | 2 | 2 | |

**Wireshark observation:** 

Locate a BGP OPEN for the loopback-based session and expand the optional parameters / multiprotocol capability. 

Identify AFI 25 / SAFI 70 (L2VPN EVPN). Find UPDATE messages and inspect MP_REACH_NLRI, route type and next hop. Do not confuse the numbered IPv4 underlay session with the overlay. Record the peer loopbacks and whether the capability was advertised. Leave the capture running into Step 2 if practical.

**Checkpoint:** 

Two EVPN sessions per leaf and border, five per spine. Borders participate in the overlay but have no VLAN 10 service configured. If sessions do not establish, inspect loopback reachability, remote ASN, source interface and EVPN AF activation before moving on.

<div class="pagebreak"></div>

### Step 2 | Inspect Type 3 routes and migrate flood lists

On Leaf1 and Spine1:

```text
show bgp evpn route-type imet
show bgp evpn route-type imet detail
```

Identify the Type 3 routes originated by Leaf2 and Leaf3. Record RD, RT, originating VTEP/next hop and VNI where displayed. A route can have multiple paths through the spines; count unique originating VTEPs, not BGP paths. Local-origin next-hop display may differ from received routes.

| Origin | RD | RT | Remote VTEP | VNI |
|---|---|---|---|---|
| Leaf2 | | | | |
| Leaf3 | | | | |

In Wireshark, use `bgp.type == 2` with the Leaf1 loopback filter to examine a captured IMET advertisement. Expand MP_REACH_NLRI and the EVPN NLRI; identify route type 3, RD, originating router IP and the PMSI tunnel attribute (ingress replication), where decoded. Compare the advertised next hop with the CLI.

After EVPN is established, remove manual lists on **all three leaves**:

```text
configure terminal
interface Vxlan1
 no vxlan vlan 10 flood vtep
end
show running-config interfaces Vxlan1
show interfaces Vxlan1
show vxlan flood vtep
```

Repeat Host1 pings to Host2 and Host3. Check that the effective flood list still contains the other two leaf VTEPs. Look for EVPN as the flood-list source where EOS displays it. Static configuration must be absent, and the actual imported IMET membership must agree with the forwarding list.

**Question:** 

Why do the border switches not appear in the VLAN 10 flood list, even though they have EVPN peers?

Answer: ___________________________________________________________

**Checkpoint:** 

Connectivity survives removal of the manual lists. The replication mechanism remains HER; EVPN now supplies membership.

<div class="pagebreak"></div>

### Step 3 | Trace Type 2 endpoint advertisements

Keep or restart the overlay BGP capture before generating host traffic. On Host3, record the real MAC with `ip link show eth1`; ping Host1 to refresh learning. On Host1 ping Host3, then record its neighbor entry using `ip neigh show dev eth1`.

On Leaf3, Spine1 and Leaf1:

```text
show bgp evpn route-type mac-ip
show bgp evpn route-type mac-ip detail
show mac address-table
show vxlan address-table
```

Trace Host3's MAC from local learning on Leaf3 to the EVPN route on Spine1 to remote forwarding on Leaf1. Spines distribute routes but need not install tenant MAC forwarding entries.

In Wireshark, examine a captured UPDATE with EVPN route type 2. Expand the MAC/IP advertisement, RD, MAC length/address, optional IP length/address, and label/VNI fields as decoded. Inspect the extended communities for the RT and the MP_REACH next hop. Host traffic may not generate a fresh UPDATE if the MAC is already learned; use an earlier captured UPDATE or mark it not observed.

#### Type 2 observation worksheet

| Field | Host3 route observed |
|---|---|
| Actual host MAC | |
| Optional IP binding (or absent) | |
| RD | |
| RT | |
| VNI | |
| Originating VTEP next hop at Spine1 | |
| Originating VTEP next hop at Leaf1 | |
| Remote MAC-to-VTEP entry at Leaf1 | |

On Leaf1, compare the overlay route's next hop with `show ip route 10.255.1.13`. The underlay resolves the outer destination through a spine; the overlay still identifies Leaf3 as the tunnel destination. Record the actual route paths; multipath is not guaranteed for every prefix.

**Questions:** Why are the RD and RT different concepts? Why is the spine IP not the desired VXLAN destination? Can a Type 2 route carry only a MAC address?

___________________________________________________________________

<div class="pagebreak"></div>

### Step 4 | Compare BUM, known unicast and ARP suppression

Stop the BGP captures and start new Wireshark captures on Leaf1 eth1 and eth2 through the Containerlab extension. Apply `vxlan && arp` initially. From Host1:

```bash
sudo ip neigh flush dev eth1
ping -c 4 192.168.10.13
ping -c 4 192.168.10.13
ip neigh show dev eth1
```

Stop both captures. Locate the first ARP request, then change the display filter to `vxlan && icmp` to locate a later learned ICMP echo request. Expand outer Ethernet/IP/UDP, VXLAN and inner Ethernet/ARP or IP/ICMP. For each, record outer source/destination IP, inner destination MAC, VNI and number of copies. Ignore replies and repeated requests when counting replicas.

| Observation | Expected with dynamic HER | Observed |
|---|---|---|
| Flood-list source | EVPN IMET | |
| VNI | 10010 | |
| ARP request remote copies | 2 if flooded | |
| Learned unicast remote copies | 1 | |
| Host3 MAC/IP binding present? | Depends on learning | |

Expected if ARP is flooded: two remote copies of one request; one copy for a learned unicast echo request. If ARP suppression is active and a usable binding exists, a local response may eliminate that ARP flood. A Type 2 route alone does not prove suppression. Do not enable additional features in this exercise. If Wireshark or VXLAN visibility is unavailable, mark not observed; do not claim a packet-level result based solely on control-plane output.

<div class="pagebreak"></div>

### Step 5 | Break and repair route-target membership

**Goal:** Demonstrate a service failure while EVPN sessions remain established. First confirm Step 4 connectivity. On Leaf3:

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

On Leaf1, repeat the EVPN and forwarding checks. On Host1:

```bash
sudo ip neigh flush dev eth1
ping -c 3 -W 2 192.168.10.13
ping -c 3 -W 2 192.168.10.12
```

Compare BGP route visibility to installed service membership. Depending on route retention and convergence, mismatched routes may remain visible or disappear. Do not expect all BGP tables to behave identically. Underlay reachability should remain intact, Host3 should lose normal service after convergence, and Host2 should still be reachable.

| Check | Before fault | During fault | After repair |
|---|---|---|---|
| Leaf1 VTEP ping to Leaf3 | | | |
| EVPN sessions | | | |
| Leaf1 effective flood list | | | |
| Host1 to Host3 ping | | | |
| Host1 to Host2 ping | | | |

Restore immediately on Leaf3:

```text
configure terminal
router bgp 65103
 vlan 10
  no route-target both 10010:9999
  route-target both 10010:10010
end
```

Verify that the original RT, membership, forwarding state and pings return. 

<div class="pagebreak"></div>

### Step 6 | Test EVPN control-plane redundancy

**Goal:** Isolate an EVPN adjacency failure without shutting a physical link. This new exercise is reversible and uses the existing overlay configuration. Perform only after Step 5 is fully restored.

Start an overlay BGP Wireshark capture on both Leaf1 uplinks before the fault. On Leaf1 record `show ip bgp summary`, `show bgp evpn summary`, `show bgp evpn route-type imet`, `show bgp evpn route-type mac-ip` and `show vxlan flood vtep`. On Host1 start `ping -i 0.5 192.168.10.13` in a separate terminal.

On Leaf1 disable just the Spine1 EVPN address-family activation:

```text
configure terminal
router bgp 65101
 address-family evpn
  no neighbor 10.255.0.1 activate
end
show ip bgp summary
show bgp evpn summary
show bgp evpn route-type imet
show bgp evpn route-type mac-ip
show vxlan flood vtep
```

The numbered IPv4 peers should remain up; the Spine2 overlay peer should remain established. Leaf1 should still receive the relevant remote routes through Spine2 after convergence. Record actual packet loss and whether the installed flood destinations changed. Stop the ping with Ctrl+C.

Restore the original EVPN activation immediately:

```text
configure terminal
router bgp 65101
 address-family evpn
  neighbor 10.255.0.1 activate
end
show bgp evpn summary
```

| Observation | Normal | One EVPN peer removed | Restored |
|---|---|---|---|
| IPv4 peers | | | |
| EVPN peers | | | |
| Remote IMET origins | | | |
| Host3 reachable | | | |

Inspect captured BGP messages around the fault and recovery, including withdrawals or renewed advertisements where present. A session loss may invalidate paths without explicit UPDATE withdrawals from that peer. Stop the captures.

If EOS rejects the change or the remaining peer is not healthy, stop and restore. Do not disable both overlay peers. This is a control-plane path test, not an underlay ECMP test. No specific convergence time is guaranteed.

<div class="pagebreak"></div>

### Step 7 | Restore and validate

Confirm all RTs are correct, Leaf1 has both overlay peers, all three leaves have no configured static flood list, and Host1 reaches both other hosts. Run from the workspace:

```bash
bash scripts/validate.sh 2
```

If necessary, `bash scripts/reset.sh 2 complete` recovers the original completed state (destructive). Do not advance to Day 3 until the fabric is restored.

### Lab review and completion checklist

| Check | Result / evidence |
|---|---|
| All overlay peers established | |
| Manual flood lists removed | |
| Type 3 membership matched installed flood list | |
| Type 2 MAC next hop matched remote VTEP | |
| Wireshark BGP and VXLAN captures recorded or marked not observed | |
| RT mismatch diagnosed and repaired | |
| Single-overlay-peer fault restored | |
| Final validation passed | |

**Review questions**

1. Which address family advertises VTEP loopback reachability? Which advertises tenant MAC reachability?
2. What happens to HER when EVPN replaces static flood lists?
3. What does a Type 3 route tell the receiving VTEP that a Type 2 route does not?
4. Why can BGP EVPN sessions remain healthy during an RT mismatch?
5. What is the difference between an EVPN next hop and the underlay forwarding next hop?
6. What evidence would demonstrate ARP suppression instead of ordinary flooding?

<div class="pagebreak"></div>

### Troubleshooting order

| Symptom | First check |
|---|---|
| EVPN peer absent | Loopback0 reachability, ASN, AF activation |
| EVPN up; no remote membership | Type 3 routes, RT import, VLAN/VNI mapping |
| Membership present; host fails | Local host/access link, Type 2 route, MAC table |
| Remote next hop unreachable | IPv4 underlay route to Loopback1 |
| No packets in capture | Capture on both uplinks; check tool and visibility |


Additional reference: [Arista ATD L2 EVPN Services](https://labguides.testdrive.arista.com/2024.3/data_center/l2_evpn/) and [EOS 4.37 EVPN commands](https://www.arista.com/en/um-eos/eos-evpn-and-vcs-commands).

## Day 3 | Asymmetric and symmetric IRB

### Confirm L2 EVPN

```text
show bgp evpn summary
show vxlan flood vtep
```

### Configure asymmetric IRB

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

### Verify asymmetric forwarding

Ping Host3 from Host1, and Host1 from Host3. On Leaf1 and Leaf3 inspect `show ip route vrf TENANT-A`, `show ip arp vrf TENANT-A`, `show bgp evpn route-type mac-ip`, `show interfaces Vxlan1`. Repeat the Day 1 manual tcpdump captures on Leaf1 eth1 and eth2 while pinging. Stop both with Ctrl+C; record the asymmetric results before migrating. Expected request VNI 10020, reply VNI 10010; inner destination MAC is the destination host. Record actual results. If forwarding does not work, check SVI state, VNI mapping, neighbor resolution and MAC/IP bindings; 

### Migrate to symmetric IRB

Paste `exercises/day3/symmetric/LeafN.txt` on all three leaves. These remove unnecessary remote SVIs, remove VLAN 20 service from Leaf1/2, and add IP-VRF RD/RT and L3 VNI 50001. Leaf3 retains VLAN 10 L2 membership for observation, but no VLAN 10 SVI. Linux addressing is unchanged. If the asymmetric stage fails, the instructor may reset to day3-complete, or from an untouched day3-start use the original root Day 3 CLI files and host changes above. Do not apply the migration blindly to a partially failed configuration.

### Compare both architectures

Restart the Day 1 manual tcpdump captures on Leaf1 eth1 and eth2. From Host1 ping 192.168.20.13, from Host3 ping 192.168.10.11. Stop both with Ctrl+C and compare with your asymmetric observations. Expected L3 VNI 50001 both directions for routed flows. Compare inner destination MAC (egress router versus destination host), SVI placement and tenant route tables. Complete `worksheets/Day3-IRB-Comparison.md`. If captures are unavailable, distinguish predicted behavior from evidence.

### Inspect routed EVPN advertisements

```text
show ip route vrf TENANT-A
show bgp evpn route-type ip-prefix
show bgp evpn route-type mac-ip
show interfaces Vxlan1
```

Identify subnet Type 5 routes, available Type 2 IP bindings, and the IP-VRF RT. Type 5 is not required for every routed host flow.

### Knowledge check and validate

Explain why symmetric IRB scales better and why the two directions use the same transit VNI. Run `bash scripts/validate.sh 3`. End in the original symmetric configuration for Day 4.

## Day 4 | Underlay and external routing

### Exercise 1 | Convert the complete underlay to RFC 5549 / RFC 8950

**Goal:** Replace all ten numbered IPv4 eBGP fabric adjacencies with interface-based eBGP over IPv6 link-local addresses. Continue to advertise IPv4 loopback routes with IPv6 next hops. RFC 8950 supersedes RFC 5549.

Start from `day4-start`, which is the numbered Day 3 completed fabric. If needed, deploy `bash scripts/deploy.sh 4 start` when no lab is running, or `bash scripts/reset.sh 4 start` to replace an existing lab (destructive). Use the workspace management sessions throughout the migration.

**Scope:** Both spines, all three leaves and both border VTEPs participate. The two Border-to-ExtRTR links remain numbered IPv4 and are enabled in the next exercise. Keep all IPv4 Loopback0 router IDs, Loopback1 VTEP addresses, ASNs, EVPN overlay neighbors, VLANs, VNIs and tenant addressing unchanged. Only fabric-facing Ethernet interfaces lose their IPv4 /31s.

| Fabric node | Link to Spine1 | Link to Spine2 | Remote ASN on spines |
|---|---|---|---:|
| Leaf1 | Eth1 ↔ Eth1 | Eth2 ↔ Eth1 | 65101 |
| Leaf2 | Eth1 ↔ Eth2 | Eth2 ↔ Eth2 | 65102 |
| Leaf3 | Eth1 ↔ Eth3 | Eth2 ↔ Eth3 | 65103 |
| Border1 | Eth1 ↔ Eth4 | Eth2 ↔ Eth4 | 65201 |
| Border2 | Eth1 ↔ Eth5 | Eth2 ↔ Eth5 | 65202 |

Each table cell lists the leaf/border interface first and the spine interface second. Both spines use AS 65000. See `addressing-plan-day4-5.csv` for the before/after addressing reference.

**A. Establish the numbered baseline.** On both spines and all five leaves/borders, inspect the existing underlay and overlay sessions. On Leaf1 record the remote VTEP route and verify Host1 can reach Host2 and Host3 before making changes.

```text
show ip interface brief
show ip bgp summary
show bgp evpn summary
show ip route 10.255.1.13
```

<div class="pagebreak"></div>

#### B. Migrate the Spine1 plane

Open the files in `exercises/day4/rfc5549/spine1/`. Apply `Spine1.txt` to Spine1, then `Leaf1.txt`, `Leaf2.txt`, `Leaf3.txt`, `Border1.txt` and `Border2.txt` to their corresponding devices. These six incremental files convert both ends of all five Spine1 links. Spine2 remains numbered during this phase. Do not paste startup configurations.

Example excerpt for Leaf1's Spine1-facing link (Ethernet1); the complete file includes configuration-mode entry and exit:

```text
ipv6 unicast-routing
interface Ethernet1
 no ip address
 ipv6 enable
exit
router bgp 65101
 no neighbor 10.0.0.8
 neighbor RFC8950 peer group
 neighbor interface Ethernet1 peer-group RFC8950 remote-as 65000
 address-family ipv4
  neighbor RFC8950 activate
  neighbor RFC8950 next-hop address-family ipv6 originate
end
```

Spine1 uses the same peer group with a different interface neighbor and explicit remote AS for each attached leaf/border. The IPv4 AF remains active on the new IPv6 sessions; the EVPN AF stays on the existing IPv4 loopback-based sessions.

**Verify the first plane before continuing.** On Spine1 expect five established IPv6 link-local underlay peers; on each leaf/border expect one link-local peer and one numbered Spine2 peer. Inspect BGP paths for IPv4 prefixes with `fe80::` next hops scoped to the new interface. Check Leaf1-to-Leaf3 VTEP reachability and both tenant pings. If necessary, test the migrated path by briefly disabling Leaf1 Ethernet2, then restore it and wait for convergence. Do not proceed if Spine1 cannot independently carry the test traffic.

```text
show ipv6 interface
show ip bgp summary
show ip bgp 10.255.1.13/32
show ip route 10.255.1.13
show bgp evpn summary
```

The conversion can interrupt traffic or briefly reset EVPN sessions. Do not assume lossless migration. If the IPv6 peers establish but IPv4 forwarding fails, check platform requirements for addressless IPv4 forwarding (`ip routing ipv6 interfaces` on applicable EOS hardware). Consult the instructor; do not continue with a broken plane.

<div class="pagebreak"></div>

#### C. Migrate the Spine2 plane

If using Wireshark, start a capture on a Spine2-facing fabric interface before applying the second phase and filter `bgp && ipv6`. Apply all six files in `exercises/day4/rfc5549/spine2/`, starting with Spine2 and then the five attached leaves/borders. The files convert the remaining five links and reuse the `RFC8950` peer group on the leaves and borders. Keep the verified Spine1 plane operational. No old numbered fabric neighbors should remain.

**D. Verify the complete underlay.** Run the following commands on both spines and all five leaves/borders. Record the actual IPv6 link-local peer addresses and interface scopes.

```text
show ip interface brief
show ipv6 interface
show ip bgp summary
show bgp neighbors
show bgp evpn summary
```

| Device(s) | Expected IPv4 AF peers over IPv6 | Expected EVPN peers |
|---|---:|---:|
| Spine1, Spine2 (each) | 5 | 5 |
| Leaf1–Leaf3 (each) | 2 | 2 |
| Border1, Border2 (each) | 2 | 2 |

On Leaf1 and Leaf3 verify IPv4 BGP routes to remote VTEP /32s and their installed next hops. In the capture started before the second phase (Day 2 Wireshark workflow), inspect the BGP OPEN extended next-hop capability and an IPv4 UPDATE with an IPv6 next hop. The VXLAN outer packet is still IPv4.

On Leaf1:

```text
show ip bgp 10.255.1.13/32
show ip route 10.255.1.13
ping 10.255.1.13 source 10.255.1.11
show ip route vrf TENANT-A
```

From Host1 verify both same-subnet and routed connectivity:

```bash
ping -c 3 192.168.10.12
ping -c 3 192.168.20.13
```

**Checkpoint:** Ten fabric adjacencies are established using IPv6 link-local sessions (20 configured interface endpoints). No fabric-facing /31 addresses or numbered underlay peers remain; all loopback-based EVPN peers and tenant forwarding are restored. Record next hops in `worksheets/Day4-Convergence.md`. If unable to recover, reset to `day4-start` and repeat; the instructor can use `day4-complete` as a fully migrated external-routing recovery checkpoint (destructive). Do not apply the migration files to a partially failed or already completed checkpoint blindly.

<div class="pagebreak"></div>

### Border routing

After the full underlay migration is verified, paste `exercises/day4/Border1.txt`, `Border2.txt` and `ExtRTR.txt` on their corresponding devices. These enable the numbered external links only. ExtRTR advertises 172.16.100.0/24. The borders import it into TENANT-A and export EVPN Type 5; tenant subnet prefixes return via BGP.

```text
show ip bgp vrf TENANT-A
show bgp evpn route-type ip-prefix
show ip route vrf TENANT-A
```

### Verify external connectivity

Host1: `ping -c 4 172.16.100.1`. Check tenant route, Type 5 next hops and ExtRTR return routes. On Leaf3 record available paths to 10.255.1.11, noting that multipath selection depends on BGP attributes and capability.

### Underlay failure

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

Compare the remaining Spine2 IPv6 link-local next hop and EVPN routes. Record lost probes and recovery; restore Ethernet1 with `no shutdown` and wait for convergence before proceeding.

### External border failure

Host1: run `ping -i 0.2 172.16.100.1`. On Border1 shut Ethernet3. Observe `show ip bgp vrf TENANT-A` on Border1 and `show bgp evpn route-type ip-prefix`, `show ip route vrf TENANT-A` on Leaf1. Compare the withdrawal of the affected direct path and continued Border2 reachability. Restore Ethernet3. Record actual loss and approximate recovery (ping interval is 0.2 seconds; not a precision measurement). Use `worksheets/Day4-Convergence.md`.

### Restore and validate

Confirm both failed interfaces are restored, all ten RFC 8950 underlay adjacencies are established, EVPN has reconverged and all routes are available. Run `bash scripts/validate.sh 4`.


<div class="pagebreak"></div>

### Day 4 | EVPN troubleshooting workshop

Use the completed Day 4 fabric for five independent break/fix exercises from the course troubleshooting list. The original routing and convergence exercises remain prerequisites. Allow approximately 50 additional minutes for the workshop (90 minutes for Day 4 in total). Do not save the intentional faults to startup configuration.

| Troubleshooting issue | Symptom to investigate |
|---|---|
| VTEP next hop unreachable | Overlay peers up, remote tunnel destination unresolved |
| VLAN/VNI mapping | Same-subnet service fails despite healthy BGP |
| Missing or stale Type 2 | Local MAC exists but its EVPN advertisement disappears |
| Inter-subnet routing / Type 5 | External prefix disappears while internal traffic works |
| MTU, ACL and forwarding drops | Routes look healthy but VXLAN packets are filtered |

**Prepare:** Stop any continuous pings from the previous exercises. Verify `bash scripts/validate.sh 4` from `/sandbox`. If starting only the troubleshooting workshop, deploy `bash scripts/deploy.sh 4 complete` if no lab exists; otherwise use `bash scripts/reset.sh 4 complete` (destroys unsaved work). Do not reset a healthy running completed lab unnecessarily.

Record baseline pings from Host1 to 192.168.10.12 (L2), 192.168.20.13 (L3), and 172.16.100.1 (external). Confirm Leaf1 has routes to 10.255.1.12 and 10.255.1.13. Record BGP and VXLAN state using the commands below.

```text
show ip bgp summary
show bgp evpn summary
show bgp evpn route-type mac-ip
show bgp evpn route-type imet
show bgp evpn route-type ip-prefix
show vxlan flood vtep
show ip route vrf TENANT-A
```

Use the Day 2 Containerlab extension Wireshark workflow. Capture both uplinks of the selected leaf; use the display filters `bgp`, `bgp.type == 2`, `vxlan` and `vxlan.vni == 50001`. Record actual observations, not only predictions. If a command is rejected or an expected baseline is absent, stop and consult the instructor. Restore each fault and verify the baseline before proceeding.

<div class="pagebreak"></div>

### VTEP next hop unreachable

**Ticket:** Host1 cannot reach Host3, although the overlay BGP sessions are established. Distinguish the EVPN route next hop (VTEP Loopback1) from the BGP session endpoint (Loopback0).

**Inject the fault on Leaf3.** Withdraw only its VTEP /32 from the IPv4 underlay, leaving Loopback1 configured, Loopback0 advertised and both physical uplinks up.

```text
configure terminal
router bgp 65103
 address-family ipv4
  no network 10.255.1.13/32
end
```

**Investigate on Leaf1:**

```text
show ip bgp summary
show bgp evpn summary
show ip route 10.255.0.13
show ip route 10.255.1.13
show bgp evpn route-type ip-prefix detail
show ip route vrf TENANT-A
ping 10.255.1.13 source 10.255.1.11
```

From Host1, ping 192.168.20.13 and 192.168.10.12. Compare the result with the baseline. The expected fault is loss of the usable underlay path to 10.255.1.13, not loss of the session to 10.255.0.13. Check actual route resolution; an EVPN path may remain visible but unusable, or be withdrawn or excluded as forwarding state converges.

**Restore on Leaf3:**

```text
configure terminal
router bgp 65103
 address-family ipv4
  network 10.255.1.13/32
end
```

Verify Leaf1 again resolves the VTEP /32, has a usable tenant path to Host3 and passes both pings. Do not change the RFC 8950 fabric adjacencies.

**Record:** Was the overlay session still up? What was the missing route? How did the tenant route change? Which evidence identifies an underlay resolution problem rather than an EVPN peering failure?

___________________________________________________________________

<div class="pagebreak"></div>

### Missing VLAN-to-VNI mapping

**Ticket:** Host1 can reach its gateway but cannot reach Host2 in the same subnet. The EVPN sessions are healthy. The expected service is VLAN 10 / VNI 10010 on Leaf1 and Leaf2.

Before introducing the fault, verify Host1 can ping Host2, and record Leaf2's VNI mapping and VLAN 10 Type 2/Type 3 advertisements. On Leaf2, remove the mapping without removing the VLAN, access port or BGP MAC-VRF.

```text
configure terminal
interface Vxlan1
 no vxlan vlan 10 vni
end
```

**Investigate on Leaf2 and Leaf1:**

```text
show bgp evpn summary
show interfaces Vxlan1
show running-config interfaces Vxlan1
show vlan id 10
show mac address-table vlan 10
show bgp evpn route-type imet
show bgp evpn route-type mac-ip
show vxlan flood vtep
show vxlan address-table
```

Start captures on Leaf1 uplinks and Leaf2's host-facing eth3. From Host1:

```bash
sudo ip neigh flush dev eth1
ping -c 3 -W 2 192.168.10.12
ping -c 3 -W 2 192.168.10.1
```

Use `vxlan.vni == 10010` on uplinks and `arp` on the host-facing port. Expect Host2's L2 service to fail; local gateway traffic may still work. Observe whether Type 2/Type 3 routes and flood membership change. Do not assume a route remains advertised when a local mapping is removed.

**Restore on Leaf2:**

```text
configure terminal
interface Vxlan1
 vxlan vlan 10 vni 10010
end
```

Verify the mapping, EVPN membership and Host1-to-Host2 ping. Stop captures. Explain why an established BGP session does not guarantee correct VLAN-to-VNI forwarding.

___________________________________________________________________

<div class="pagebreak"></div>

### Missing Type 2 MAC/IP advertisements

**Ticket:** A host is locally learned, but its remote EVPN MAC reachability is missing. Distinguish endpoint advertisement from IMET membership.

On Host2 record `ip link show eth1` and ping Host1. On Leaf2 and Leaf1 verify the actual Host2 MAC is present as a Type 2 advertisement originated by Leaf2 (RD 10.255.0.12:10010). If not, troubleshoot local learning first; do not proceed with the fault until a baseline advertisement is present. Start BGP captures on both Leaf1 uplinks.

**Inject on Leaf2:**

```text
configure terminal
router bgp 65102
 vlan 10
  no redistribute learned
end
```

**Investigate on Leaf2, then Leaf1:**

```text
show mac address-table vlan 10
show bgp evpn route-type mac-ip detail
show bgp evpn route-type imet
show vxlan address-table
show vxlan flood vtep
```

Locate Host2's MAC locally and remotely. In Wireshark inspect BGP UPDATE messages for withdrawal of the relevant Type 2 NLRI (MP_UNREACH_NLRI), if captured. Verify whether IMET membership is retained. From Host1 flush neighbors with `sudo ip neigh flush dev eth1` and ping 192.168.10.12. Ping may still work through flooding, retained state or implementation-specific behavior; the missing originated Type 2 route is the primary diagnostic evidence. Do not infer success or failure solely from a ping.

**Restore on Leaf2:**

```text
configure terminal
router bgp 65102
 vlan 10
  redistribute learned
end
```

Generate Host2 traffic again, verify its Type 2 advertisement and remote MAC-to-VTEP state, and retest Host1-to-Host2. Stop captures.

**Record:** Local MAC present? Type 2 route withdrawn? Type 3 retained? Did the ping outcome change? Why are Type 2 and Type 3 independent?

___________________________________________________________________

<div class="pagebreak"></div>

### Missing external Type 5 prefix

**Ticket:** Internal tenant communication works, but Host1 cannot reach 172.16.100.1. Both external BGP adjacencies are still established.

Before the fault, inspect the external prefix on ExtRTR, both border VRFs and Leaf1. Start a BGP capture on both Leaf1 uplinks. This case is different from the earlier single-border link failure: both borders lose the same advertised external prefix while their links and sessions stay up.

**Inject on ExtRTR:**

```text
configure terminal
router bgp 65300
 address-family ipv4
  no network 172.16.100.0/24
end
```

**Investigate:** On ExtRTR, verify its connected subnet remains and the BGP network statement is absent.

```text
show ip route 172.16.100.0/24
show ip bgp summary
show running-config section router bgp
```

On Border1 and Border2, then Leaf1, inspect the relevant tables:

```text
show ip bgp vrf TENANT-A
show bgp evpn route-type ip-prefix detail
show ip route vrf TENANT-A
show bgp evpn summary
```

From Host1, test 172.16.100.1 and 192.168.20.13. Expect the external prefix to disappear from both borders and the imported tenant route to be lost after convergence, while internal routing remains functional. Check whether there is any covering route. Inspect Wireshark for Type 5 withdrawal if captured. Verify the route at each hop: source BGP → border VRF → EVPN → receiving VRF.

**Restore on ExtRTR:**

```text
configure terminal
router bgp 65300
 address-family ipv4
  network 172.16.100.0/24
end
```

Verify re-advertisement at both borders, the imported route on Leaf1, return routes on ExtRTR and successful pings. Stop captures. Explain why healthy sessions and a connected destination do not ensure end-to-end reachability.

<div class="pagebreak"></div>

### VXLAN data-plane filtering

**Ticket:** The underlay and EVPN routes look correct, but Host1 cannot reach Host3. A transit ACL is suspected. This case isolates the ACL member of the MTU/ACL/forwarding-drop category; it does not modify MTU.

**Baseline:** Verify Host1 can ping Host3 and that Leaf1 has a route to 10.255.1.13. Open Wireshark on both Leaf1 uplinks and both Leaf3 uplinks. Filter `vxlan && ip.src == 10.255.1.11 && ip.dst == 10.255.1.13`. Confirm VXLAN requests before introducing the fault. Check that Spine1 and Spine2 Ethernet1 have no existing ingress ACL; do not replace an existing policy.

**Inject on BOTH Spine1 and Spine2** (Ethernet1 is the link from Leaf1 on each). The narrowly scoped temporary IPv4 ACL permits all other IP traffic; both ECMP paths are covered.

```text
configure terminal
ip access-list LAB-D4-VXLAN-DROP
 10 deny udp host 10.255.1.11 host 10.255.1.13 eq 4789
 20 permit ip any any
exit
interface Ethernet1
 ip access-group LAB-D4-VXLAN-DROP in
end
show ip access-lists
```

**Investigate:** From Host1 ping 192.168.20.13 and 192.168.10.12. On Leaf1 verify `show bgp evpn summary`, `show ip route 10.255.1.13`, `show ip route vrf TENANT-A` and `ping 10.255.1.13 source 10.255.1.11`. Compare the selected VXLAN request on Leaf1 and Leaf3 captures. The targeted VXLAN request should be dropped before Leaf3, while the outer IP ping and BGP control plane remain healthy. ACL enforcement and counters may differ in cEOS; if the ACL is rejected or does not affect forwarding, restore immediately and mark the data-plane drop not observed. Do not claim a successful drop from configuration alone.

**Restore on BOTH spines:**

```text
configure terminal
interface Ethernet1
 no ip access-group LAB-D4-VXLAN-DROP in
exit
no ip access-list LAB-D4-VXLAN-DROP
end
```

Verify the temporary ACL is absent and the baseline traffic works. Stop all captures. Record the point where packets disappear, and contrast this with a VTEP reachability fault. If capture is unavailable, use only observed CLI/ping evidence.

<div class="pagebreak"></div>

### Troubleshooting workshop | Final validation

Complete the worksheet in `worksheets/Day4-Troubleshooting.md` (or use the table below). For each case identify the first failing layer, the evidence, the corrective command and the result of the post-repair test.

| Troubleshooting issue | First failing layer / evidence | Repair verified? |
|---|---|---|
| VTEP next hop | | |
| VLAN/VNI | | |
| Type 2 | | |
| Type 5 | | |
| Data plane | | |

Confirm the revised Day 4 completed state: Leaf3 VTEP /32 advertised, Leaf2 VNI 10010 mapped and `redistribute learned` enabled, ExtRTR advertising 172.16.100.0/24, and neither spine has the temporary ACL. All ten RFC 8950 fabric adjacencies and both numbered external links must be restored. Run from the workspace:

```bash
bash scripts/validate.sh 4
```

If recovery fails, use the revised completed checkpoint: `bash scripts/reset.sh 4 complete` (destructive). Verify again before Day 5. Do not save the intentional fault configuration. Stop any continuous pings and Wireshark captures.

**Review questions:**

1. Why can a BGP EVPN session be healthy when its route next hop is unresolved?
2. Which tables distinguish a missing VNI mapping from missing Type 2 learning?
3. Why might Type 3 membership and some L2 connectivity survive loss of a Type 2 route?
4. How do you distinguish loss of an external prefix from loss of one redundant border path?
5. What packet evidence separates a forwarding filter from a control-plane fault?

**References:** Arista EOS 4.37 EVPN and VCS Commands (https://www.arista.com/en/um-eos/eos-evpn-and-vcs-commands), VXLAN Configuration (https://www.arista.com/en/um-eos/eos-vxlan-configuration), ACLs and Route Maps (https://www.arista.com/en/um-eos/eos-acls-and-route-maps), and Arista ATD L2 EVPN Services (https://labguides.testdrive.arista.com/2024.3/data_center/l2_evpn/). These are configuration and verification references; the five fault scenarios are tailored to this training topology and require live validation.

## Day 5 | EVPN multihoming

### Inspect the baseline

Host2 uses only Leaf2 Ethernet3 / eth1. Its Leaf1 Ethernet4 / eth2 link is down. Identify both independent VTEP addresses.

### Build shared Ethernet segment

Paste Day 5 CLI files on Leaf1 and Leaf2. The shared ESI is 0000:0000:0000:0000:0010; ES import RT 02:00:00:00:00:10; LACP system ID 0200.0000.0010. Both use Port-Channel10 and VLAN 10. All-active is EOS default. In Host2 management shell, paste exercises/day5/Host2.sh. This removes IP addresses from member ports and creates an 802.3ad bond.

```text
cat /proc/net/bonding/bond0
ip addr show bond0
```

### Inspect control plane

```text
show port-channel summary
show lacp neighbor
show bgp evpn route-type auto-discovery
show bgp evpn route-type ethernet-segment
show bgp evpn route-type mac-ip
show bgp evpn instance vlan 10
```

Record the ESI, DF and the two LACP member states. On Leaf3 inspect Host2 reachability and aliasing; actual path display depends on EOS.

### Fail an access member

Run `ping -i 0.2 192.168.20.13` on Host2. Shut Leaf1 Ethernet4, inspect LACP and EVPN A-D withdrawal, then restore with `no shutdown`. Record lost probes; verify both bond members return before proceeding.

### Examine aliasing

On Leaf3 inspect `show bgp evpn route-type mac-ip`, `show bgp evpn route-type auto-discovery`, `show bgp evpn route-type ethernet-segment`, `show vxlan address-table` and `show ip route vrf TENANT-A`. Correlate Host2's ESI with eligible PE paths. Record what the installed state actually shows; route display or traffic hashing may not demonstrate two paths on this image.

### Observe designated forwarding

On Leaf1 and Leaf2 inspect `show bgp evpn instance vlan 10` and Type 4 routes; identify DF if displayed. The instructor may use the reversible remote BUM probe below to test actual overlay-to-segment flooding. Leaf3 retains VLAN 10 L2 membership, but Host3 normally belongs to VLAN 20. The probe temporarily adds a tagged VLAN 10 interface on Host3, preserving its native VLAN 20 connectivity.

From the workspace terminal, run:

```bash
bash scripts/df-probe.sh
```

The script captures on both Host2 bond member interfaces while Host3 generates ARP in VLAN 10 for unused address 192.168.10.254. It then removes the temporary VLAN interface and restores the Leaf3 access port. Compare the same request across the two interfaces; the DF should deliver remote BUM once per original request. Repeated requests are not duplicates. Verify output and capture visibility; if the probe is unsupported, discuss the predicted result and mark it not observed. Never infer DF behavior solely from a local Host1 broadcast.


### Fabric isolation

On Leaf1 shut both Ethernet1 and Ethernet2 while Ethernet4 remains up. Observe `cat /proc/net/bonding/bond0` on Host2 and continuous ping to Host3; inspect Leaf3 EVPN reachability. Do not assume automatic core-isolation protection or lossless forwarding. Restore both uplinks immediately using `no shutdown`; if convergence exceeds the time box, stop faults and recover.

### Restore and validate

Verify all links, both bond members, EVPN sessions and end-to-end reachability; run `bash scripts/validate.sh 5`. Complete `worksheets/Day5-Multihoming.md`. If a result was not visible, mark it not observed rather than claiming success.
