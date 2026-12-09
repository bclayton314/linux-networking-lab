# Linux Networking Laboratory — Comprehensive Concept Review

**Project C · Steps 1–20 · Version 1.0 · December 2026**  
**Suggested repository path:** `docs/concept-review.md`  
**Companion:** `docs/command-reference.md` (syntax, flags, and command examples)

> **Scope.** These are conceptual study notes for the lab as built through Step 20. They explain *what happens and why*, connect the exercises to cloud/platform work, identify common misconceptions, and provide active-recall prompts. The numbers below describe the lab at the end of Step 20, not an immutable network design. Docker may assign different IP addresses when containers are recreated.

## 0. The big picture

### What we built

Our laptop uses **Windows + Docker Desktop + a WSL 2 Linux environment** to run a group of Linux containers. We started with a client and Python HTTP server on one Docker bridge network; then added a separate network, an isolated host, and a Linux router with an interface on each network. We enabled IPv4 forwarding and installed static routes for bidirectional traffic, then captured packets and simulated a bad route.

**Recorded working addresses from Steps 19–20** (verify before reusing):

| Component | Interface / role | IPv4 address | Network |
|---|---|---|---|
| `client` | `eth0` | `172.18.0.3` | Network A, `172.18.0.0/16` (`lab_net`) |
| `server` | HTTP service on TCP `8000` | Varies | Network A (`lab_net`) |
| `router` | `eth1`, Network A side | `172.18.0.4` | Network A |
| `router` | `eth0`, Network B side | `172.19.0.3` | Network B, `172.19.0.0/16` (`isolated_net`) |
| `isolated` | `eth0` | `172.19.0.2` | Network B |

```text
Network A: 172.18.0.0/16                  Network B: 172.19.0.0/16

client 172.18.0.3 ---+                         +--- isolated 172.19.0.2
                     |                         |
server :8000 --------+-- router eth1    eth0 --+
                        172.18.0.4  172.19.0.3
                                  [IPv4 forward]

Client route to B:   172.19.0.0/16 via 172.18.0.4
Isolated route to A: 172.18.0.0/16 via 172.19.0.3
```

**What success established:** an ICMP ping from client to isolated achieved **0% packet loss**, with static routes directing traffic through our router. Packet inspection in Step 20 is the stronger test of which interfaces forwarded it. A successful ping alone doesn't demonstrate HTTP availability, security posture, or long-term reliability.

### Layered mental model

| Layer / concern | Question to ask | Lab evidence |
|---|---|---|
| Application | Does the service behave correctly? | `curl -I http://server:8000` |
| Transport | Is the right TCP/UDP port available? | `nc -vz server 8000`, `ss -ltn` |
| Network / routing | Can IP packets find the destination and return? | `ip route get`, `ping`, `traceroute` |
| Link / interface | Is an interface up and in the correct network? | `ip -brief addr`, `ip link show` |
| Names | Does the name resolve to an appropriate IP? | `getent hosts`, `dig` |
| Policy | Are packets permitted? | Docker bridge isolation; later explicit firewalls |

A troubleshooting principle: **isolate the failing layer before changing configuration.** DNS resolution is not the same as IP reachability; an open TCP port is not the same as a healthy HTTP application.

---

## Stage 1 — Environment and basic topology (Steps 1–5)

### Step 1: Why Docker Desktop, WSL 2, and virtualization matter

**Virtualization** lets one physical machine run isolated computing environments. On Windows, Docker Desktop's Linux-container backend typically runs a Linux kernel in a WSL 2–based environment. A **container** runs processes isolated by Linux kernel features; a **virtual machine** runs a guest operating-system environment with its own kernel. Containers are generally lighter but not equivalent to full VMs.

- **Docker CLI:** command-line client that requests actions from the Docker Engine.
- **Docker Engine / daemon:** manages images, containers, networks, and volumes.
- **Docker image:** read-only layers plus metadata used as a template to create containers.
- **Docker container:** running or stopped instance with a writable layer and isolation features.
- **WSL 2:** Linux-kernel environment used by Docker Desktop. Seeing `docker-desktop` running under WSL version 2 is normal; a separate Ubuntu WSL distro is optional for the initial lab.
- **`hello-world`:** verifies client-to-daemon communication, image pull, and container execution; it does *not* verify our full Compose application or routing setup.

**Don't confuse:** `Default Version: 2` in `wsl --status` is a default preference; a successful container run is stronger evidence that Docker is operational.

### Step 2: Reproducible project layout

Our repository includes `docker/Dockerfile`, `compose.yaml`, `scripts/`, `docs/`, and `exercises/`. **Infrastructure as code** means describing the environment in files that can be reviewed, versioned, and applied again. Even before Terraform, Compose and shell scripts introduce this practice.

**GitHub hygiene:** commit source, Dockerfiles, Compose YAML, scripts, architecture explanations, and sanitized example outputs. Do **not** commit `.env` secrets, private SSH keys, production credentials, or unreviewed packet captures. Use a `.gitignore` and make sure sensitive information never entered Git history.

### Step 3: Images, packages, and processes

Our Ubuntu image installed networking utilities such as `iproute2`, `iputils-ping`, `dnsutils`, `curl`, `tcpdump`, and `netcat-openbsd`. A **Dockerfile** describes how to build an image; each relevant instruction can create a cacheable build layer. Rebuilding an image is different from restarting an existing container: a restart doesn't incorporate newly built image content into that existing container.

The default `sleep infinity` process keeps lab containers alive for interactive experiments. The server instead starts `python3 -m http.server 8000 --bind 0.0.0.0` as its main application.

### Step 4: Compose services and bridge networks

**Docker Compose** defines a multi-container application declaratively. **Services** define desired container behavior; **networks** define which network(s) each service joins. **Bridge networking** provides a virtual network on a Linux host, with interfaces attached via virtual Ethernet (`veth`) devices. A bridge behaves conceptually like a virtual switch for devices on that bridge.

Our initial two services shared a user-defined network named `lab_net` in Compose. Compose commonly prefixes the actual Docker network name with the project name. The `server` service exposed TCP port 8000 to the Windows host by mapping `127.0.0.1:8000:8000`; the client could contact it directly on the Docker network via `server:8000` without using this published host port.

**Port publication vs internal service connectivity:** publishing a port provides a path from the host to the container. It is not required for two containers on the same user-defined bridge to communicate over the target container's listening port.

### Step 5: Three distinct connectivity checks

- `ping server` → ICMP echo exchange: useful evidence of IP reachability, provided ICMP is allowed.
- `nc -vz server 8000` → attempt a TCP connection: useful evidence that a service accepts connections on a particular port.
- `curl http://server:8000` → actual HTTP request: can inspect protocol status, headers, body, errors, and response time.

**Why not rely only on ping?** A host can reply to ICMP while its web server is down, and a firewall can block ICMP while HTTP works. `curl -I` sends an HTTP **HEAD** request for headers only. It verifies a narrower application-level behavior than downloading the full page; some applications do not support HEAD correctly.

---

## Stage 2 — Linux administration foundations (Steps 6–10)

### Step 6: Processes, PID 1, and resource information

A **process** is a running program instance with a PID, owner, parent relationship, open resources, and execution state. `ps aux` displays processes; `ps -ef --forest` shows hierarchy; `kill` sends a signal (typically SIGTERM by default). `sleep 300 &` starts a background job in the shell, not a Docker service.

**PID 1** deserves attention. Inside the client container, the `sleep infinity` main process is PID 1; inside the server, the Python HTTP server normally is PID 1. In a conventional full Linux installation, `systemd` commonly occupies PID 1 and manages services. A minimal container normally does not have a full system init system.

Process and resource views are affected by namespaces and cgroups:

- **PID namespace:** changes which PIDs the process can see.
- **Cgroups:** constrain/account for CPU, memory, and other resource usage.
- **`free`, `uptime`, `/proc/meminfo`:** may report Docker's Linux VM/kernel scope rather than straightforward container-limit values; do not assume every displayed number is the container's quota.
- **`df` / `/proc/mounts`:** useful for storage capacity and mounted filesystems.

In production: if an API stops responding, inspect whether its process exists, whether it is listening, and whether it is being killed for memory pressure before blaming the network.

### Step 7: Users, groups, permissions, least privilege

Linux users have numeric **UIDs**, and groups have **GIDs**. File access involves ownership, group membership, and permissions, with other mechanisms such as ACLs and mandatory access controls potentially applying.

Permissions are typically shown as three sets—**owner, group, others**—with bits **read (4)**, **write (2)**, and **execute (1)**. For regular files, execute means permission to run the file; for directories, execute means traversing/searching names within the directory.

| Mode | Owner | Group | Others | Common use |
|---|---|---|---|---|
| `600` | read/write | none | none | Private configuration or key-like file |
| `640` | read/write | read | none | Group-readable config |
| `644` | read/write | read | read | Non-sensitive text files |
| `755` | read/write/execute | read/execute | read/execute | Executables and traversable directories |

- `chmod` changes permission bits; `chown` changes ownership.
- `useradd -m` creates a user with a home directory.
- `su ... -c` tests an action from another account's security context.
- Container processes ran as `root` by default in our teaching image. This is convenient for the lab but **not a recommended production default**. Run production services with least privilege where practical.

**Important nuance:** file permissions can only be exercised if directory traversal permissions also permit reaching the file. A `Permission denied` error may originate from a parent directory, not the file itself.

### Step 8: The filesystem, mounts, OverlayFS, and persistence

Linux exposes a single tree rooted at `/`, with configuration in `/etc`, variable application data in `/var`, home directories in `/home`, devices under `/dev`, and virtual kernel/process views under `/proc` and `/sys`. These paths describe conventions, not absolute guarantees for every distribution or container image.

- A **mount** makes a filesystem available at a directory path.
- An **inode** represents filesystem metadata for an object. A filesystem may have free bytes but run out of available inodes (often due to many small files).
- **OverlayFS / overlay2** can expose a merged filesystem assembled from image layers plus a writable container layer.
- **Restart vs recreate:** `docker compose restart` preserves the same container and writable layer. `docker compose down` removes containers; subsequent `up` makes new containers, so ad hoc files created inside the old container are lost unless saved elsewhere.
- **Bind mounts and volumes:** persist or share data independently of a particular container's writable layer.

Think of the **image** as a reusable template and the container's writable layer as temporary edits to one instance. Commit essential behavior as files in the repository, not as undocumented interactive container mutations.

### Step 9: Services, sockets, and logs

A **service** is a program that provides functionality to other programs/users. A server process may listen on a **socket**, identified by protocol, address, and port. `ss -tuln` shows listening sockets. Our HTTP server binds `0.0.0.0:8000`, meaning all IPv4 interfaces available to its network namespace, not an automatic guarantee that every external system can reach it.

Docker commonly captures a container's process **stdout/stderr** as container logs (`docker compose logs server`). Traditional full Linux machines often use `systemd`, `systemctl`, and `journalctl`; our minimalist lab containers did not run `systemd`, so those commands weren't demonstrated there.

**Useful distinction:** process running ≠ socket listening ≠ service functioning ≠ client authorized to reach it.

### Step 10: Automation and diagnostics scripts

Our `scripts/system_diagnostics.sh` gathers hostname, identity, kernel/OS information, processes, memory, storage, addresses, routes, and listening sockets. It is the first reusable operational tool in the repository.

Bash scripting principles introduced:

- `#!/usr/bin/env bash` selects Bash through the environment.
- `set -euo pipefail` aims to catch common errors: exit on many failing commands (`-e`), reject unset variables (`-u`), and return pipeline failure when any component fails (`pipefail`). These options are useful but have context-dependent behavior; they do not replace thoughtful error handling.
- A diagnostic script should be **read-only by default**, predictable, and safe to share after redacting secrets.
- A script copied into a live container with `docker compose cp` is not automatically persistent across recreation. Later use bind mounts, image COPY instructions, or reproducible startup tooling.

---

## Stage 3 — TCP/IP and network diagnostics (Steps 11–15)

### Step 11: Interfaces, IPv4 addresses, subnet masks, and CIDR

An IP address identifies a network interface in an IP network context. **CIDR** notation, e.g. `172.18.0.3/16`, means the first 16 bits form the network prefix. Its network is `172.18.0.0/16` (mask `255.255.0.0`). The address `127.0.0.1` is loopback: within a container, it means **that container's** network namespace, not the host or another container.

| Prefix | Total IPv4 addresses | Subnet mask | Notes |
|---|---:|---|---|
| `/16` | 65,536 | `255.255.0.0` | Two octets of network prefix |
| `/24` | 256 | `255.255.255.0` | Common teaching subnet |
| `/28` | 16 | `255.255.255.240` | Small subnet |
| `/32` | 1 | `255.255.255.255` | Single-address route |

Total addresses are **not always equal to usable hosts**. Traditional IPv4 subnets commonly reserve network/broadcast addresses; AWS VPC subnets have additional reservations. Modern point-to-point designs can use different conventions.

`ip link` describes interface state; `ip addr` displays assigned addresses. A virtual bridge and veth devices underpin Docker's container network connectivity. Each container may see its own `eth0` even though many containers share the same physical computer.

### Step 12: Routing tables and longest-prefix match

The Linux routing table tells the kernel where to send IP packets. A **connected route** reaches a local subnet over an interface; a **default route** catches destinations not covered by a more specific route. A **next hop** is the router address to which the packet should be sent. The router is generally on a network directly reachable by the sending device.

```text
default via 172.18.0.1 dev eth0
172.18.0.0/16 dev eth0 proto kernel scope link src 172.18.0.3
```

Here, a destination in `172.18.0.0/16` is directly connected; a destination outside that subnet uses the default gateway **unless** a more specific route is present.

**Longest-prefix match:** if a `/16` route and a default `/0` route both match a destination, the `/16` route wins. A specific static route to `172.19.0.0/16` can therefore override the default route just for Network B.

`ip route get DESTINATION` asks which route Linux would select; **it does not send a packet**. `traceroute` sends probe packets with constrained TTL/hop limits to infer intermediate routers; firewalls and other network behavior can make its results incomplete.

### Step 13: DNS and service discovery

**DNS** maps names to records such as IPv4 A and IPv6 AAAA records. On user-defined Docker networks, containers can usually resolve peer services by Compose service name. The embedded Docker DNS server commonly appears as `127.0.0.11` in `/etc/resolv.conf`.

- `getent hosts server` uses the configured system name-service resolution mechanisms (which may include non-DNS sources).
- `dig server` explicitly queries DNS and provides DNS-level detail.
- `dig +short server` gives a compact answer.
- A nonexistent Docker service name may fail to resolve even if another network path might exist to that container's IP.

**Two separate questions:** “Can I resolve this hostname?” and “Can I reach the resulting IP?” Name resolution failures often look like app outages but are not necessarily routing failures.

### Step 14: TCP, UDP, port numbers, and HTTP

A **port** identifies a transport endpoint within an IP host/network namespace. TCP and UDP both use ports, but have different guarantees.

| TCP | UDP |
|---|---|
| Connection-oriented byte stream | Connectionless datagrams |
| Sequence numbers, ACKs, retransmissions, flow/congestion control | No built-in ordered/reliable delivery guarantees |
| Typical uses: SSH, many HTTP deployments, databases | Typical uses: DNS queries, media, QUIC/HTTP/3 |

**TCP three-way handshake:** client sends **SYN**, server replies **SYN-ACK**, client replies **ACK**. This establishes a TCP connection, not proof that the HTTP application will send a useful response afterward.

`nc -vz -w 2 server 8000` tests TCP establishment without an HTTP request; `curl -v http://server:8000/` exercises HTTP. `curl -I` sends **HEAD** and requests response headers. A failed TCP connection can result from no listener, filtering, path failure, or other issues; diagnostics should distinguish refusal from timeout when possible.

In our UDP exercise, one `nc -u -l 9999` process listened while another sent a datagram. The display of a message on the receiver proves delivery for **that** datagram. It does not create a reliability guarantee for UDP generally.

### Step 15: Packet capture, traffic observation, and the OSI mindset

`tcpdump` observes packets at an interface and can apply filters such as `'tcp port 8000 or icmp'`. Packet captures can reveal request/response paths, TCP handshake behavior, retransmissions, and whether requests arrive where expected. `tcpdump -w` saves a `.pcap` for later inspection; `tcpdump -r` reads it.

**Useful flag meanings:** `-i eth0` selects an interface; `-i any` captures on available interfaces; `-n` disables hostname resolution; `-nn` disables hostname and service-name resolution; `-c` limits packet count; `-w` writes a capture.

**Capture safely:** packets can contain authentication tokens, HTTP request bodies, DNS queries, or sensitive application metadata. Avoid publishing raw traces unless reviewed and sanitized.

**Practical test ladder:**

1. **Name** — Can the destination hostname resolve? (`getent`, `dig`)
2. **Route** — Which next hop/interface will Linux select? (`ip route get`)
3. **Reachability** — Do allowed ICMP probes return? (`ping`)
4. **Transport** — Can TCP connect to the intended port? (`nc`)
5. **Application** — Does the protocol behave correctly? (`curl`)
6. **Evidence** — Where do packets actually enter/leave? (`tcpdump`)

The ladder is a useful heuristic, not a mandatory sequence. Some services deliberately block ping; DNS may be irrelevant if the application uses an IP directly.

---

## Stage 4 — Network segmentation, Linux router, and static routes (Steps 16–20)

### Step 16: Multiple networks and isolation

We added `isolated_net` containing an `isolated` container, while `client` and `server` remained on `lab_net`. Each is a Docker **user-defined bridge network**. A container attached only to one network is not automatically a peer of a container on the other network.

The initial test `getent hosts isolated` from `client` failed: Docker's service-name discovery is network-scoped. **Don't overinterpret:** failing to resolve a name is evidence about **DNS visibility**, not an exhaustive test of IP-level isolation. Network reachability depends on bridge connections, Linux forwarding, host-level Docker firewall rules, and any deliberately configured router.

**Why segmentation matters:** teams use it to limit blast radius, separate trust zones, impose policies, and reason clearly about traffic. It does not by itself substitute for access control.

### Step 17: Dual-homed hosts vs functioning routers

Our `router` service joined both `lab_net` and `isolated_net`. It had two network interfaces (`eth1` and `eth0` in our recorded topology), and could reach peers on either connected network. That's a **dual-homed host**—a machine with interfaces on more than one network.

Being dual-homed **does not automatically make it a working transit router**. To move traffic *between other hosts* on those networks, we need:

1. IP forwarding enabled on the router;
2. routes on the sending and receiving hosts (or other routing design);
3. policies permitting forwarded packets;
4. a working return path.

**Cloud analogy:** a machine with two network interfaces is not automatically a replacement for an AWS route table, transit gateway, NAT gateway, or virtual private gateway. You must configure the intended forwarding and security behavior.

### Step 18: IP forwarding, sysctls, and capabilities

The Linux kernel parameter **`net.ipv4.ip_forward`** controls whether the network namespace forwards IPv4 packets between interfaces: `0` disables, `1` enables. We configured the router's Compose service with:

```yaml
cap_add:
  - NET_ADMIN
sysctls:
  net.ipv4.ip_forward: "1"
```

- **Sysctl** exposes adjustable kernel parameters. Linux network namespaces can have namespaced networking settings; Docker supports certain namespaced sysctls in Compose.
- **`NET_ADMIN`** is a Linux capability granting networking administration operations, e.g., adding routes. It is powerful and should only be granted where needed.
- **Not the same as host forwarding:** enabling a setting inside a container's network namespace does not grant control over every Docker Desktop host networking path or security rule.

**Verification:** `sysctl net.ipv4.ip_forward` should show `1` in the router. `ip -4 route` should show both connected subnets. This still does not prove that a packet successfully traverses the router.

### Step 19: Bidirectional static routes and return paths

**Our successful forwarding setup:**

Client (`172.18.0.3`) needs a route to Network B through the router's Network A address (`172.18.0.4`):

```bash
ip route replace 172.19.0.0/16 via 172.18.0.4
```

Isolated (`172.19.0.2`) needs a route back to Network A through the router's Network B address (`172.19.0.3`):

```bash
ip route replace 172.18.0.0/16 via 172.19.0.3
```

The **next hop must be reachable from the interface/subnet where that host originates traffic**. The client cannot use the router's Network B address as its directly connected next hop under this straightforward configuration.

Why `replace` instead of `add`? `replace` inserts the route if absent or updates it if present, reducing errors when rerunning a lab instruction. The `/16` routes are more specific than `/0` default routes. They send only traffic bound for the other lab subnet to our router; other destinations keep their normal default path.

**Return path:** a successfully forwarded echo request cannot produce a successful `ping` if the reply has no working route back. Asymmetric routing is a common real-world failure mode, especially if security devices enforce connection state.

**Persistence caveat:** routes added with `ip route replace` inside live containers are runtime state. Recreating the containers removes them unless an entrypoint or another automation mechanism reapplies them. This is one reason the later automation stage matters.

### Step 20: Observing a real forwarding path and inducing an outage

With routes installed and forwarding enabled, we used the router to observe ICMP packets traveling between networks:

```bash
tcpdump -ni any 'icmp and host 172.19.0.2'
```

We expect incoming echo requests on the Network A interface and outgoing requests on the Network B interface, followed by the reverse pattern for replies. With `-i any`, **a forwarded packet may appear twice**—once per observed interface. This isn't necessarily duplicate network traffic. Seeing both directions is concrete evidence of the packet path.

We then intentionally installed an **unreachable route** on the client:

```bash
ip route replace unreachable 172.19.0.0/16
```

Now a lookup or ping to the isolated address fails **locally**: Linux is instructed to reject that destination before the packet can be forwarded. In contrast, if packets reached the router and vanished downstream, packet captures would show a different failure location.

**Restore immediately:**

```bash
ip route replace 172.19.0.0/16 via 172.18.0.4
```

Then recheck `ip route get` and `ping`. This controlled fault follows the engineering loop **baseline → inject failure → observe → isolate cause → restore → verify**. Record any unexpected results rather than making random configuration changes.

---

## 5. Cross-cutting concepts that tie the lab together

### Network namespaces, containers, and interfaces

A Linux **network namespace** owns a view of interfaces, addresses, routes, sockets, and relevant networking settings. A container attached to one Docker bridge sees its own `eth0`, loopback, routes, and listening processes. Two different containers can both use `127.0.0.1` without referencing each other; loopback is local to the namespace.

A **veth pair** acts like a virtual cable between two network devices/namespaces. Docker networking can connect one end to a container and the other end to a bridge on the Linux host. Understanding this helps explain how a single laptop can emulate multiple separately addressed hosts.

### Default gateway vs router vs DNS server

- **Default gateway:** next-hop IP used when no more-specific route matches.
- **Router:** device/process that forwards IP traffic between networks.
- **DNS resolver:** service that answers/forwards name lookups.

These roles may coexist on infrastructure but are not interchangeable. A correct DNS record cannot repair a bad route; a correct route does not make an HTTP service start listening.

### Container address vs published host port

`server:8000` from the client uses service discovery and container networking. `localhost:8000` from Windows uses the host port published in Compose and Docker Desktop's host-side forwarding. `localhost:8000` *inside the client container* would target the **client**, where no HTTP server is listening. This distinction is central to Docker/Kubernetes troubleshooting.

### Reliability, observability, and security

- **Reliability:** can a service complete its intended behavior consistently? One successful ping is only a small sample.
- **Observability:** logs, metrics, and traces/packet captures expose what a system is doing internally.
- **Security:** network reachability and permission are separate concerns. Just because a packet can arrive doesn't mean it should be allowed; use least privilege and explicit firewall policies.
- **Reproducibility:** version-controlled configuration and tests make an environment demonstrable to a reviewer. A manually repaired container that cannot be recreated is a weaker portfolio artifact.

### Docker Desktop vs ordinary Linux hosts

Linux containers under Docker Desktop share a Linux kernel managed by Docker Desktop/WSL 2. Some host-side network behavior, interface names, routing defaults, and available permissions differ from bare-metal Ubuntu, a traditional VM, or AWS EC2. The core concepts (addresses, routes, packet forwarding, TCP/UDP) transfer, but specific plumbing may not.

---

## 6. Practical troubleshooting playbooks

### A. "I can ping the server but `curl` fails"

1. Verify the exact URL, scheme, and port (`http://server:8000`, not `localhost:8000` inside client).
2. Check the server process: `ps aux`.
3. Check its listening socket: `ss -ltn`—does it bind to the correct IP/port?
4. Test the port from client: `nc -vz -w 2 server 8000`.
5. Inspect application response/errors: `curl -v http://server:8000/` and `docker compose logs server`.
6. If the TCP path seems blocked, check routes and packet capture rather than assuming the server process is defective.

**Likely diagnoses:** process stopped, wrong port, wrong bind address, HTTP error, packet filtering, or name/IP mismatch.

### B. "The hostname doesn't resolve"

1. Compare `getent hosts server` with `dig server`.
2. Inspect `/etc/resolv.conf`.
3. Confirm both services are on the intended Compose network.
4. Check that the hostname matches the Compose service name.
5. If needed, test by known current IP separately to distinguish DNS failure from IP connectivity (remember that using a literal IP can bypass virtual-host/SNI behavior in real HTTP/TLS apps).

### C. "My client can't reach a different subnet"

1. Confirm actual addresses/subnets on all devices (`ip -4 -brief addr`).
2. Confirm the client has a specific route to the destination via its local router IP (`ip route get DEST`).
3. Confirm router IPv4 forwarding (`sysctl net.ipv4.ip_forward`).
4. Verify the router sees both connected networks (`ip -4 route`).
5. Confirm a **return route** from the destination (`ip route get CLIENT_IP`).
6. Capture packets on the router's interfaces (`tcpdump`) to localize the stop.
7. Investigate Docker/host firewall policy only if route and forwarding evidence justify it.

### D. "Everything worked yesterday, but not after `docker compose down`"

First determine whether the container was **restarted** or **recreated**. Interactive files, accounts, and routes live in writable container state unless persisted separately; recreated containers discard it. Also Docker can reassign addresses. Re-run `ip` inspections and apply routes with current values. The long-term solution is to automate configuration and avoid relying on fixed, undocumented addresses.

### E. "The route says unreachable"

Check `ip route get DEST`. A locally configured `unreachable` route deliberately rejects matching traffic. Restore the correct static route; recheck routing before diagnosing routers or application services. Do not confuse local route rejection with ICMP host-unreachable messages received from other network devices.

---

## 7. Interview-ready explanations and answers

**1. What happens when a container calls `curl http://server:8000`?**  
It resolves `server` using its configured name service (typically Docker embedded DNS on our user-defined network), chooses a route/interface to the returned IP, establishes TCP to port 8000, sends an HTTP request, and reads a response. Each stage can fail separately.

**2. Why isn't ping sufficient to prove a service works?**  
Ping uses ICMP rather than TCP/HTTP. ICMP may succeed when the app is down, and ICMP can be blocked while the app still works.

**3. What does `172.18.0.3/16` signify?**  
The interface's address is `172.18.0.3`; the first 16 bits identify the prefix `172.18.0.0/16` with mask `255.255.0.0`.

**4. What is the role of the default route?**  
It handles destinations without a more-specific matching route. Specific routes to the other lab subnet take precedence over the default route.

**5. Why do we need routes in both directions?**  
A sender's request must reach the destination, and the destination's reply must find a way back. Missing return routes can make one-way packet delivery look like total failure.

**6. Is a container with two NICs automatically a router?**  
No. It can communicate directly with both connected networks, but transit forwarding also requires forwarding enabled, suitable routes, and permitting policies.

**7. What does `net.ipv4.ip_forward=1` mean?**  
It permits IPv4 forwarding in that Linux network namespace. It does not guarantee every cross-network flow is routed or accepted.

**8. Why might a packet appear twice in a router `tcpdump -i any` capture?**  
Because the same forwarded packet is observed on ingress and egress interfaces. That is separate from a retransmission or duplicate emission on the network.

**9. What is the difference between Docker image data and writable container data?**  
Image layers supply a reusable template; a container has a writable layer for instance-specific changes. Removing/recreating the container loses unpersisted edits.

**10. What's the difference between `chmod 600` and `chown`?**  
`chmod 600` makes the owner the only principal with read/write bits; `chown` changes who the owner is. Directory permissions and other access controls can still matter.

**11. What's the difference between `dig` and `getent hosts`?**  
`dig` interrogates DNS; `getent` consults the system's configured name-service mechanisms. Differences can reveal local name overrides or resolution behavior.

**12. How would you distinguish DNS failure, routing failure, and app failure?**  
Check resolution (`getent`/`dig`), routing (`ip route get`), transport (`nc`), HTTP (`curl`), and packet evidence (`tcpdump`), comparing where the first discrepancy appears.

**13. What was the main result of Step 19?**  
We created more-specific static routes on client and isolated via the router's IP on each host's local subnet. With forwarding enabled, ping returned 0% packet loss.

**14. What was the main result of Step 20?**  
We traced packet forwarding, replaced a working route with an explicit unreachable route, observed the failure, restored the original route, and verified connectivity.

**15. What makes this lab relevant to AWS/Kubernetes?**  
The concepts—interfaces, address spaces, names, routes, gateways, service ports, policies, and observability—underlie cloud networking. AWS and Kubernetes have provider-specific implementations; the principles are the transferable part.

---

## 8. Active-recall questions (answer without running commands)

1. Explain the difference between a container, an image, and a VM.
2. What exactly did `hello-world` prove, and what did it *not* prove?
3. Why does `localhost` inside the client not reach the server's HTTP listener?
4. Why can `curl -I` succeed when `ping` fails?
5. Explain PID 1 in our client and server containers.
6. What does `chmod 640` permit, and who might still be blocked by directory permissions?
7. Why does `docker compose down` remove interactive changes?
8. What do `172.18.0.0/16` and `172.19.0.0/16` represent?
9. Why does a static `/16` route override a default `/0` route?
10. What is the distinction between Docker's embedded DNS and Linux routing?
11. In a TCP three-way handshake, what does each packet establish?
12. Which command tests TCP reachability without testing HTTP semantics?
13. Why can a successful port connection still lead to an HTTP 500 response?
14. Why is a dual-homed Linux container not automatically an effective transit router?
15. What Linux kernel setting did we enable, and why?
16. Why is the router's next-hop IP different for the client and isolated hosts?
17. How would you detect an absent return route?
18. Why might a packet appear once on ingress and once on egress in `tcpdump`?
19. How does an explicit `unreachable` route differ from an open port being closed?
20. How would you make Steps 18–20 fully reproducible after destroying/recreating the containers?

**Study method:** For each question, answer aloud in 30–90 seconds, then locate the relevant section and compare your explanation. Turn missed questions into Anki cards with a *single precise answer* per card.

---

## 9. Suggested flashcard deck structure

| Deck | Card focus | Example front | Core answer |
|---|---|---|---|
| Linux Fundamentals | Process, identity, filesystems, lifecycle | What is PID 1 inside a container? | First process in the container PID namespace; often the container's main application |
| Networking Concepts | CIDR, routes, DNS, TCP/UDP | Why does a `/16` route beat a `/0` route? | Longest-prefix match |
| Commands | Exact tool syntax and flags | What does `ip route get 172.19.0.2` show? | The kernel's selected route; it doesn't send a packet |
| Troubleshooting Scenarios | Evidence-based diagnosis | Ping works, but HTTP fails. What next? | Check TCP port, listening socket, HTTP response, and logs |
| Cloud/Platform Transfer | Relate Linux lab to production | What is the lab equivalent of an AWS subnet route? | A route to a destination prefix via an appropriate next hop; implementations differ |

Prefer short, atomic flashcards for spaced repetition; keep multi-step explanations as study notes or scenario prompts rather than giant cards.

---

## 10. Learning progress and next milestones

**What we've covered (Steps 1–20):** Docker Desktop/WSL 2 setup; containers and Compose; processes and Linux resource inspection; users and permissions; filesystem persistence; HTTP service and logs; diagnostics automation; IPv4 CIDR addressing; routes and gateways; DNS; TCP/UDP; packet capture; multiple bridges; dual-homed router; IP forwarding; bidirectional static routes; troubleshooting and controlled failure.

**Still ahead:** Linux firewall rules and security (Steps 21–25), reverse proxies/load balancing (26–30), persistent configuration and automation (31–35), monitoring/observability (36–40), controlled faults and recovery (41–45), and portfolio polish (46–50). These are plans, not completed capabilities.

**Recommended next repository additions:** `docs/architecture.md` with verified current diagram, `docs/incident-notes/` with failure/repair evidence, and later tests/scripts that automatically restore routes after recreation. Consider attaching sanitized output of successful connectivity tests to your README.

### Rapid review summary

1. **Name → route → transport → application**: each layer answers a different question.
2. **Container localhost is local to that container**; host port publication is a separate path.
3. **Routes are directional**; the reply needs a valid route too.
4. **Forwarding + routes + permissions** together create a usable router.
5. **Packet capture beats guessing** when you need to know where packets actually went.
6. **Reproducibility beats one-off success** when presenting an engineering portfolio project.

*End of Steps 1–20 concept review.*
