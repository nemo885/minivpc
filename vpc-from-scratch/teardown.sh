#!/usr/bin/env bash
# Удаляет namespace учебного стенда (veth исчезают вместе с ними)
for ns in db private router; do
  ip netns del "$ns" 2>/dev/null || true
done
