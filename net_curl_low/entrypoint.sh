#!/bin/bash

iface=eth0

get_stats() {
    awk -v iface="$iface" '$0 ~ iface {print $2, $3, $4, $5, $10, $11, $12, $13}' /proc/net/dev
}

# ── pre-run TCP state snapshot ──
cat /proc/net/tcp > /tmp/tcp_before.txt
cat /proc/net/snmp > /tmp/snmp_before.txt
ss -s > /tmp/ss_before.txt
cat /proc/net/softnet_stat > /tmp/softnet_before.txt

read rxb rpkb erb drb txb tpkb etb dtb <<< $(get_stats)

# ── curl with timing breakdown ──
curl -o /dev/null -s \
    -w "dns=%{time_namelookup} tcp=%{time_connect} tls=%{time_appconnect} total=%{time_total}\n" \
    https://www.w3schools.com > /tmp/curl_timing.txt

read rxa rpka era dra txa tpka eta dta <<< $(get_stats)

# ── post-run TCP state snapshot ──
cat /proc/net/tcp  > /tmp/tcp_after.txt
cat /proc/net/snmp > /tmp/snmp_after.txt
ss -s > /tmp/ss_after.txt
cat /proc/net/softnet_stat > /tmp/softnet_after.txt

# ── print existing output ──
echo "=== Difference ==="
printf "%-15s %-12s\n" "Metric" "Value"
printf "%-15s %-12d\n" "bytes_recv"   $((rxa - rxb))
printf "%-15s %-12d\n" "bytes_sent"   $((txa - txb))
printf "%-15s %-12d\n" "packets_recv" $((rpka - rpkb))
printf "%-15s %-12d\n" "packets_sent" $((tpka - tpkb))
printf "%-15s %-12d\n" "errin"        $((era - erb))
printf "%-15s %-12d\n" "errout"       $((eta - etb))
printf "%-15s %-12d\n" "dropin"       $((dra - drb))
printf "%-15s %-12d\n" "dropout"      $((dta - dtb))

# ── print curl timing ──
echo "=== Curl Timing ==="
cat /tmp/curl_timing.txt

# ── print retransmit delta from snmp ──
echo "=== TCP Retransmits ==="
retrans_before=$(grep "^Tcp:" /tmp/snmp_before.txt | tail -1 | awk '{print $13}')
retrans_after=$(grep  "^Tcp:" /tmp/snmp_after.txt  | tail -1 | awk '{print $13}')
echo "RetransSegs: $((retrans_after - retrans_before))"

echo "=== Socket Stats (ss -s) Before ==="
cat /tmp/ss_before.txt
echo "=== Socket Stats (ss -s) After ==="
cat /tmp/ss_after.txt