#!/usr/bin/env bash
# Запуск: sudo ./setup.sh
set -euo pipefail
cd "$(dirname "$0")"
./teardown.sh

ip netns add router
ip netns add db
ip netns add private

# db <-> router (10.0.2.0/28)
ip link add vdb type veth peer name vrt
ip link set vdb netns db
ip link set vrt netns router
ip netns exec db     ip addr add 10.0.2.2/28 dev vdb
ip netns exec router ip addr add 10.0.2.1/28 dev vrt
ip netns exec db     ip link set vdb up
ip netns exec router ip link set vrt up

# private <-> router (10.0.1.0/24)
ip link add vpr type veth peer name vrp
ip link set vpr netns private
ip link set vrp netns router
ip netns exec private ip addr add 10.0.1.2/24 dev vpr
ip netns exec router  ip addr add 10.0.1.1/24 dev vrp
ip netns exec private ip link set vpr up
ip netns exec router  ip link set vrp up

# router пересылает чужие пакеты
ip netns exec router sysctl -w net.ipv4.ip_forward=1

# всё "остальное" уходит на router
ip netns exec private ip route add default via 10.0.1.1
ip netns exec db      ip route add default via 10.0.2.1

echo "Готово. Проверка: sudo ip netns exec private ping -c 2 10.0.2.2"
