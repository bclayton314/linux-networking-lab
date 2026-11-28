# Linux Networking Laboratory — Command Reference

Cumulative command inventory for Project C. Based on Chunks 1–2 (Steps 1–10). Update after every future chunk. Run PowerShell commands from the project root unless stated otherwise; Linux commands run inside a container unless noted.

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
