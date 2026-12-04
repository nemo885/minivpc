#!/usr/bin/env bash
# Запуск: sudo ./setup.sh
set -euo pipefail
cd "$(dirname "$0")"
./teardown.sh

for ns in router db private public; do ip netns add "$ns"; done

# cable <ns_a> <if_a> <ip_a> <ns_b> <if_b> <ip_b>: провод между двумя namespace
cable() {
  ip link add "$2" type veth peer name "$5"
  ip link set "$2" netns "$1"
  ip link set "$5" netns "$4"
  ip netns exec "$1" ip addr add "$3" dev "$2"
  ip netns exec "$4" ip addr add "$6" dev "$5"
  ip netns exec "$1" ip link set "$2" up
  ip netns exec "$4" ip link set "$5" up
}

cable db      vdb 10.0.2.2/28 router vrt 10.0.2.1/28
cable private vpr 10.0.1.2/24 router vrp 10.0.1.1/24
cable public  vpu 10.0.0.2/26 router vru 10.0.0.1/26

# router пересылает чужие пакеты
ip netns exec router sysctl -w net.ipv4.ip_forward=1

# маршруты: public и private отправляют "всё остальное" на router,
# db знает только нашу сеть (0.0.0.0/0 у неё нет, интернета нет)
ip netns exec public  ip route add default via 10.0.0.1
ip netns exec private ip route add default via 10.0.1.1
ip netns exec db      ip route add 10.0.0.0/16 via 10.0.2.1

# провод router <-> сама виртуалка (она играет роль провайдера)
ip link add vhost type veth peer name vup
ip link set vup netns router
ip addr add 10.99.0.1/30 dev vhost
ip link set vhost up
ip netns exec router ip addr add 10.99.0.2/30 dev vup
ip netns exec router ip link set vup up
ip netns exec router ip route add default via 10.99.0.1

# виртуалка пересылает пакеты и подменяет адрес (NAT) для router
sysctl -w net.ipv4.ip_forward=1
iptables -t nat -A POSTROUTING -s 10.99.0.0/30 -o enp0s3 -j MASQUERADE

echo "Готово."
echo "Проверка: sudo ip netns exec public ping -c 2 10.0.2.2"
echo "          sudo ip netns exec router ping -c 2 8.8.8.8"
