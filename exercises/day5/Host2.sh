ip link set eth1 down
ip link set eth2 down
ip addr flush dev eth1
ip addr flush dev eth2
ip link add bond0 type bond mode 802.3ad miimon 100
ip link set eth1 master bond0
ip link set eth2 master bond0
ip link set eth1 up
ip link set eth2 up
ip link set bond0 up
ip addr add 192.168.10.12/24 dev bond0
ip route replace 192.168.0.0/16 via 192.168.10.1
ip route replace 172.16.100.0/24 via 192.168.10.1
