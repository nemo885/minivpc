#!/usr/bin/env bash
# Удаляет namespace стенда (veth исчезают вместе с ними) и правила NAT
for ns in db private router public; do
  ip netns del "$ns" 2>/dev/null || true
done
iptables -t nat -D POSTROUTING -s 10.99.0.0/30 -o enp0s3 -j MASQUERADE 2>/dev/null || true
iptables -t nat -D POSTROUTING -s 10.0.1.0/24  -o enp0s3 -j MASQUERADE 2>/dev/null || true
