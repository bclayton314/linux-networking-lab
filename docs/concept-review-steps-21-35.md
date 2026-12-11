# Linux Networking Laboratory — Concept Review (Steps 21–35)

**Focus:** Linux firewalling, application networking, resilience, TLS, service discovery, infrastructure automation, and CI.

## 1. Packet filtering and the Linux networking stack (Steps 21–24)

### Netfilter vs. nftables

**Netfilter** is the Linux kernel packet-processing framework; **nftables** is a userspace rule language and tool (`nft`) for programming packet filtering, connection tracking, and related behaviors. A firewall rule can match source or destination IPs, ports, interfaces, or connection state, then accept, drop, reject, count, or log matching packets.

- **Table:** organizational container for chains, such as `table inet lab_server`.
- **Base chain:** linked to a hook such as `input`, `forward`, or `output` with a priority and default policy.
- **Input hook:** handles packets destined for the current host/container.
- **Forward hook:** handles packets being routed through the host/container.
- **Output hook:** handles locally generated packets.
- **Default-deny policy:** unmatched packets are dropped, provided no other base-chain behavior overrides expected traffic handling.

An `accept` in one base chain is not a guarantee that another chain won't drop traffic later. Firewalls require considering the full active ruleset, not just a single table.

### Stateless vs. stateful packet filtering

Stateless filtering makes decisions from each packet's own fields. Stateful filtering also examines tracked flow state. Netfilter conntrack includes `new`, `established`, `related`, and `invalid`. `ct state established,related accept` allows traffic connected to already recognized flows, while `tcp dport 8000 accept` permits new traffic to an intended service. These tracking states aren't the same as TCP's own connection-state machine.

### Logging and diagnosing drops

A firewall rule's `counter` reports matching packets and bytes; `log` sends records toward kernel logging facilities, which may not be directly visible inside minimal Docker Desktop containers. `tcpdump` can confirm that SYN packets reach the server interface, while `nft list table ...` can show the matching drop counter increasing. A timed-out `curl` request alongside a working `ping` suggests that ICMP is permitted while the TCP path may be blocked; it does not by itself prove where the block is.

### Reproducible firewall policies

Storing `firewall/server.nft` in Git lets Docker mount and load a consistent policy using `nft -f`. Validate syntax using `nft -c -f FILE` and use LF line endings in Linux configuration files. Do not run `flush ruleset` indiscriminately: it can erase unrelated firewall rules.

**Recall:** What is the difference between an `input` chain and a `forward` chain? Why would HTTP fail while ping still succeeds? How can counters and packet capture distinguish firewall drops from DNS errors?

## 2. Infrastructure verification and automation (Steps 25, 31–33, 35)

### Smoke tests vs. integration tests

Smoke tests ask whether key features are operational: containers running, HTTP success, DNS name resolves. Integration tests assert stronger invariants: the router's selected next hop is the actual attached router IP, default-drop policy exists, health probes are healthy, and both backends serve real requests.

A test should verify behavior rather than only the existence of a command or a name. An unreachable TCP port does not prove a firewall is blocking it unless a listener exists or firewall counters show the drop.

### Exit status and output streams

A process may write diagnostics to **stderr** while exiting successfully (`nginx -t` is an example). A robust wrapper must inspect exit status, not merely treat stderr output as failure. In Windows PowerShell 5.1, redirecting native stderr into stdout under `$ErrorActionPreference = 'Stop'` can cause unwanted error termination; testing actual `$LASTEXITCODE` matters.

### Idempotent route configuration

`ip route replace DESTINATION via NEXT_HOP` adds a route if absent or updates it if already present. Discover the current Docker network IDs, CIDR blocks, and router endpoints instead of hard-coding container IPs. Test both outbound and return route decisions; connectivity is bidirectional.

Step 35 introduces a cross-platform Python implementation (`scripts/configure-routes.py`) that discovers Docker metadata and runs `docker compose exec -T` commands. Only the lab containers' routing tables are modified.

### One-command setup

`setup-lab.ps1` orchestrates preflight checks, Docker Compose startup, route configuration, and verification. Configuration files in the repo are the durable source of truth; manually entered commands inside a container generally disappear after recreation.

**Recall:** What is idempotency? Why must a route test validate the exact next-hop address rather than simply searching for the word `via`? Why do we check process exit codes separately from stderr?

## 3. Reverse proxies and load balancing (Steps 26–28)

A **reverse proxy** accepts a client's connection, then opens a separate connection to a backend application. The client can use a single stable endpoint even when multiple backends exist behind it. Nginx's `proxy_pass` forwards HTTP requests, while forwarded headers can help preserve client/protocol information—but untrusted inbound headers must not be automatically trusted.

### Load balancing

An Nginx `upstream` block declares multiple backends. Default weighted round-robin distribution can spread requests across them. A successful response from the proxy proves only that some backend succeeded. An `X-Backend-ID` response header or backend-specific response body enables tests to verify that both backend instances participate.

### Health and failure detection

- **Docker health check:** probe of the process/application, e.g. `curl http://localhost:8000/health`. `unhealthy` does not automatically restart a container.
- **Nginx passive failure checks:** infer backend failures from requests that time out or fail; `max_fails` and `fail_timeout` influence temporary exclusion.
- **Retry:** `proxy_next_upstream` may send eligible failed requests to another server. Retries for non-idempotent application operations require special care.

A two-backend architecture can survive a backend outage, but the single Nginx proxy itself remains a single point of failure.

**Recall:** How does a reverse proxy differ from a forward proxy? Why aren't Docker health checks an automatic Nginx health feed? What is the risk of retrying a POST request?

## 4. HTTPS, TLS, and trust (Step 29)

TLS provides confidentiality and integrity for the connection and, with proper certificate validation, authenticates the server. In our lab, the browser/client speaks HTTPS to Nginx; Nginx decrypts and speaks HTTP to the internal backend. This is **TLS termination**, not end-to-end encryption.

A self-signed certificate may support encryption but is not inherently trusted. `curl -k` skips verification and should be used only for controlled tests; `curl --cacert FILE` is more appropriate when explicitly trusting the specific local CA/certificate. The private key must not be committed to Git.

`ssl_certificate` and `ssl_certificate_key` identify Nginx credentials; `ssl_protocols TLSv1.2 TLSv1.3` sets accepted protocol versions. A certificate's Subject Alternative Name must match the name clients connect to.

**Recall:** What are TLS termination and end-to-end TLS? Why is an encrypted connection with `-k` not evidence of authentic server identity? Which file must remain secret, `.crt` or `.key`?

## 5. Docker DNS and dynamic service discovery (Step 30)

On Docker user-defined networks, service names are discoverable through Docker's embedded DNS, commonly `127.0.0.11` inside containers. IP addresses may change when Docker recreates containers, while service names remain stable.

Nginx upstream `resolve` paired with a `resolver` and shared upstream `zone` can refresh backend IPs without an explicit reload on supported modern versions. DNS cache/validity periods and passive health tracking still mean brief failures can occur during replacement. Test whether a backend IP actually changed before claiming to have demonstrated an IP-change recovery.

**Recall:** Why prefer service names to container IPs? What does `resolver 127.0.0.11 valid=5s` accomplish? Why might Nginx temporarily return a 502 during replacement despite correct DNS?

## 6. CI for infrastructure (Steps 34–35)

GitHub Actions checks out the project on an Ubuntu runner, generates a disposable local TLS keypair (since real keys are excluded from Git), validates config and Python syntax, starts Docker Compose, checks health, runs HTTP/HTTPS probes, and verifies both backends serve requests.

Step 35 adds **inter-subnet routing** to CI: the cross-platform Python script inspects the actual Docker topology, installs two routes, validates the correct next hops, and pings across network boundaries. Running it twice tests idempotency.

CI environments are different from the Windows Docker Desktop environment. A passing local test doesn't guarantee CI succeeds; differing OS, permissions, networking, and stdout/stderr handling can expose hidden assumptions. On failure, preserve logs and inspect the earliest failed operation rather than changing multiple components speculatively.

**Recall:** What does an integration test cover that a config syntax check does not? What is the value of running a CI job on a fresh runner? What would `NET_ADMIN` missing from a container cause when installing routes?

## 7. Troubleshooting scenarios for later labs

1. **HTTP timeout but ping succeeds:** check DNS, selected next hop, TCP listener, input firewall counters, and packet capture of SYN traffic.
2. **Inter-subnet ping fails:** inspect forward routes, return routes, router IP forwarding, and actual packet transit on both router interfaces.
3. **Nginx 502 after backend recreation:** inspect backend readiness, Nginx logs, backend DNS addresses, and dynamic resolver configuration.
4. **Proxy up but requests only reach one backend:** check both backends' health, Nginx upstream state, and backend-specific response markers.
5. **HTTPS responds only with `-k`:** inspect certificate trust, SAN, expiration, and whether the client has the correct trust anchor.
6. **CI fails immediately after valid `nginx -t`:** check exit status vs stderr behavior, then inspect the next command in the job log.

## 8. Interview drill — brief answer prompts

- Explain the request path for `https://localhost:8443/` through Nginx to a Python backend.
- Contrast `drop` and `reject`, then explain why a client might time out.
- Explain what makes a firewall stateful.
- Describe how you would prove a packet reached a server but the TCP handshake never completed.
- Explain why source-controlled infrastructure and testable re-provisioning matter.
- Explain the distinction between Docker health checks and Nginx passive failover.
- Describe how CI tests should deal with local development certificates.
- Explain how you would verify bidirectional routing across two Docker bridge networks.

---

**Review method:** explain each concept without looking, run commands from the companion `command-reference.md`, then reproduce a failure and write down the evidence that identifies the root cause. These notes are a conceptual review of the architecture and exercises; they are not evidence that a test executed successfully on your machine or in CI.
