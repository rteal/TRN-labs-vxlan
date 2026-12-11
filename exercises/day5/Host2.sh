sudo ip link set eth1 down
sudo ip link set eth2 down
sudo ip addr flush dev eth1
sudo ip addr flush dev eth2
sudo ip link add bond0 type bond mode 802.3ad miimon 100
sudo ip link set eth1 master bond0
sudo ip link set eth2 master bond0
sudo ip link set eth1 up
sudo ip link set eth2 up
sudo ip link set bond0 up
sudo ip addr add 192.168.10.12/24 dev bond0
sudo ip route replace 192.168.0.0/16 via 192.168.10.1
sudo ip route replace 172.16.100.0/24 via 192.168.10.1
