# Linux Networking Laboratory — Command Reference

Cumulative command inventory for Project C. Updated through Step 26 (Nginx reverse proxy). Continue updating after each step. Run PowerShell commands from the project root unless stated otherwise; Linux commands run inside a container unless noted.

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
