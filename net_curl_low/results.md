# Network latency results

Each runtime fetched `https://www.w3schools.com` twice on 30 April 2026. The table uses the second run.

curl reports cumulative times, so the TCP handshake is `tcp - dns` and the TLS handshake is `tls - tcp`.

| Runtime | TCP handshake | TLS handshake |
| ------- | ------------- | ------------- |
| youki   | 9 ms  | 31 ms |
| runsc   | 11 ms | 53 ms |
| crun    | 12 ms | 43 ms |
| runc    | 40 ms | 52 ms |
| Kata    | 45 ms | 88 ms |

## Latency

Kata was the slowest in both columns. Its traffic passes through a virtual network card, which adds work for every packet, so some extra delay is expected.

The gap between runc and the other native runtimes is harder to explain, since all three use the same kernel network stack. The request goes to a public website, so ordinary internet variation is part of every number here. Kata's TCP handshake, for example, was 18 ms in the first run and 45 ms in the second.

No run had any TCP retransmissions.

## Socket statistics

The output of `ss -s` shows which network stack each container is using:

- **runc, crun and youki** use the host kernel, and `ss` reports 41 closed TCP sockets before each request.
- **runsc** has no `/proc/net/softnet_stat`, and `ss` cannot read its socket counters. This fits gVisor's design, where a user-space network stack replaces the kernel one.
- **Kata** reports 36 sockets in total, including 2 UDP sockets. These belong to the guest kernel rather than the host. We did not identify what opened the UDP sockets.

## Summary

The socket data shows a clear difference between native containers, gVisor and Kata. The latency data is weaker: Kata looks slower, but two requests to an external site are not enough to rank the rest. Repeating the test against a local server would remove most of the noise.

## Raw output

```text
Runtime: runc
==================================================================
[2026-04-30 08:42:21] [INFO] [Runtime=runc] [Benchmark=nc] [Iteration=1/2]
[2026-04-30 08:42:21] [INFO] Running nc (runtime=runc)
docker run -d --memory=8g --memory-swap=8g --runtime=runc --cpuset-cpus=0-7 --name net_curl_low net_curl_low 1
979df427ecbafd1986dffce53e98784cfc5b0b844efe2615e875e8cc793b29d5
=== Difference ===
Metric          Value       
bytes_recv      436281      
bytes_sent      5914        
packets_recv    80          
packets_sent    75          
errin           0           
errout          0           
dropin          0           
dropout         0           
=== Curl Timing ===
dns=0.056925 tcp=0.088936 tls=0.134415 total=0.306649
=== TCP Retransmits ===
RetransSegs: 0
=== Socket Stats (ss -s) Before ===
Total: 2
TCP:   41 (estab 0, closed 41, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       0         0         0        
INET      0         0         0        
FRAG      0         0         0        

=== Socket Stats (ss -s) After ===
Total: 3
TCP:   42 (estab 0, closed 41, orphaned 1, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       1         1         0        
INET      1         1         0        
FRAG      0         0         0        

net_curl_low
[2026-04-30 08:42:23] [INFO] Cooling down (10s)
[2026-04-30 08:42:33] [INFO] [Runtime=runc] [Benchmark=nc] [Iteration=2/2]
[2026-04-30 08:42:33] [INFO] Running nc (runtime=runc)
docker run -d --memory=8g --memory-swap=8g --runtime=runc --cpuset-cpus=0-7 --name net_curl_low net_curl_low 1
b233fba89ae271bd157d828547c88e24b10f772610f30484785001d662d56df1
=== Difference ===
Metric          Value       
bytes_recv      437666      
bytes_sent      6844        
packets_recv    100         
packets_sent    80          
errin           0           
errout          0           
dropin          0           
dropout         0           
=== Curl Timing ===
dns=0.289705 tcp=0.329636 tls=0.382109 total=0.589466
=== TCP Retransmits ===
RetransSegs: 0
=== Socket Stats (ss -s) Before ===
Total: 2
TCP:   41 (estab 0, closed 41, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       0         0         0        
INET      0         0         0        
FRAG      0         0         0        

=== Socket Stats (ss -s) After ===
Total: 3
TCP:   42 (estab 0, closed 41, orphaned 1, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       1         1         0        
INET      1         1         0        
FRAG      0         0         0        

net_curl_low

==================================================================
Runtime: crun
==================================================================
[2026-04-30 08:42:34] [INFO] [Runtime=crun] [Benchmark=nc] [Iteration=1/2]
[2026-04-30 08:42:34] [INFO] Running nc (runtime=crun)
docker run -d --memory=8g --memory-swap=8g --runtime=crun --cpuset-cpus=0-7 --name net_curl_low net_curl_low 1
7dc00e449fc59c505a4218a1d886469320a23bb014f8bb184c67ddb9c9845ffa
=== Difference ===
Metric          Value       
bytes_recv      437164      
bytes_sent      6748        
packets_recv    93          
packets_sent    90          
errin           0           
errout          0           
dropin          0           
dropout         0           
=== Curl Timing ===
dns=0.068896 tcp=0.123253 tls=0.187319 total=0.434630
=== TCP Retransmits ===
RetransSegs: 0
=== Socket Stats (ss -s) Before ===
Total: 2
TCP:   41 (estab 0, closed 41, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       0         0         0        
INET      0         0         0        
FRAG      0         0         0        

=== Socket Stats (ss -s) After ===
Total: 3
TCP:   42 (estab 0, closed 41, orphaned 1, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       1         1         0        
INET      1         1         0        
FRAG      0         0         0        

net_curl_low
[2026-04-30 08:42:36] [INFO] Cooling down (10s)
[2026-04-30 08:42:46] [INFO] [Runtime=crun] [Benchmark=nc] [Iteration=2/2]
[2026-04-30 08:42:46] [INFO] Running nc (runtime=crun)
docker run -d --memory=8g --memory-swap=8g --runtime=crun --cpuset-cpus=0-7 --name net_curl_low net_curl_low 1
394a62b704658a7dd4b1195ca31ff40d11bf2bc651faa0eef019e4242119d461
=== Difference ===
Metric          Value       
bytes_recv      434058      
bytes_sent      3970        
packets_recv    46          
packets_sent    43          
errin           0           
errout          0           
dropin          0           
dropout         0           
=== Curl Timing ===
dns=0.362966 tcp=0.374573 tls=0.417742 total=0.489321
=== TCP Retransmits ===
RetransSegs: 0
=== Socket Stats (ss -s) Before ===
Total: 3
TCP:   41 (estab 0, closed 41, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       0         0         0        
INET      0         0         0        
FRAG      0         0         0        

=== Socket Stats (ss -s) After ===
Total: 2
TCP:   41 (estab 0, closed 41, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       0         0         0        
INET      0         0         0        
FRAG      0         0         0        

net_curl_low

==================================================================
Runtime: youki
==================================================================
[2026-04-30 08:42:47] [INFO] [Runtime=youki] [Benchmark=nc] [Iteration=1/2]
[2026-04-30 08:42:47] [INFO] Running nc (runtime=youki)
docker run -d --memory=8g --memory-swap=8g --runtime=youki --name net_curl_low net_curl_low 1
641075aa1f7d1b0cc78d622517304bfc4b15207c17fa0c7b91a01899e70dc37a
=== Difference ===
Metric          Value       
bytes_recv      440998      
bytes_sent      11666       
packets_recv    150         
packets_sent    151         
errin           0           
errout          0           
dropin          0           
dropout         0           
=== Curl Timing ===
dns=0.078017 tcp=0.162450 tls=0.263799 total=0.734210
=== TCP Retransmits ===
RetransSegs: 0
=== Socket Stats (ss -s) Before ===
Total: 2
TCP:   41 (estab 0, closed 41, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       0         0         0        
INET      0         0         0        
FRAG      0         0         0        

=== Socket Stats (ss -s) After ===
Total: 3
TCP:   42 (estab 0, closed 41, orphaned 1, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       1         1         0        
INET      1         1         0        
FRAG      0         0         0        

net_curl_low
[2026-04-30 08:42:48] [INFO] Cooling down (10s)
[2026-04-30 08:42:58] [INFO] [Runtime=youki] [Benchmark=nc] [Iteration=2/2]
[2026-04-30 08:42:58] [INFO] Running nc (runtime=youki)
docker run -d --memory=8g --memory-swap=8g --runtime=youki --name net_curl_low net_curl_low 1
b35960373c45a6546b0ac8ae990272ed3d2b9327cd1041884e0140404e991259
=== Difference ===
Metric          Value       
bytes_recv      433510      
bytes_sent      3316        
packets_recv    38          
packets_sent    38          
errin           0           
errout          0           
dropin          0           
dropout         0           
=== Curl Timing ===
dns=0.058872 tcp=0.067630 tls=0.098674 total=0.154863
=== TCP Retransmits ===
RetransSegs: 0
=== Socket Stats (ss -s) Before ===
Total: 2
TCP:   41 (estab 0, closed 41, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       0         0         0        
INET      0         0         0        
FRAG      0         0         0        

=== Socket Stats (ss -s) After ===
Total: 2
TCP:   41 (estab 0, closed 41, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       0         0         0        
INET      0         0         0        
FRAG      0         0         0        

net_curl_low

==================================================================
Runtime: runsc
==================================================================
[2026-04-30 08:42:59] [INFO] [Runtime=runsc] [Benchmark=nc] [Iteration=1/2]
[2026-04-30 08:42:59] [INFO] Running nc (runtime=runsc)
docker run -d --memory=8g --memory-swap=8g --runtime=runsc --cpuset-cpus=0-7 --name net_curl_low net_curl_low 1
226e6274a963480e78669471d031295e70e4937e39eb3cc9da9185eda729d045
ss: get_sockstat: No such file or directory
cat: /proc/net/softnet_stat: No such file or directory
ss: get_sockstat: No such file or directory
cat: /proc/net/softnet_stat: No such file or directory
=== Difference ===
Metric          Value       
bytes_recv      435230      
bytes_sent      6022        
packets_recv    80          
packets_sent    79          
errin           0           
errout          0           
dropin          0           
dropout         0           
=== Curl Timing ===
dns=0.076313 tcp=0.119739 tls=0.179366 total=0.367056
=== TCP Retransmits ===
RetransSegs: 0
=== Socket Stats (ss -s) Before ===
Total: 0
TCP:   0 (estab 0, closed 0, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       0         0         0        
INET      0         0         0        
FRAG      0         0         0        

=== Socket Stats (ss -s) After ===
Total: 0
TCP:   0 (estab 0, closed 0, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       0         0         0        
INET      0         0         0        
FRAG      0         0         0        

net_curl_low
[2026-04-30 08:43:01] [INFO] Cooling down (10s)
[2026-04-30 08:43:11] [INFO] [Runtime=runsc] [Benchmark=nc] [Iteration=2/2]
[2026-04-30 08:43:11] [INFO] Running nc (runtime=runsc)
docker run -d --memory=8g --memory-swap=8g --runtime=runsc --cpuset-cpus=0-7 --name net_curl_low net_curl_low 1
ee63e49f765d71e8450847ca7d861f828d5c8bc014ade853d91551a4a0f70095
ss: get_sockstat: No such file or directory
cat: /proc/net/softnet_stat: No such file or directory
ss: get_sockstat: No such file or directory
cat: /proc/net/softnet_stat: No such file or directory
=== Difference ===
Metric          Value       
bytes_recv      433590      
bytes_sent      3860        
packets_recv    48          
packets_sent    44          
errin           0           
errout          0           
dropin          0           
dropout         0           
=== Curl Timing ===
dns=0.097609 tcp=0.108541 tls=0.161668 total=0.233730
=== TCP Retransmits ===
RetransSegs: 0
=== Socket Stats (ss -s) Before ===
Total: 0
TCP:   0 (estab 0, closed 0, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       0         0         0        
INET      0         0         0        
FRAG      0         0         0        

=== Socket Stats (ss -s) After ===
Total: 0
TCP:   0 (estab 0, closed 0, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       0         0         0        
TCP       0         0         0        
INET      0         0         0        
FRAG      0         0         0        

net_curl_low

==================================================================
Runtime: io.containerd.kata.v2
==================================================================
[2026-04-30 08:43:13] [INFO] [Runtime=io.containerd.kata.v2] [Benchmark=nc] [Iteration=1/2]
[2026-04-30 08:43:13] [INFO] Running nc (runtime=io.containerd.kata.v2)
docker run -d --memory=8g --memory-swap=8g --runtime=io.containerd.kata.v2 --cpuset-cpus=0-7 --name net_curl_low net_curl_low 1
a1d1dd40d9623c5cb587462182d4cd94abb37d385cc5ff24c624d1b997cfa376
=== Difference ===
Metric          Value       
bytes_recv      434588      
bytes_sent      4086        
packets_recv    53          
packets_sent    49          
errin           0           
errout          0           
dropin          0           
dropout         0           
=== Curl Timing ===
dns=0.100823 tcp=0.118821 tls=0.431861 total=0.561995
=== TCP Retransmits ===
RetransSegs: 0
=== Socket Stats (ss -s) Before ===
Total: 36
TCP:   0 (estab 0, closed 0, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       2         1         1        
TCP       0         0         0        
INET      2         1         1        
FRAG      0         0         0        

=== Socket Stats (ss -s) After ===
Total: 36
TCP:   0 (estab 0, closed 0, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       2         1         1        
TCP       0         0         0        
INET      2         1         1        
FRAG      0         0         0        

net_curl_low
[2026-04-30 08:43:19] [INFO] Cooling down (10s)
[2026-04-30 08:43:29] [INFO] [Runtime=io.containerd.kata.v2] [Benchmark=nc] [Iteration=2/2]
[2026-04-30 08:43:29] [INFO] Running nc (runtime=io.containerd.kata.v2)
docker run -d --memory=8g --memory-swap=8g --runtime=io.containerd.kata.v2 --cpuset-cpus=0-7 --name net_curl_low net_curl_low 1
966cc58f71a9125bdc889e23fb1b78bbfe1a3fd3fb7cd18f452a7b170c32417a
=== Difference ===
Metric          Value       
bytes_recv      438030      
bytes_sent      7284        
packets_recv    104         
packets_sent    98          
errin           0           
errout          0           
dropin          0           
dropout         0           
=== Curl Timing ===
dns=0.300402 tcp=0.345104 tls=0.433180 total=0.607416
=== TCP Retransmits ===
RetransSegs: 0
=== Socket Stats (ss -s) Before ===
Total: 36
TCP:   0 (estab 0, closed 0, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       2         1         1        
TCP       0         0         0        
INET      2         1         1        
FRAG      0         0         0        

=== Socket Stats (ss -s) After ===
Total: 36
TCP:   0 (estab 0, closed 0, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW       0         0         0        
UDP       2         1         1        
TCP       0         0         0        
INET      2         1         1        
FRAG      0         0         0        

net_curl_low

==================================================================
Cleanup
==================================================================

==================================================================
Suite Completed
==================================================================
```
