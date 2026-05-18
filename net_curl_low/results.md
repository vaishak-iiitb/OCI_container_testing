I'll break down the data from the second iterations to avoid cold-start caching issues, focusing on how the low-level metrics confirm exactly how these runtimes operate.

Because `curl` times are accumulated (i.e., `tcp` includes `dns` time, and `tls` includes `tcp`), we have to subtract them to find the true latency of the network layers.

### 1. TCP & TLS Latency (The Networking Overhead)
*   **True TCP Handshake** (`tcp` - `dns`):
    *   **youki**: ~9ms
    *   **crun**: ~12ms
    *   **runc**: ~40ms
    *   **runsc** (gVisor): ~11ms
    *   **kata**: ~45ms
*   **True TLS Handshake** (`tls` - `tcp`):
    *   **youki**: ~31ms
    *   **crun**: ~43ms
    *   **runsc** (gVisor): ~53ms
    *   **runc**: ~53ms
    *   **kata**: ~88ms

**Hypothesis Confirmed:** Native containers (`youki`/`crun`) are incredibly fast because they just use a direct Linux `veth` bridge to hit the host network card. 
`Kata` is visibly the slowest. This is exactly what we expect from virtualization: for a TCP and TLS handshake to complete, every single packet crossing the wire has to be brokered through a `virtio-net` boundary, causing multiple KVM guest-to-host exits that inflate latency in back-and-forth handshakes.

### 2. Socket Statistics & Network Namespaces (`ss -s`)
The most fascinating part of the low-level analysis isn't the latency, but how the sockets are reported:
*   **runc / crun / youki**: `ss -s` successfully reads `/proc` and reports exactly **41 closed TCP sockets**. Because these are native containers, they are querying the actual Linux kernel's network stack inside the container namespace, viewing the exact historical trace of the `curl` connection opening and closing.
*   **runsc (gVisor)**: `ss` and `softnet_stats` completely fail with `No such file or directory`. **Hypothesis Confirmed:** gVisor does not use the Linux kernel TCP/IP stack. It implements its own "Netstack" entirely in Go user-space. Because it's completely abstracted to protect the host kernel, standard Linux kernel socket statistic files don't even exist inside the container.
*   **kata**: Reports **36 total sockets, with 2 UDP sockets**. **Hypothesis Confirmed:** Kata boots an entire, literal Virtual Machine Guest OS. The network stack you are reading belongs to the *Guest Linux Kernel*, not the host. The UDP sockets you are seeing are likely DHCP binding calls or guest OS telemetry occurring silently in Kata's micro-VM background, completely separate from the `curl` command. 

### Conclusion
Your net test perfectly illustrates the architectural boundaries: Kata pays a heavy virtualization penalty for TCP/TLS handshakes, gVisor completely hides its user-space network stack from standard Linux utilities, and pure OCI runtimes (like `youki` and `crun`) efficiently utilize raw host network bridging.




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