*VXLAN / BGP EVPN | 5-DAY TRAINING*

# Hands-on lab workbook

Five progressive 30-minute exercises | Arista cEOS + Containerlab. Start each day from its designated checkpoint. The topology and addressing remain consistent; only the overlay and selected underlay adjacency change.

## Getting started — Accessing your Arista Labs environment

Complete this orientation before the Day 1 exercise. The screenshots show the provisioned sandbox workflow.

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

*Teaching qualification:* The supplied comparison describes the manual Layer 2-only lab versus the EVPN symmetric IRB design taught here. Static VXLAN can be combined with centralized or other routing designs; EVPN is not universally required for inter-subnet routing. Type 5 is not mandatory for every EVPN routed host flow, and ARP suppression requires platform support and suitable MAC/IP bindings and configuration.

### 0–8 min | Orientation and underlay

```text
show ip bgp summary
show ip route 10.255.1.13
ping 10.255.1.13 source 10.255.1.11
```

On Leaf1, confirm both underlay neighbors and the remote VTEP route. Host1 is .11, Host2 .12, Host3 .13 in 192.168.10.0/24.

### 8–18 min | Configure VXLAN

Paste the Day 1 CLI files on Leaf1, Leaf2 and Leaf3. Each configures VNI 10010 and the two remote VTEPs. Example on Leaf1:

```text
interface Vxlan1
 vxlan source-interface Loopback1
 vxlan udp-port 4789
 vxlan vlan 10 vni 10010
 vxlan vlan 10 flood vtep 10.255.1.12 10.255.1.13
```

### 18–23 min | Break before learning

Before generating traffic toward Host3, remove its entry from Leaf1. Inspect the effective list; other sources can dynamically add a VTEP on some EOS releases. If Leaf3 is already learned, use the instructor recovery notes.

```text
configure terminal
interface Vxlan1
 no vxlan vlan 10 flood vtep
 vxlan vlan 10 flood vtep 10.255.1.12
end
show vxlan flood vtep
```

Host1: run ip neigh flush dev eth1, then ping -c 3 192.168.10.13. Predict the result and compare it with a ping to Host2.

## Day 1 | Observe and restore

### 23–28 min | Restore and observe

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

### Optional capture

```text
sudo docker exec -it Leaf1 bash
tcpdump -ni eth1 udp port 4789
```

If no packets appear, check eth2 or capture both via separate sessions. cEOS forwarding visibility varies. Use host tcpdump for inner ARP.

### 28–30 min | Knowledge check

1. Why does the underlay ping succeed even if tenant ARP fails? 2. How many copies does Leaf1 create for a broadcast? 3. How many directed entries are required for N fully participating VTEPs? Expected: underlay reachability is independent of overlay membership; two copies; N x (N - 1) entries. Run bash scripts/validate.sh 1.

## Day 2 | EVPN Layer 2

### 0–5 min | Baseline

```text
show vxlan flood vtep
show vxlan address-table
show bgp evpn summary
```

Start from day2-start. The manual lists are present, but no EVPN peering is active.

### 5–17 min | Establish the overlay

Paste Day 2 CLI files on Spine1 and Spine2, then Leaf1, Leaf2, Leaf3, Border1 and Border2. Split the work across students if possible. Borders peer but do not originate tenant routes yet. Each leaf has a unique RD and a common VLAN 10 RT.

```text
show bgp evpn summary
show bgp evpn route-type imet
show bgp evpn route-type mac-ip
```

Expect two established EVPN peers per leaf and five per spine. Check that IMET routes from the two remote leaves use their originating VTEP IPs.

### 17–22 min | Remove static flood lists

```text
configure terminal
interface Vxlan1
 no vxlan vlan 10 flood vtep
end
show vxlan flood vtep
```

Repeat on all three leaves after EVPN is up. Generate Host1-to-Host2 and Host1-to-Host3 pings.

### 22–30 min | Compare forwarding state

```text
show bgp evpn route-type mac-ip
show bgp evpn route-type imet
show vxlan address-table
show running-config interfaces Vxlan1
```

Record one remote MAC and its next hop, the Type 3 route origin, and the common RT. Confirm no configured static flood list remains. Type 3 supplies membership, Type 2 supplies endpoint reachability; BUM still uses replication. Run validate.sh 2.

## Day 3 | Symmetric IRB

### 0–5 min | Confirm L2 EVPN

```text
show bgp evpn summary
show vxlan flood vtep
```

### 5–17 min | Add VRF and gateway

Paste Day 3 CLI files on Leaf1, Leaf2 and Leaf3. Leaf1/2 provide VLAN 10 gateway 192.168.10.1; Leaf3 provides VLAN 20 gateway 192.168.20.1. All use TENANT-A and L3 VNI 50001. Leaf3 keeps VLAN 10 mapping to observe remote Layer 2 routes.

### 17–22 min | Update Linux hosts

On Host3:

```text
ip addr flush dev eth1
ip addr add 192.168.20.13/24 dev eth1
ip route replace 192.168.0.0/16 via 192.168.20.1
ip route replace 172.16.100.0/24 via 192.168.20.1
```

On Host1 and Host2 individually:

```text
ip route replace 192.168.0.0/16 via 192.168.10.1
ip route replace 172.16.100.0/24 via 192.168.10.1
```

Scoped routes preserve Docker management routing; the directly connected /24 wins over /16.

### 22–30 min | Verify and explain

```text
ping -c 4 192.168.20.13  # Host1
show ip route vrf TENANT-A  # Leaf1
show bgp evpn route-type ip-prefix
show bgp evpn route-type mac-ip
show interfaces Vxlan1
```

Explain the ingress routing lookup, L3 VNI 50001, and egress routing lookup. Identify remote subnet Type 5 routes and optional host Type 2 IP bindings. Run validate.sh 3.

## Day 4 | Underlay and external routing

### 0–5 min | Numbered baseline

On Leaf3, record the IPv4 neighbor 10.0.0.12 on Ethernet1. On Spine1, the peer is 10.0.0.13 on Ethernet3. The other spine path stays numbered.

```text
show ip bgp summary
show ip bgp 10.255.1.11/32
```

### 5–15 min | Convert one adjacency

Paste exercises/day4/Spine1.txt and Leaf3.txt. The old /31 and neighbor are removed. IPv6 link-local peering and extended next-hop encoding are activated in IPv4 unicast AF.

```text
show ipv6 interface
show bgp neighbors
show ip bgp summary
show ip bgp 10.255.1.11/32
show ip route 10.255.1.11
```

Identify the fe80:: next hop and associated interface. If only the numbered path is selected, inspect the BGP paths and briefly shut Leaf3 Ethernet2 with instructor approval; restore immediately. VTEP transport remains IPv4.

### 15–23 min | Border routing

Paste Day 4 files on Border1, Border2 and ExtRTR. ExtRTR advertises 172.16.100.0/24. The borders import it into TENANT-A and export EVPN Type 5; tenant subnet prefixes return via BGP.

```text
show ip bgp vrf TENANT-A
show bgp evpn route-type ip-prefix
show ip route vrf TENANT-A
```

### 23–30 min | Failover

Host1: ping -c 4 172.16.100.1. On Border1, shut Ethernet3 and repeat after convergence. Confirm the Border2 route survives; restore with no shutdown. Run validate.sh 4.

## Day 5 | EVPN multihoming

### 0–5 min | Inspect the baseline

Host2 uses only Leaf2 Ethernet3 / eth1. Its Leaf1 Ethernet4 / eth2 link is down. Identify both independent VTEP addresses.

### 5–17 min | Build shared Ethernet segment

Paste Day 5 CLI files on Leaf1 and Leaf2. The shared ESI is 0000:0000:0000:0000:0010; ES import RT 02:00:00:00:00:10; LACP system ID 0200.0000.0010. Both use Port-Channel10 and VLAN 10. All-active is EOS default. In Host2 management shell, paste exercises/day5/Host2.sh. This removes IP addresses from member ports and creates an 802.3ad bond.

```text
cat /proc/net/bonding/bond0
ip addr show bond0
```

### 17–22 min | Inspect control plane

```text
show port-channel summary
show lacp neighbor
show bgp evpn route-type auto-discovery
show bgp evpn route-type ethernet-segment
show bgp evpn route-type mac-ip
show bgp evpn instance vlan 10
```

Record the ESI, DF and the two LACP member states. On Leaf3 inspect Host2 reachability and aliasing; actual path display depends on EOS.

### 22–30 min | Fail a member

Run ping -i 0.2 192.168.20.13 on Host2. Shut Leaf1 Ethernet4, observe bond membership and EVPN withdrawal, then restore with no shutdown. Record packet loss; do not assume zero loss. Verify both members return and run validate.sh 5. Explain why DF controls overlay-to-segment BUM, while both VTEPs can forward known unicast. Type 1 supports aliasing/mass withdrawal, Type 4 discovers the Ethernet segment.
