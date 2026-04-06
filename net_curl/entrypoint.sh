#!/bin/bash

iface=eth0

get_stats() {
    awk -v iface="$iface" '$0 ~ iface {print $2, $3, $4, $5, $10, $11, $12, $13}' /proc/net/dev
}

read rxb rpkb erb drb txb tpkb etb dtb <<< $(get_stats)

curl -o /dev/null -s https://www.w3schools.com

read rxa rpka era dra txa tpka eta dta <<< $(get_stats)

echo "=== Difference ==="
printf "%-15s %-12s\n" "Metric" "Value"
printf "%-15s %-12d\n" "bytes_recv" $((rxa - rxb))
printf "%-15s %-12d\n" "bytes_sent" $((txa - txb))
printf "%-15s %-12d\n" "packets_recv" $((rpka - rpkb))
printf "%-15s %-12d\n" "packets_sent" $((tpka - tpkb))
printf "%-15s %-12d\n" "errin" $((era - erb))
printf "%-15s %-12d\n" "errout" $((eta - etb))
printf "%-15s %-12d\n" "dropin" $((dra - drb))
printf "%-15s %-12d\n" "dropout" $((dta - dtb))
