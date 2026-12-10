# Day 4 | EVPN troubleshooting worksheet

Use the Day 4 completed fabric. Record actual observations before, during and after each isolated fault. Do not save the fault configuration. If a result is unavailable, record **not observed** and explain why.

## Baseline

| Test | Result |
|---|---|
| Host1 → Host2 (192.168.10.12) | |
| Host1 → Host3 (192.168.20.13) | |
| Host1 → ExtRTR (172.16.100.1) | |
| Leaf1 remote VTEP reachability | |
| Leaf1 EVPN peers | |

## Fault isolation

| Troubleshooting issue | Baseline | During fault | After repair |
|---|---|---|---|
| VTEP route /32 and overlay peers | | | |
| Host1 to Host3 | | | |
| Leaf2 VLAN 10 VNI and IMET state | | | |
| Host1 to Host2 | | | |
| Host2 local MAC / remote Type 2 | | | |
| Type 3 membership / ping outcome | | | |
| ExtRTR prefix / border VRF / Leaf1 route | | | |
| External and internal pings | | | |
| Outer IP reachability / EVPN route | | | |
| Leaf1 TX / Leaf3 RX capture / ACL | | | |

| Troubleshooting issue | Root cause | Evidence / corrective command | Verified? |
|---|---|---|---|
| VTEP next hop | | | |
| VLAN/VNI mapping | | | |
| Type 2 advertisements | | | |
| External Type 5 prefix | | | |
| Data-plane filtering | | | |

Final validation: `bash scripts/validate.sh 4`. Confirm both spines have no temporary ACL, all original route advertisements and mappings are present, and Day 4 transport and border links are restored.
