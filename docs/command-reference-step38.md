# Linux Networking Laboratory — Command Reference

Cumulative command inventory for Project C. Updated through Step 36 (Prometheus, exporter, active health probes, and PromQL). Continue updating after each step. Run PowerShell commands from the project root unless stated otherwise; Linux commands run inside a container unless noted.

## Docker and Docker Compose

| Command | What it does | Example / notes |
|---|---|---|
| `docker --version` | Display Docker CLI version | `docker --version` |
| `docker info --format` | Display selected daemon information | `docker info --format '{{.OSType}}'` |
| `docker compose version` | Display Compose version | `docker compose version` |
| `docker run` | Create and start a container from an image | `docker run --rm hello-world`; `--rm` removes it on exit |
| `docker compose up` | Create/start Compose services | `docker compose up -d --build`; `-d` detaches, `--build` builds images |
| `docker compose ps` | List project containers and status | `docker compose ps` |
| `docker compose exec` | Run command inside running service container | `docker compose exec client bash` |
| `docker compose cp` | Copy files into or out of service containers | `docker compose cp scripts/system_diagnostics.sh client:/tmp/system_diagnostics.sh` |
| `docker compose logs` | Display service stdout/stderr logs | `docker compose logs --tail 20 server` |
| `docker compose restart` | Restart existing service containers | `docker compose restart client` |
| `docker compose stop` | Stop containers without removing them | `docker compose stop` |
| `docker compose start` | Start previously stopped containers | `docker compose start` |
| `docker compose down` | Stop/remove service containers and Compose networks | `docker compose down`; container writable-layer data is lost |

## Windows and WSL setup

| Command | What it does | Example / notes |
|---|---|---|
| `wsl --install` | Install/configure WSL and default distro where applicable | Usually run as administrator |
| `wsl --status` | Show WSL status/default version | `wsl --status` |
| `wsl --list --verbose` | List distributions, states, and WSL versions | `wsl --list --verbose` |
| `dism.exe /online /enable-feature` | Enable a Windows optional feature | `/featurename:VirtualMachinePlatform /all /norestart`; run as administrator |
| `mkdir` (PowerShell) | Create directory | `mkdir linux-networking-lab` |
| `cd` (PowerShell) | Change current directory | `cd linux-networking-lab` |
| `curl.exe` (PowerShell) | Make HTTP request using actual curl binary | `curl.exe http://localhost:8000` |

## Linux process and resource inspection

| Command | What it does | Example / notes |
|---|---|---|
| `ps aux` | List processes and ownership/resource stats | `ps aux` |
| `ps -ef --forest` | Show hierarchical process list | `ps -ef --forest` |
| `ps -p` | Inspect specific PID | `ps -p 1 -o pid,ppid,user,comm,args` |
| `sleep` | Pause for a duration; useful as test process | `sleep 300 &` starts background job; `sleep infinity` persists |
| `jobs -l` | Show shell job IDs and PIDs | `jobs -l` |
| `kill` | Send signal to a process/job | `kill %1` sends TERM to job 1 |
| `free -h` | Show memory statistics | `free -h`; may reflect Docker VM memory |
| `uptime` | Show uptime and load averages | `uptime`; may reflect Docker VM |
| `cat /proc/meminfo` | Read kernel memory information | `cat /proc/meminfo | head -20` |
| `uname -a` | Display kernel/system information | `uname -a` |
| `hostname` | Print system hostname | `hostname` |
| `whoami` | Print effective username | `whoami` |
| `id` | Show user/group identifiers | `id` or `id labuser` |

## Linux users, permissions, and filesystem

| Command | What it does | Example / notes |
|---|---|---|
| `useradd` | Create a Linux account | `useradd -m -s /bin/bash labuser` |
| `su` | Run command as another user | `su -s /bin/bash labuser -c 'cat /lab/permissions/config.txt'` |
| `ls -l` | List permissions, owner, size, etc. | `ls -l config.txt` |
| `ls -la` | Include hidden files and detailed metadata | `ls -la` |
| `ls -ld` | Inspect directory itself, not its contents | `ls -ld /home/labuser` |
| `chmod` | Change permission bits | `chmod 600 config.txt` (owner read/write only) |
| `chown` | Change file ownership | `chown labuser:labuser config.txt` |
| `mkdir -p` | Create directory including parent directories | `mkdir -p /lab/permissions` |
| `echo ... > file` | Write text to file, replacing content | `echo 'test' > /tmp/lab-test.txt` |
| `cat` | Read/concatenate file contents | `cat /etc/passwd` |
| `head -20` | Show first 20 lines | `mount | head -20` |
| `mount` | Show mounted filesystems | `mount | head -20` |
| `df -h` | Show filesystem space usage | `df -h /` |
| `df -i` | Show inode usage | `df -i /` |

## Networking, DNS, and service troubleshooting

| Command | What it does | Example / notes |
|---|---|---|
| `ip addr` | Show network interfaces and addresses | `ip addr` |
| `ip -brief addr` | Concise network interface address list | `ip -brief addr` |
| `ip route` | Show IP routing table | `ip route` |
| `ping -c` | Send specified number of ICMP probes | `ping -c 4 server` |
| `getent hosts` | Resolve a hostname via system name services | `getent hosts server` |
| `curl` | Send an HTTP request | `curl http://server:8000` |
| `nc -vz` | Check TCP connection without sending data | `nc -vz server 8000`; `-v` verbose, `-z` scan mode |
| `ss -tuln` | Show listening TCP and UDP sockets numerically | `ss -tuln` |

## Shell and scripting

| Syntax / command | What it does | Example / notes |
|---|---|---|
| `bash script.sh` | Execute Bash script | `bash /tmp/system_diagnostics.sh` |
| `set -euo pipefail` | Exit on failures/unset vars and detect pipeline errors | Useful for diagnostic/automation scripts |
| `&` | Execute command in background | `sleep 300 &` |
| `\|` | Pipe stdout to next command | `ps aux \| grep '[s]leep'` |
| `grep` | Search text | `ps aux \| grep '[p]ython3'` |
| `exit` | Leave current shell | `exit` |

## Git and GitHub

| Command | What it does | Example / notes |
|---|---|---|
| `git add` | Stage changes | `git add scripts/system_diagnostics.sh` |
| `git commit -m` | Commit staged changes | `git commit -m 'Add Linux system diagnostics script'` |
| `git push` | Push commits to configured remote | `git push` |


## Chunk 3 — IP, routing, DNS, TCP/UDP, packet capture (Steps 11–15)

Run Linux examples inside a container unless stated otherwise. For some tests use two PowerShell terminals, each in the project directory.

| Command | What it does | Example / notes |
|---|---|---|
| `docker network ls` | List Docker networks | `docker network ls` (PowerShell) |
| `docker network inspect` | Show a Docker network's configuration | `docker network inspect <network-name>`; use the actual name from `docker network ls` |
| `ip -4 -brief addr` | Show IPv4 addresses in compact form | `ip -4 -brief addr` |
| `ip -4 route` | Show IPv4 routing table | `ip -4 route` |
| `ip route get` | Show chosen route for destination IP | `ip route get 1.1.1.1`; displays selected interface and source address |
| `ip link show` | Show interface names, state, MTU | `ip link show eth0` |
| `ping -c 3` | Send three ICMP echo requests | `ping -c 3 server` |
| `getent ahostsv4` | Resolve name through host's name service using IPv4 | `getent ahostsv4 server` |
| `dig` | Query DNS | `dig server`; Docker's embedded DNS often answers Compose service names |
| `dig +short` | Show short DNS answers | `dig +short server` |
| `cat /etc/resolv.conf` | Examine configured DNS resolver | Often points to `127.0.0.11` inside Docker containers |
| `curl -v` | Show HTTP request details and connection setup | `curl -v http://server:8000/` |
| `curl -I` | Request only HTTP headers | `curl -I http://server:8000/` |
| `ss -ltn` | List listening TCP sockets using numeric addresses | `ss -ltn` on server |
| `nc -vz -w 2` | Test a TCP connection with 2s timeout | `nc -vz -w 2 server 8000` |
| `nc -u -l` | Listen for UDP datagrams | `nc -u -l 9999` on server; Ctrl+C ends it |
| `nc -u -w 2` | Send UDP data and stop after timeout | `printf 'hello over UDP\n' \| nc -u -w 2 server 9999` (inside client) |
| `ss -lun` | List listening UDP sockets using numeric addresses | `ss -lun` on server while UDP listener is running |
| `tcpdump -ni eth0` | Capture packets on `eth0`; don't resolve names | `tcpdump -ni eth0 -c 12 'tcp port 8000 or icmp'` |
| `tcpdump -c` | Stop capture after N matching packets | `-c 12` |
| `tcpdump -w` | Write packet capture to file | `tcpdump -ni eth0 -c 12 -w /tmp/lab.pcap 'tcp port 8000 or icmp'` |
| `tcpdump -r` | Read a saved packet capture | `tcpdump -nn -r /tmp/lab.pcap` |
| `printf` | Print formatted data reliably | `printf 'hello over UDP\n'` |
| `docker compose exec -T` | Execute without allocating a pseudo-TTY | `docker compose exec -T client sh -c '...'` useful for piping input |

### Flag highlights

- `ip -4`: IPv4 only. `ip -brief`: compact summary. `ip route get`: query routing decision, does not send traffic.
- `dig +short`: concise answers. `getent`: uses configured system name-service resolution, unlike a standalone DNS query.
- `nc -v`: verbose; `-z`: scan/connect without sending data; `-w 2`: timeout; `-u`: UDP; `-l`: listen.
- `tcpdump -i`: interface; `-n`: no hostname lookup; `-nn`: no host or service-name lookup; `-c`: packet limit; `-w`: save capture; `-r`: read capture.
- An ICMP echo reply means basic connectivity, not that the HTTP service works. A TCP connection check verifies an open TCP port, not necessarily a healthy HTTP response.
- UDP is connectionless: successfully sending a UDP datagram does **not** prove a listener received it. Verify the server terminal output.
- `docker compose down` removes containers, so unmounted files and users created inside them disappear. Host-side scripts persist.
- A container's `127.0.0.1` is the container itself, not its peer or the Windows host.

## Important concepts to turn into flashcards

- `docker compose stop` preserves containers and their writable layer; `docker compose down` removes containers and that non-persisted layer. Named volumes remain unless removed explicitly.
- `docker compose restart` restarts the existing container; recreating it is different.
- A container commonly has its main application as PID 1; it does not necessarily run `systemd`.
- Container kernel/proc statistics can reflect the Docker Desktop VM rather than strict container usage.
- `chmod 600`: owner read/write, group none, others none. `chmod 640`: owner read/write, group read, others none.
- Docker Compose service names can resolve through Docker DNS on a shared user-defined network.
- `127.0.0.1:8000:8000` publishes the container's HTTP port to the Windows host's loopback interface.
- Docker logs capture stdout/stderr; they are not necessarily `journald` logs.
- Inodes and disk bytes are separate exhaustion limits.

## Future update policy

Add each new command with its category, brief definition, example, flags, and any important caveats. Avoid duplicate rows. Can later export to Anki TSV/CSV with front (question), back (answer), and tags.


## Step 16 — Docker network segmentation

| Command | What it does | Example / notes |
|---|---|---|
| `docker compose config` | Validate and display the effective Compose configuration | Run in the project directory before applying network changes |
| `docker network ls` | List Docker networks | Find the two project bridge networks |
| `docker compose up -d --build` | Rebuild and reconcile containers with changed configuration | Creates the newly defined isolated service and network |
| `docker compose ps` | Show status of all Compose services | Check client, server, and isolated |
| `docker compose exec SERVICE COMMAND` | Execute a command in the chosen service | `docker compose exec isolated ip route` |
| `getent hosts NAME` | Resolve a hostname using configured name service | `docker compose exec client getent hosts isolated` (expected to fail) |
| `ping -c N NAME` | Send a limited number of ICMP echo probes | `docker compose exec client ping -c 3 server` |
| `ip -4 addr` | Show IPv4 addresses for container interfaces | `docker compose exec isolated ip -4 addr` |
| `ip route` | Display kernel routing entries | Compare `client` and `isolated` routes |
| `curl --connect-timeout 3 URL` | Limit time to establish a connection when testing a URL | `docker compose exec isolated curl --connect-timeout 3 http://server:8000` |

**Concepts:** A Compose service must explicitly join a declared user-defined network to participate in it. Docker's service-name DNS resolution applies among containers sharing the relevant network. Failed hostname resolution alone does not prove all IP traffic is blocked.

## Step 17 — Dual-homed Linux router

| Command / setting | What it does | Example / notes |
|---|---|---|
| `docker compose config` | Validate and display resolved Compose configuration | Check service membership before deployment |
| `docker compose up -d --build` | Rebuild and run the four-container topology | Includes new `router` service |
| `docker compose ps` | Verify all service containers are running | Confirm `lab-router` appears |
| `docker compose exec router bash` | Open a shell in the dual-homed router container | Investigate networking from router namespace |
| `ip -4 -brief addr` | Show concise IPv4 interface configuration | Expect `lo`, `eth0`, `eth1` on router |
| `ip -4 route` | Show IPv4 routing table | Expect directly connected routes to both Docker networks |
| `ping -c 3 client` | Test router's reachability to client on Network A | Run inside router |
| `ping -c 3 isolated` | Test router's reachability to isolated node on Network B | Run inside router |
| `curl -I http://server:8000` | Fetch HTTP headers from server | Run inside router; validates service reachability |
| `docker compose exec client ping -c 3 router` | Test client-to-router reachability | Router connected to `lab_net` |
| `docker compose exec isolated ping -c 3 router` | Test isolated-to-router reachability | Router connected to `isolated_net` |
| `docker compose exec client getent hosts isolated` | Check if cross-network DNS name resolves | Expected to fail; DNS visibility is network-scoped |

**Concepts:** A dual-homed host has interfaces on two networks. Direct connectivity to both subnets does not, by itself, demonstrate forwarding between them. Docker bridge-network firewall policies and Linux IP forwarding must be investigated separately.

## Step 18 — IP forwarding and routing readiness

| Command / configuration | Purpose | Example / notes |
|---|---|---|
| `sysctl net.ipv4.ip_forward` | Read the router container's IPv4 forwarding switch | `0` disabled, `1` enabled; a network namespace setting |
| `cat /proc/sys/net/ipv4/ip_forward` | Read the same forwarding switch directly via procfs | Useful if `sysctl` is missing |
| Compose `sysctls:` | Configure a namespace-scoped kernel parameter when the container starts | `net.ipv4.ip_forward: "1"` on `router` |
| Compose `cap_add:` | Add a specific Linux capability | `NET_ADMIN` permits changes to routes and network interfaces; use in a trusted lab |
| `docker compose up -d --force-recreate router` | Recreate router with revised Compose settings | Container-local temporary changes are lost on recreation |
| `docker compose exec router sysctl net.ipv4.ip_forward` | Confirm forwarding was enabled in router | Expected: `net.ipv4.ip_forward = 1` |
| `hostname -I` | List container IPv4/IPv6 interface addresses (not necessarily just one) | `docker compose exec client hostname -I` |
| `ip route get ADDRESS` | Show the routing decision for a given destination without sending traffic | `ip route get <client-ip>`; substitute actual address |

**Concept reminder:** IP forwarding, routing entries, and firewall permissions are independent requirements for successful inter-subnet traffic. Docker bridge isolation/firewall rules can prevent communication even when the router has forwarding enabled.

## Step 19 — Static routes between Docker networks

| Command / configuration | Purpose | Example / notes |
|---|---|---|
| Compose `cap_add: [NET_ADMIN]` | Allow a lab container to administer its own routing table | Add to `client` and `isolated` services; avoid unnecessary privileges elsewhere |
| `docker compose up -d --force-recreate client isolated` | Apply revised capabilities to two services | Recreates these containers and loses non-persistent changes |
| `ip -4 route` | Show IPv4 destination networks, next hops, and interfaces | Run on client, router, isolated to identify subnets |
| `ip -4 -brief addr` | Display the router's two IPv4 interface addresses | Match each interface to its network using connected routes |
| `ip route add NETWORK via GATEWAY` | Add a static route through a reachable next-hop address | Example: `ip route add 172.19.0.0/16 via 172.18.0.4` (use actual addresses) |
| `ip route get ADDRESS` | Inspect which outgoing route Linux would select | `ip route get <isolated-ip>`; no packets transmitted |
| `ping -c 3 -W 2 ADDRESS` | Send three ICMP probes with a per-reply timeout | Test actual cross-subnet traffic after both return paths exist |
| `traceroute -n -m 5 -w 1 ADDRESS` | Probe forwarding hops without DNS lookups, max five hops, one-second wait | ICMP responses may be filtered; no guarantee of complete trace |
| `hostname -I` | List local addresses (possibly multiple) | Retrieve destination IPv4 address for a direct test |
| `ip route del NETWORK` | Remove an added static route when resetting lab state | Example: `ip route del 172.19.0.0/16` on client |

**Concepts:** Routes are directional. A return path is necessary for bidirectional communication. A successful `ip route get` establishes a route selection, not packet delivery. Docker bridge firewall policies can affect actual traffic. Static `ip route add` changes inside a container are temporary and disappear after container recreation.

## Step 20 — Trace inter-subnet traffic and diagnose a broken route

| Command | Purpose | Example / notes |
|---|---|---|
| `docker compose ps` | Check that all four lab containers are running | `docker compose ps` |
| `docker compose exec router ip -4 -brief addr` | Identify the router interfaces for each Docker subnet | In this lab: `eth1` = Network A and `eth0` = Network B; verify after any recreation |
| `docker compose exec router sysctl net.ipv4.ip_forward` | Confirm the router can forward IPv4 traffic | Expected value `1` |
| `docker compose exec client ip route get 172.19.0.2` | Check the client's selected next hop | Expected `via 172.18.0.4` for the addresses recorded in Step 19 |
| `docker compose exec router tcpdump -ni any 'icmp and host 172.19.0.2'` | Observe ICMP crossing the router on all interfaces | Run in PowerShell terminal A; stop with Ctrl+C |
| `docker compose exec client ping -c 3 172.19.0.2` | Generate ICMP echo requests across the two subnets | Run in terminal B while capturing packets |
| `docker compose exec client ip route replace unreachable 172.19.0.0/16` | Deliberately install an unreachable route for a controlled failure | Lab only; expected local unreachable error for Network B |
| `docker compose exec client ip route get 172.19.0.2` | Confirm the unreachable route is active | Should fail with an unreachable-route indication |
| `docker compose exec client ping -c 3 -W 2 172.19.0.2` | Test the failure while route is intentionally broken | Should fail without traversing router |
| `docker compose exec client ip route replace 172.19.0.0/16 via 172.18.0.4` | Restore the original route through the router | Restore immediately; adjust if network addresses have changed |
| `docker compose exec isolated ip route get 172.18.0.3` | Check the return path from isolated to client | Expected `via 172.19.0.3` in this lab |

**Concepts:** Successful ICMP alone shows reachability; seeing requests arrive on one router interface and leave on another provides direct evidence of forwarding. `tcpdump -i any` can show a transit packet more than once (once on each interface). An `unreachable` route deliberately rejects traffic locally. Use actual IP addresses if container addresses change. These changes are temporary and are erased when containers are recreated.


## Step 21 — Firewall fundamentals and nftables

| Command / configuration | Purpose | Notes |
|---|---|---|
| `nftables` (Dockerfile package) | Install userspace firewall administration tools | Rebuild the Docker image after adding the package |
| `cap_add: [NET_ADMIN]` (Compose) | Grant network administration capabilities to the server container | Local lab only; do not grant needlessly in production |
| `docker compose up -d --build` | Rebuild and start modified lab containers | May recreate containers and erase manually added routes from Steps 19–20 |
| `docker compose exec server nft --version` | Check nftables installation | Shows version |
| `docker compose exec client curl -I --max-time 5 http://server:8000` | Baseline HTTP HEAD request | Expect HTTP response before rule, timeout during drop, HTTP response after cleanup |
| `docker compose exec server nft list ruleset` | Inspect current rules within the server namespace | Do not flush other rules |
| `getent ahostsv4 client` | Resolve client IPv4 address from the server | Used for source-IP firewall match |
| `CLIENT_IP=$(getent ahostsv4 client | awk 'NR==1 {print $1}')` | Save first resolved IPv4 address to a Bash variable | Run inside server container; check with `echo "$CLIENT_IP"` |
| `nft add table inet lab_filter` | Create a dedicated nftables table | `inet` supports IPv4 and IPv6 rule families |
| `nft 'add chain inet lab_filter input { type filter hook input priority 0; policy accept; }'` | Attach a packet-filtering input chain with an accept default | Quoted to protect semicolons and braces from Bash |
| `nft add rule inet lab_filter input ip saddr "$CLIENT_IP" tcp dport 8000 counter drop` | Drop client IPv4 traffic to HTTP port 8000 and count matches | Other sources and ports remain unaffected by this rule |
| `nft list table inet lab_filter` | Review our table and packet counters | Counter should increase after failed HTTP test |
| `docker compose exec client curl -I --connect-timeout 3 --max-time 5 http://server:8000` | Observe TCP timeout caused by packet drop | Error exit code expected while rule exists |
| `docker compose exec client ping -c 3 server` | Verify ICMP still succeeds | Shows protocol/port-specific filtering rather than total host isolation |
| `docker compose exec server nft delete table inet lab_filter` | Remove the experimental firewall rule safely | Prefer deleting the dedicated table, not flushing the entire ruleset |

**Concepts:** Netfilter is the Linux packet-processing subsystem; nftables provides rule management. Tables contain chains and rules. `input` hooks see packets destined for the local container. A `drop` action silently discards matching packets, whereas `reject` returns an error. After Docker Compose recreation, manually configured routes may need to be restored before advanced inter-subnet experiments.


## Step 22 — Stateful Firewalls and Connection Tracking

| Command / expression | Explanation | Example |
|---|---|---|
| `nft --version` | Verify the installed nftables utility | `docker compose exec server nft --version` |
| `nft add table inet lab_stateful` | Create a temporary IPv4/IPv6 firewall table | Inside the server container |
| `nft 'add chain inet lab_stateful input { type filter hook input priority 0; policy drop; }'` | Define an incoming-packet chain with a default deny policy | Quote braces and semicolons in Bash |
| `ct state established,related` | Match traffic belonging to established or related tracked flows | `nft add rule inet lab_stateful input ct state established,related counter accept` |
| `iif lo` | Match packets arriving via the loopback interface | `nft add rule inet lab_stateful input iif lo counter accept` |
| `ip protocol icmp` | Match IPv4 ICMP packets | `nft add rule inet lab_stateful input ip protocol icmp counter accept` |
| `ct state new tcp dport 8000` | Match packets initiating TCP connections to port 8000 | `nft add rule inet lab_stateful input ct state new tcp dport 8000 counter accept` |
| `counter` | Track matching packet and byte totals | Read results with `nft list table inet lab_stateful` |
| `nft list table inet lab_stateful` | List the experiment's rules and counters | Run after generating HTTP and ICMP traffic |
| `curl -I --max-time 5 http://server:8000` | Verify permitted HTTP connectivity | From the client container |
| `ping -c 3 server` | Verify permitted ICMP connectivity | From the client container |
| `nft delete table inet lab_stateful` | Remove only the experimental firewall table | Cleanup after testing |
| `nft list ruleset` | Inspect the complete nftables ruleset | Ensure experimental table has been removed |

**Concepts:** Netfilter connection tracking (`conntrack`) marks flows with states including `new`, `established`, `related`, and `invalid`. A `policy drop` chain denies unmatched traffic. The `ct state established,related accept` pattern permits existing flow traffic, while a selective `ct state new tcp dport 8000 accept` rule permits new HTTP connections. Rule counters help confirm which rule traffic hit. A separate chain can still drop a packet after another chain accepts it.


## Step 23 — Firewall logging and packet investigation

| Command | Explanation / use |
|---|---|
| `docker compose ps` | Show running services in the Compose project. |
| `docker compose exec client curl -I --max-time 5 http://server:8000` | Baseline HEAD request to HTTP service; check before and after firewall tests. |
| `docker compose exec server nft --version` | Verify nftables command is installed. |
| `getent ahostsv4 client` | Resolve the client's IPv4 addresses. |
| `CLIENT_IP=$(getent ahostsv4 client \| awk 'NR==1 {print $1}')` | Capture first IPv4 result in a Bash variable (remove escaped markdown pipe in actual terminal command). |
| `nft add table inet lab_audit` | Create a temporary experiment-specific inet firewall table. |
| `nft 'add chain inet lab_audit input { type filter hook input priority 0; policy accept; }'` | Create an input chain with accept default policy. |
| `nft add rule inet lab_audit input ip saddr "$CLIENT_IP" tcp dport 8000 limit rate 2/second log prefix "LAB23_DROP: "` | Log matching packets at a limited rate; logging itself does not block traffic. |
| `nft add rule inet lab_audit input ip saddr "$CLIENT_IP" tcp dport 8000 counter drop` | Independently count and drop all matching client-to-HTTP packets. |
| `nft list table inet lab_audit` | Inspect filter rules and accumulated packet/byte counts. |
| `docker compose exec client curl -I --connect-timeout 3 --max-time 5 http://server:8000` | Test expected failure while blocked, without a long wait. |
| `docker compose exec client ping -c 3 server` | Verify ICMP still works independently of HTTP. |
| `docker compose exec server tcpdump -ni eth0 'tcp port 8000'` | Capture TCP traffic arriving at the server; Ctrl+C to stop. |
| `nft delete table inet lab_audit` | Remove only the experimental firewall table and its rules. |
| `nft list ruleset` | Review remaining nftables rules. |
| `sudo journalctl -k` | On a full Linux host using systemd, view kernel journal messages; not reliably available inside Docker containers. |
| `sudo dmesg` | On a Linux host with sufficient permission, inspect kernel message ring buffer. |

**Review:** `nft log` emits to kernel logging (visibility varies inside Docker), `counter` records packet/byte hits, and `tcpdump` shows packets on network interfaces even if a firewall drops them later. Keep the log rule rate-limited and the drop rule unconditional. These experiments belong in a trusted disposable environment; do not change Docker Desktop host firewall settings.


## Step 24 — Version-controlled firewall policy

| Command or configuration | Purpose | Example / notes |
|---|---|---|
| `mkdir firewall` | Create a directory for committed firewall configuration | PowerShell, project root; skip if directory exists |
| Compose bind mount (`type: bind`, `read_only: true`) | Provide a local configuration file to a container without rebuilding the image | `./firewall/server.nft` to `/etc/nftables/lab-server.nft` |
| `nft -c -f FILE` | Check whether nftables can parse/validate a rule file without applying it | `docker compose run --rm --no-deps --entrypoint nft server -c -f /etc/nftables/lab-server.nft` |
| `nft -f FILE` | Load a declarative firewall policy from a file | Loaded at server startup in Compose with `nft -f /etc/nftables/lab-server.nft` |
| `nft list table inet lab_server` | Show the rules and counters from our dedicated table | `docker compose exec server nft list table inet lab_server` |
| `docker compose up -d --force-recreate server` | Recreate the server to apply changes to its container startup configuration | Recreates writable layer; doesn't alter the project source files |
| `docker compose logs --tail 30 server` | Diagnose startup errors when the policy can't be loaded | Displays application stdout/stderr |
| `docker compose exec client curl -I --max-time 5 http://server:8000` | Verify the approved HTTP port remains reachable | Expect HTTP headers |
| `docker compose exec client nc -vz -w 2 server 9999` | Generate disallowed TCP probes to test default-drop counters | Expect timeout rather than connection-refused when the firewall drops SYN packets |
| `docker compose exec server nft list table inet lab_server` | Confirm denied traffic increments the catch-all drop counter | Watch `counter packets` value after the probe |
| `docker compose config` | Validate merged Compose configuration | Run before recreation |
| `git add compose.yaml firewall/server.nft` | Stage infrastructure configuration for source control | Review diff before commit |

**Concepts:** Declarative configuration is reproducible and reviewable; read-only bind mounts ensure the service cannot modify its policy file; `nft -c -f` validates before applying; startup fails closed if the policy cannot be loaded; `policy drop` denies otherwise unmatched inbound traffic; a dedicated table avoids touching other rules; default-drop can still interfere with legitimate services, so approve needed ports explicitly. The `nft -f` file should be loaded only once in a fresh container namespace here; don't use `flush ruleset` in a shared Docker environment. A service bound to the expected port is required to prove application reachability.


## Step 25 — Automated infrastructure verification (PowerShell)

| Command / construct | Purpose | Example / notes |
|---|---|---|
| `docker compose ps --status running --services` | List running Compose service names for readiness checks | Confirm `client`, `server`, `isolated`, and `router` |
| `docker compose exec -T` | Execute a command non-interactively without a pseudo-TTY | `docker compose exec -T client getent hosts server` |
| `curl -fsSI --max-time 5 URL` | Treat HTTP errors as failures, suppress body, request headers, bound duration | `curl -fsSI --max-time 5 http://server:8000/` (inside client) |
| `getent hosts server` | Verify service-name resolution on the Docker network | Should succeed from client |
| `getent hosts isolated` | Check DNS separation | Expected failure from client on `lab_net` |
| `nft list table inet lab_server` | Check whether the reusable server firewall is installed | Verify an allow rule for TCP port 8000 |
| `nc -z -w 2 server 9999` | Test whether TCP port 9999 accepts connections | Expected failure; not by itself proof of a firewall drop |
| `ip route get ADDRESS` | Check Linux's selected path to the destination | Inspect next hop after static routes are restored |
| `.\scripts\verify-lab.ps1` | Run the Step 25 read-only lab verification script in PowerShell | Run from repository root |
| `$LASTEXITCODE` | Read the exit code from the last native program in PowerShell | `0` usually indicates success |
| `exit 1` | Signal a failure to a shell or future CI workflow | The verification script exits nonzero on failed required checks |

**Concepts:** Automated smoke tests verify whether the live lab matches basic expectations. A passed TCP connection test checks reachability, while a failed TCP test alone does not prove that the firewall caused it. The script treats the not-yet-persisted inter-subnet route as a warning rather than a required check. Run again after changing configurations or recreating containers.


## Step 26 — Nginx reverse proxy and application networking

| Command / configuration | Purpose | Example / note |
|---|---|---|
| `docker compose config` | Validate and display resolved Compose configuration | Run after adding `proxy` service |
| `docker compose up -d proxy` | Start the proxy and its dependencies | `depends_on` controls startup order, not readiness |
| `docker compose ps` | Confirm the proxy and other services are running | Look for `lab-proxy` |
| `docker compose exec proxy nginx -t` | Validate Nginx configuration syntax | Success messages for `nginx.conf` |
| `docker compose exec client curl -I http://server:8000` | Test direct backend HTTP HEAD response | Establish baseline |
| `docker compose exec client curl -I http://proxy:8080` | Test HTTP via Nginx reverse proxy | Expect 200 if backend available |
| `curl.exe -I http://localhost:8080` | Test host-to-proxy port mapping from Windows | Use `curl.exe` to avoid PowerShell alias ambiguity |
| `curl.exe http://localhost:8080` | Retrieve proxied response body | Python directory listing expected |
| `docker compose logs --tail 20 proxy` | View proxy access and error logs | Compare with server logs |
| `docker compose logs --tail 20 server` | View upstream Python HTTP server logs | Requests should be logged here too |
| `docker compose exec proxy nginx -s reload` | Reload validated Nginx configuration without recreating the container | Useful after changing mounted config; `nginx -t` first |
| `proxy_pass http://server:8000;` | Nginx: forward matching requests to the backend | In `nginx/default.conf` |
| `proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;` | Nginx: pass forward-chain information | Do not trust forwarded headers from untrusted sources without a trust boundary |
| `proxy_connect_timeout 5s;` | Nginx: set upstream connection timeout | In reverse-proxy location |
| `127.0.0.1:8080:8080` | Compose: publish container port 8080 to Windows loopback only | Avoid accidental exposure to the local network |

**Concepts:** A reverse proxy terminates the client HTTP connection and makes a separate upstream request. HTTP 502 generally indicates a bad upstream response or failure to connect; 504 can indicate an upstream timeout. `depends_on` does not ensure the backend is ready. Ordinary Nginx hostname resolution at configuration load can be affected by recreated Docker backend IPs; reload/restart after changes or implement dynamic resolution later.


## Step 27 — Nginx load balancing and multiple HTTP backends

| Command / directive | Purpose | Example |
|---|---|---|
| `upstream lab_backends { ... }` | Define named Nginx backend pool | `server backend-a:8000; server backend-b:8000;` |
| `proxy_pass http://lab_backends;` | Forward requests to the upstream group | Used in `nginx/default.conf` |
| `proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;` | Propagate client information through the proxy (only trustworthy with appropriate proxy trust rules) | Reverse-proxy request header |
| `add_header X-Upstream-Addr $upstream_addr always;` | Expose which upstream handled the request, for lab diagnostics | Only suitable for this local lab; avoid exposing internal infrastructure details publicly |
| `docker compose config` | Validate the resolved Compose configuration | Run before applying modifications |
| `docker compose up -d --build backend-a backend-b` | Build and start two backend containers | Services share `lab_net` |
| `docker compose up -d --force-recreate proxy` | Recreate Nginx to pick up new configuration and upstream names | Wait until backends are running |
| `docker compose exec proxy nginx -t` | Validate active Nginx configuration syntax | Expect successful output |
| `docker compose exec client curl -s http://proxy:8080/` | Observe which backend received an HTTP request | Body includes `backend-a` or `backend-b` |
| `1..8 | ForEach-Object { curl.exe -s http://localhost:8080/ }` | Make repeated proxied HTTP requests from PowerShell | Observe distribution across backend IDs |
| `docker compose logs --tail 20 proxy backend-a backend-b` | Compare proxy and application logs | Look for received requests on both backends |
| `docker compose exec client curl -I http://server:8000/` | Verify pre-existing Python server remains reachable | Step 25 verification dependency |
| `.\scripts\verify-lab.ps1` | Execute existing infrastructure verification suite | Existing four services and firewall should still pass |

**Concepts:** A reverse proxy creates a separate upstream TCP connection. An Nginx `upstream` block can contain multiple servers; without a balancing method, Nginx selects weighted round-robin. Backend containers do not need published host ports to be accessible on their shared Docker network. Because the simple upstream configuration resolves Docker service names at configuration load, recreating a backend with a new IP may require reloading/recreating Nginx.


## Step 28 — Backend health checks and failure handling

| Command / configuration | Purpose | Example / notes |
|---|---|---|
| `healthcheck:` (Compose) | Define repeatable container-level readiness check | `test: ["CMD", "curl", "--fail", "--silent", "--show-error", "http://localhost:8000/health"]` |
| `interval: 5s` | Period between checks | Docker Compose healthcheck setting |
| `timeout: 3s` | Maximum health-check duration | A slow response counts as failure |
| `retries: 3` | Number of consecutive failures before unhealthy | Health status does not itself restart a container |
| `start_period: 10s` | Initial startup grace period | Health failures during startup grace period do not immediately exhaust retries |
| `docker compose config` | Validate expanded YAML | Check that healthchecks exist on both backends |
| `docker compose up -d --force-recreate backend-a backend-b` | Apply healthcheck configuration | A recreated backend may have a new IP |
| `docker compose ps` | Display backend/container health status | Look for healthy on both backends |
| `docker inspect --format '{{.State.Health.Status}}' $(docker compose ps -q backend-a)` | Inspect detailed backend health status | PowerShell expression; may initially say starting |
| `max_fails=1 fail_timeout=10s` | Nginx passive upstream failure detection | `server backend-a:8000 max_fails=1 fail_timeout=10s;` |
| `proxy_next_upstream error timeout http_502 http_503 http_504;` | Retry selected failed proxied requests on another upstream | Treat non-idempotent operations carefully |
| `proxy_next_upstream_tries 2;` | Limit total attempts among upstream servers | Used with two backends |
| `docker compose exec proxy nginx -t` | Validate Nginx configuration | Run before reload |
| `docker compose exec proxy nginx -s reload` | Reload Nginx without recreating container | Nginx reloads upstream settings and DNS resolution |
| `1..8 \| ForEach-Object { curl.exe -s http://localhost:8080/ }` | Generate multiple requests through proxy | PowerShell loop; inspect backend IDs |
| `docker compose stop backend-b` | Simulate backend outage while preserving container | Does not remove container |
| `docker compose ps -a` | Inspect all services, including stopped containers | Verify backend-b stopped |
| `docker compose logs --tail 30 proxy` | Inspect upstream connection errors | Can show failure and retry evidence |
| `docker compose start backend-b` | Restore stopped backend | Allow health checks and Nginx fail timeout to recover |
| `.\scripts\verify-lab.ps1` | Recheck baseline lab behavior | Keep original firewall/server checks |

**Concepts:** Docker health checks and Nginx passive health checks are independent. Docker marks running applications healthy or unhealthy; open-source Nginx notices upstream failure through live request attempts, retries suitable requests, and temporarily avoids failed peers. Simple `depends_on` does not mean service readiness. Stopping and starting a backend normally preserves its IP, but recreating it can change the resolved address and require an Nginx reload.


## Step 29 — TLS certificates and HTTPS termination

| Command / directive | Purpose | Example / notes |
|---|---|---|
| `docker run --rm -v` | Run a disposable container with a bind-mounted directory | `docker run --rm -v "${PWD}/certs:/certs" alpine:3.21 sh -c '...'` (PowerShell) |
| `apk add --no-cache openssl` | Install OpenSSL inside temporary Alpine container | Do not change the main Ubuntu Dockerfile just for certificate generation |
| `openssl req -x509` | Create a self-signed X.509 certificate | Combine with `-newkey`, `-keyout`, `-out` |
| `-newkey rsa:2048` | Generate a new RSA private key | For local TLS demonstration |
| `-noenc` | Leave newly generated private key unencrypted | Appropriate only for disposable local lab key |
| `-sha256 -days 30` | SHA-256 signature digest and 30-day lifetime | Certificate must be replaced after expiration |
| `-subj /CN=localhost` | Set certificate subject | Name identity is checked using SAN |
| `-addext subjectAltName=DNS:localhost,IP:127.0.0.1` | Include localhost DNS name and loopback IP in certificate | Needed for hostname/IP matching when trust is configured |
| `openssl x509 -in ... -noout -text` | Inspect certificate fields | `openssl x509 -in /certs/localhost.crt -noout -subject -dates -ext subjectAltName` |
| `listen 8443 ssl;` | Enable Nginx HTTPS listener | In `nginx/default.conf` |
| `ssl_certificate` | Specify Nginx public certificate file | `/etc/nginx/certs/localhost.crt` |
| `ssl_certificate_key` | Specify corresponding Nginx private key | `/etc/nginx/certs/localhost.key` |
| `ssl_protocols TLSv1.2 TLSv1.3;` | Restrict TLS protocol versions | Modern protocol versions |
| `docker compose config` | Validate Compose file | Run before recreating proxy |
| `docker compose up -d --force-recreate proxy` | Apply updated bind mounts, ports and proxy config | Container recreates, other services remain |
| `docker compose exec proxy nginx -t` | Test Nginx configuration | Should report successful syntax test |
| `curl.exe -k -I https://localhost:8443/` | Test local HTTPS ignoring certificate-trust errors | `-k` is insecure and lab-only |
| `curl.exe -v -k https://localhost:8443/` | Display TLS handshake diagnostics and backend response | Look for TLS version and returned backend ID |
| `curl.exe -I https://localhost:8443/` | Test normal certificate verification | Expected to fail with untrusted self-signed certificate |
| `curl.exe --cacert certs/localhost.crt -I https://localhost:8443/` | Trust the specific lab certificate for one call | A safer local alternative to `-k` when curl supports it |
| `docker compose logs --tail 30 proxy` | Inspect HTTPS proxy access/errors | HTTP request details appear after TLS termination |

**Concepts:** TLS offers encrypted transport, integrity, and authenticated server identity when certificate verification succeeds. Our self-signed certificate is not trusted by default. Nginx terminates TLS and sends plain HTTP to the two backend containers, so this is not end-to-end TLS. Never commit private keys or install the lab certificate as a system-wide trusted root. Keep HTTP port 8080 for prior exercises.


## Step 30 — Docker DNS and dynamic service discovery

| Command or directive | Purpose | Notes / example |
|---|---|---|
| `docker compose exec proxy cat /etc/resolv.conf` | Inspect DNS servers configured inside the Nginx container | A user-defined Docker network typically supplies `nameserver 127.0.0.11`. |
| `docker compose exec client getent ahostsv4 backend-a` | Resolve Backend A's current IPv4 address using Linux name service lookup | Compare before and after container recreation. |
| `docker compose exec client getent ahostsv4 backend-b` | Resolve Backend B's service hostname | Docker Compose names are stable even if IPs change. |
| `docker compose exec proxy nginx -v` | Check the running Nginx version | Dynamic upstream `resolve` requires open-source Nginx 1.27.3+. |
| `zone lab_backends 64k;` | Allocate shared state for dynamic Nginx upstream | Place in the `upstream` block. |
| `resolver 127.0.0.11 valid=5s ipv6=off;` | Query Docker embedded DNS for upstream names at runtime | Five-second answer validity is a lab setting. |
| `resolver_timeout 3s;` | Limit DNS resolver wait time | Place in the `upstream` block. |
| `server backend-a:8000 resolve max_fails=1 fail_timeout=10s;` | Dynamically re-resolve an Nginx upstream peer | Same for Backend B. |
| `docker compose exec proxy nginx -t` | Validate Nginx syntax before reload | Does not activate new config. |
| `docker compose exec proxy nginx -s reload` | Apply the edited Nginx configuration | Do this once before the experiment, not after backend recreation. |
| `docker compose up -d --force-recreate backend-a` | Replace the Backend A container | May change its IP; no guarantee that IP differs. |
| `1..20 | ForEach-Object { curl.exe -k -fsS https://localhost:8443/ }` | Verify load balancing after recreation | `-k` skips cert validation only for disposable lab cert. |
| `docker compose logs --tail 40 proxy backend-a` | Diagnose upstream failures after replacement | Look for DNS lookup/connection failures. |

**Concepts:** DNS service discovery, stable service names versus changing IPs, Docker's resolver `127.0.0.11`, upstream address caching, Nginx runtime resolution (available in OSS since 1.27.3), reload vs runtime updates, short deployment interruption windows. A successful recreation with the same IP does not prove that IP-change handling works. Keep both HTTP 8080 and HTTPS 8443 server blocks from Step 29.


## Step 31 — Automated routing and Docker network discovery

| Command / expression | Purpose | Example |
|---|---|---|
| `docker compose ps -q client` | Get container ID for a Compose service | Used by `configure-routes.ps1` |
| `docker inspect <container-id>` | Inspect network attachments, IPs and running state | Script parses JSON with `ConvertFrom-Json` |
| `docker network inspect <network-id>` | Inspect network IPAM configuration and subnet | Script discovers both CIDR subnets automatically |
| `ConvertFrom-Json` | Parse Docker JSON into PowerShell objects | `$details = docker inspect ... \| ConvertFrom-Json` (conceptual pipeline) |
| `ip route replace SUBNET via GATEWAY` | Add or replace a static route; safe to rerun | `ip route replace 172.19.0.0/16 via 172.18.0.4` (example) |
| `ip route get IP` | Verify actual route selection | `ip route get 172.19.0.2` |
| `cat /proc/sys/net/ipv4/ip_forward` | Check IPv4 packet forwarding is enabled | Expected `1` on the router |
| `docker compose exec -T` | Execute noninteractive commands in a service | `docker compose exec -T client ip route` |
| `.\scripts\configure-routes.ps1` | Discover actual Docker networks, configure both cross-subnet routes and test ping | Run from project root in PowerShell |
| `$LASTEXITCODE` | Check native command exit status in PowerShell | Used to fail on Docker command errors |
| `-match` / `[regex]::Escape()` | Confirm a route points at the expected next-hop IP | Script checks output of `ip route get` |

**Concepts:** Docker subnets/IPs may change upon recreation. Discover using Docker network IDs, never assume `eth0` or hard-code addresses. Both forward and return routes must exist. `NET_ADMIN` capability is necessary inside client and isolated containers. Script is idempotent and leaves default routes unchanged; run it after `docker compose up -d` whenever you recreate lab services.


## Step 32 — One-command laboratory setup

| Command or construct | Purpose | Example |
|---|---|---|
| `powershell.exe -NoProfile -ExecutionPolicy Bypass -File` | Run a reviewed local PowerShell script from a child process; preserves parent setup flow | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\verify-lab.ps1` |
| `Join-Path` | Build paths without assuming a working directory | `Join-Path $PSScriptRoot '..'` |
| `$PSScriptRoot` | Directory containing the executing PowerShell script | `Join-Path $PSScriptRoot 'configure-routes.ps1'` |
| `Push-Location` / `Pop-Location` | Temporarily enter repository root and restore original location | `Push-Location $projectRoot` |
| `Test-Path -PathType Leaf` | Confirm a required configuration file exists | `Test-Path 'certs/localhost.key' -PathType Leaf` |
| `docker info --format '{{.ServerVersion}}'` | Confirm Docker daemon is accessible | Docker engine preflight check |
| `docker compose config -q` | Validate Compose configuration without printing it | YAML/config preflight |
| `docker compose up -d --build` | Build and start Compose services in detached mode | Full environment startup |
| `$LASTEXITCODE` | Read exit code from last external executable | `if ($LASTEXITCODE -ne 0) { throw 'Command failed' }` |
| `Start-Sleep -Seconds 3` | Wait between bounded health-check retries | Only retry verification, not configuration changes |
| `curl.exe -k -f -sS --max-time 10 -o NUL https://localhost:8443/` | Check local self-signed HTTPS endpoint without writing output to console | **Only** use `-k` for local test; avoid in production |
| `docker compose logs --tail 40` | Inspect recent service logs when setup fails | Diagnostics |

**Concepts:** A setup orchestrator runs preflight checks, starts dependencies, reapplies ephemeral network routes, and runs assertions. A successful start is not equivalent to a healthy application. The existing `verify-lab.ps1` has informational checks that will be strengthened in later steps. Self-signed TLS certificate files must be generated locally and excluded from Git. Avoid adding `--force-recreate` by default, since that needlessly changes container IPs.


## Step 33 — Infrastructure integration testing

| Command or expression | Purpose | Notes |
|---|---|---|
| `docker compose config -q` | Validate the Compose file without printing expanded config | Exit code 0 indicates syntax/config is valid. |
| `docker compose ps --status running --services` | List the running Compose service names | Useful for service assertions. |
| `docker compose exec -T proxy nginx -t` | Validate the live Nginx configuration | `-T` disables interactive TTY allocation. |
| `docker compose exec -T server nft list table inet lab_server` | Inspect the loaded server firewall | Check actual allow rules and default policy, not just existence. |
| `docker compose exec -T router cat /proc/sys/net/ipv4/ip_forward` | Verify IPv4 forwarding is enabled | Expect `1`. |
| `docker compose exec -T client ip -4 route get <IP>` | Determine selected IPv4 next hop | Compare `via` IP with router's real interface IP. |
| `docker inspect <container-id>` | Read the running container's network and health metadata | Parse JSON in PowerShell. |
| `ConvertFrom-Json` | Convert Docker JSON output to PowerShell objects | Use `.NetworkSettings.Networks` and `.State.Health.Status`. |
| `docker compose exec -T client getent ahostsv4 backend-a` | Check internal Docker service DNS | Query IPv4 service address. |
| `docker compose exec -T client curl -fsSI ...` | Test HTTP status from inside Docker network | `-f` fails on HTTP error status; `-sS` keeps failures visible; `-I` HEAD. |
| `curl.exe -k -fsS --max-time 8 https://localhost:8443/` | HTTPS smoke test through local self-signed TLS endpoint | `-k` disables certificate verification; use only for this local test. |
| `$LASTEXITCODE` | Read exit status from a native executable | Required for reliable PASS/FAIL assertions. |
| `-match`, `[regex]::Escape(...)` | Assert expected text while safely matching dynamic IPs | Avoid treating periods in an IP as regex wildcards. |
| `exit 1`, `exit 0` | Signal test failure/success to calling process or CI | Enables automated gates. |
| `.\scripts\test-infrastructure.ps1` | Run Step 33 read-only integration suite | Requires a provisioned lab and initialized routing. |

**Core lesson:** A robust infrastructure test validates intended behavior and configuration state. An open HTTP port alone does not prove both backends or the correct firewall and routes are working.


## Step 34 — GitHub Actions CI

| Command or syntax | Purpose | Example / notes |
|---|---|---|
| `.github/workflows/ci.yml` | Define CI workflow in source control | Triggers: `push`, `pull_request`, `workflow_dispatch` |
| `runs-on: ubuntu-latest` | Execute workflow on a GitHub-hosted Linux runner | Runner has Docker available; environment is distinct from Windows Docker Desktop |
| `permissions: contents: read` | Use a minimally privileged repository token | No write access required |
| `actions/checkout@v6` | Retrieve repository contents on CI runner | GitHub-maintained checkout action |
| `openssl req -x509 ...` | Generate short-lived, self-signed cert for CI | Certificate and key generated inside runner, never committed |
| `docker compose config --quiet` | Validate Docker Compose file structure | Exit status 0 means valid Compose configuration |
| `python3 -m py_compile services/backend.py` | Check Python module syntax | Does not test backend behavior |
| `docker compose up -d --build` | Build images and start services in CI | Requires generated TLS certificate files |
| `docker inspect --format '{{.State.Health.Status}}' <id>` | Inspect Docker application health check | Healthy vs starting vs unhealthy |
| `docker compose exec -T proxy nginx -t` | Validate running Nginx configuration | `-T` avoids a pseudo-TTY in automation |
| `docker compose exec -T server nft list table inet lab_server` | Check installed firewall table | Pipe output to `grep -q 'policy drop'` for CI assertion |
| `curl --fail --silent --show-error --insecure https://localhost:8443/` | HTTPS smoke test against disposable self-signed cert | `--insecure` only for this isolated local CI test, not production |
| `grep -q 'Response from backend-a'` | Verify responses include Backend A | Check B independently too |
| `if: failure()` | Run GitHub Actions job step when an earlier step failed | Collect logs for diagnosis |
| `if: always()` | Run cleanup even when earlier steps fail | `docker compose down --remove-orphans` |

**CI scope note:** This Step 34 workflow checks basic container startup, service health, firewall table, DNS, Nginx, HTTP, HTTPS, and both backends. It intentionally does not run the Windows-oriented PowerShell provisioning/integration scripts or assert cross-subnet static routing yet. Those require a separate portable CI workflow or additional automation in a later step.


## Step 35 — Portable routing automation and CI

| Command / construct | Purpose | Example |
|---|---|---|
| `python3 scripts/configure-routes.py` | Discover the live Docker subnet addresses, apply client/isolated routes, and verify ping | GitHub Actions Ubuntu runner |
| `py -3 scripts/configure-routes.py` | Invoke the same portable Python script on Windows (if Python Launcher installed) | PowerShell on Windows |
| `python3 -m py_compile scripts/configure-routes.py` | Check Python syntax without running the routing procedure | CI preflight validation |
| `docker compose ps -q SERVICE` | Return a container ID for a Compose service | `docker compose ps -q router` |
| `docker inspect CONTAINER_ID` | Read structured container metadata and network endpoints | Used by `subprocess` and `json.loads` |
| `docker network inspect NETWORK_ID` | Read network subnet and IPAM details | Discover real CIDR blocks |
| `docker compose exec -T SERVICE ...` | Execute a command non-interactively in a running service | `docker compose exec -T client ip -4 route` |
| `ip -4 route replace SUBNET via IP` | Add/update specific IPv4 route; rerunnable | `ip -4 route replace 172.19.0.0/16 via 172.18.0.4` |
| `ip -4 route get IP` | Inspect selected next hop for a destination | `ip -4 route get 172.19.0.2` |
| `ping -c 3 -W 2 IP` | Check inter-subnet ICMP reachability with bounded waits | Executed inside the client |
| `set -euo pipefail` | Stop CI Bash on errors, undefined variables and failed pipelines | In GitHub Actions run blocks |

**Concepts:** Portable Python orchestration, Docker JSON metadata discovery, idempotency, non-interactive Docker exec, CI parity, and explicitly verifying bidirectional next hops. The script changes only routes inside lab containers. Linux CI and Windows local use the same routine, but the existing PowerShell scripts remain usable. The experiment depends on the `NET_ADMIN` capability for both endpoints and IPv4 forwarding for the router.


## Step 36 — Prometheus and backend health metrics

| Command or expression | Purpose | Example / notes |
|---|---|---|
| `docker compose config -q` | Validate Compose configuration | Checks service YAML before startup |
| `docker compose up -d --build metrics-exporter prometheus` | Build exporter and start monitoring stack | Existing backend containers must also be available |
| `docker compose ps` | Check exporter and Prometheus are running | Includes new services |
| `docker compose exec -T client curl -fsS http://metrics-exporter:9100/metrics` | Fetch Prometheus text metrics from the exporter | Look for `lab_backend_up` and probe durations |
| `docker compose logs --tail 30 metrics-exporter prometheus` | Diagnose exporter or Prometheus startup | Prometheus config errors and request logs |
| `docker compose stop backend-b` | Simulate a failed health probe | Restore with `docker compose start backend-b` |
| `docker compose start backend-b` | Restore a stopped backend | Repeat the metric query after the next scrape |
| `lab_backend_up` (PromQL) | Show active probe health per backend | `1` means `/health` returned HTTP 200, `0` means it did not |
| `lab_backend_probe_duration_seconds` (PromQL) | Show duration of last HTTP health probe | Seconds, not actual application request latency |
| `up{job="lab-backends"}` (PromQL) | Determine whether Prometheus can scrape the exporter | Exporter scrape health, not backend app health |
| `docker compose down` | Stop the lab without deleting named volumes | Prometheus history survives if the named volume is retained; do **not** use `-v` if you want to keep it |

**Concepts:** Prometheus periodically **pulls** samples from exporter endpoints; a gauge can rise or fall. The exporter actively probes each backend's `/health` endpoint and exposes two series for each backend. Compare `up{job="lab-backends"}` (exporter scrape success) with `lab_backend_up` (backend probe success). Prometheus stores samples in its time-series database; the `prometheus_data` named volume persists across container recreation. We keep the Prometheus UI published only on `127.0.0.1:9090`.

## Step 37 — Backend request metrics and latency histograms

| Command / expression | What it does |
|---|---|
| `py -3 -m py_compile services/backend.py` | Check backend Python syntax on Windows (use `python` if launcher unavailable) |
| `docker compose up -d --force-recreate backend-a backend-b prometheus` | Restart instrumented Python services and reload new Prometheus scrape config. Existing bind-mounted code and config are read at startup. |
| `docker compose exec -T client curl -fsS http://backend-a:8000/metrics` | Check Backend A's own request counter and histogram text; similarly for `backend-b`. |
| `docker compose exec -T client curl -fsS http://backend-b:8000/metrics` | Check Backend B's own `/metrics` endpoint. |
| `docker compose exec -T proxy nginx -t` | Validate reverse-proxy config without changing it. |
| `1..30 \| ForEach-Object { curl.exe -ksS https://localhost:8443/ }` | Generate HTTPS requests that Nginx spreads over backends (PowerShell). |
| `curl.exe -ki https://localhost:8443/does-not-exist` | Generate an HTTP 404 response from a backend through Nginx; do not use `-f` when intentionally observing 404. |
| `curl.exe -ksSI https://localhost:8443/` | Generate a HEAD request to count separately by method. |
| `docker compose logs --tail 30 prometheus backend-a backend-b` | Check scrape errors and backend restarts. |
| `up{job="lab-applications"}` | Shows Prometheus scrape status for both backend metrics endpoints. |
| `lab_http_requests_total` | Request counter labeled by backend, method, canonical route and status code. |
| `sum by (backend) (rate(lab_http_requests_total{route="/"}[2m]))` | Approximate per-second request rate by backend across a two-minute window. |
| `sum by (status) (increase(lab_http_requests_total[5m]))` | Count increases by HTTP status code across a five-minute window (estimate). |
| `lab_http_request_duration_seconds_count` | Total instrumented requests observed by backend latency histogram. |
| `sum by (backend) (rate(lab_http_request_duration_seconds_sum[5m])) / sum by (backend) (rate(lab_http_request_duration_seconds_count[5m]))` | Approximate average backend request latency in seconds. |
| `histogram_quantile(0.95, sum by (backend, le) (rate(lab_http_request_duration_seconds_bucket[5m])))` | Estimate p95 backend request duration from classic histogram bucket rates. Requires sufficient observations and at least two scrapes. |

**Concepts:** Counters monotonically increase until process reset; `rate` accounts for counter resets and needs at least two samples. Histograms expose cumulative `_bucket{le="..."}` metrics, plus `_sum` and `_count`. The instrumented backend excludes `/metrics` requests to avoid counting the scrape itself. `/health` **is included** and can dominate low-volume lab metrics. Status and route labels use a small, fixed set of values (`/`, `/health`, `/other`), avoiding per-URL label cardinality explosion. Backend request duration excludes reverse-proxy and network latency; we will expand observability later. An empty time series immediately after deployment can simply mean Prometheus has not scraped the new target yet.

---

## Step 38 — Structured Nginx logs and request correlation

**Concepts:** Nginx `log_format ... escape=json`, access versus error logs, per-request IDs, upstream address/status/timing, application-vs-proxy latency, stdout/stderr, Docker Compose log selection, failure investigation.

```powershell
# Validate Nginx before reloading, then apply its configuration.
docker compose exec proxy nginx -t
docker compose exec proxy nginx -s reload

# Generate request and inspect returned request ID and upstream address.
curl.exe -k -i https://localhost:8443/
curl.exe -k -i https://localhost:8443/does-not-exist

# See JSON access entries (other startup/error lines may also appear).
docker compose logs --since 2m --no-log-prefix proxy

# View requests and backend error messages as they happen.
docker compose logs --follow --tail 20 proxy backend-a backend-b

# Sample a 404 and examine logs.
curl.exe -k -i https://localhost:8443/does-not-exist

# Verify original lab and routing tests still pass.
.\scripts\test-infrastructure.ps1
```

- `$request_id`: identifier generated by Nginx; `X-Request-ID` passes it to backends and returns it to clients. In this step only the proxy access log records the ID: forwarding it to Python does **not** automatically make Python's handler log the same ID.
- `$request_time`: end-to-end processing interval as measured by Nginx for this proxy request (not the complete client/network path).
- `$upstream_response_time`: time spent processing the upstream response; may be a comma-separated sequence after retries.
- `$upstream_status`: HTTP status code(s) produced by attempted upstreams; can differ from final `$status`.
- `$upstream_addr`: IP:port of the upstream(s), useful when one of multiple replicas is misbehaving.
- `escape=json`: ensures fields are safe to embed as JSON strings.
- In this lab, logs include path and remote IP but do not log authorization tokens, request bodies or secrets. Avoid sensitive data in query strings and configure retention/access controls before using a similar setup in production.
- Docker `logs --since` restricts the time window; `--no-log-prefix` omits service prefixes; `--follow` streams new entries.
