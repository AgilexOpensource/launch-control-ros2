#!/bin/bash
# 通用就绪判据：任一物理接口 carrier=up 且拿到 scope global 的 IPv4
# 不绑定接口名/IP/网段；链路本地地址(169.254.x.x)是 link scope，自动排除

ready() {
  local d
  for d in /sys/class/net/*; do
    d=$(basename "$d"); [ "$d" = lo ] && continue
    [ "$(cat /sys/class/net/$d/carrier 2>/dev/null)" = 1 ] || continue
    ip -4 addr show dev "$d" | grep -q "inet .*scope global" && return 0
  done
  return 1
}

# 阶段1（前 20s）：优先等有线接口，防止"wifi 先连"造成的误判
for i in $(seq 1 20); do
  for d in $(ls /sys/class/net | grep -E '^(eth|enp|ens|wlp|enx)'); do
    [ "$(cat /sys/class/net/$d/carrier 2>/dev/null)" = 1 ] || continue
    ip -4 addr show dev "$d" | grep -q "inet .*scope global" && exit 0
  done
  sleep 1
done

# 阶段2（20~90s）：放宽到任意物理接口
for i in $(seq 1 70); do
  ready && exit 0
  sleep 1
done

exit 0   # 超时放行：宁可晚起，也不让服务永远起不来