
#!/usr/bin/env bash

set -euo pipefail

echo "======================================"
echo " Linux Networking Laboratory"
echo " System Diagnostics"
echo "======================================"

echo
echo "=== Hostname ==="
hostname

echo
echo "=== Current User ==="
whoami
id

echo
echo "=== Kernel ==="
uname -a

echo
echo "=== Operating System ==="
cat /etc/os-release

echo
echo "=== Processes ==="
ps -ef

echo
echo "=== Memory ==="
free -h

echo
echo "=== Disk Usage ==="
df -h

echo
echo "=== Network Interfaces ==="
ip -brief addr

echo
echo "=== Routing Table ==="
ip route

echo
echo "=== Listening TCP/UDP Ports ==="
ss -tuln

echo
echo "======================================"
echo " Diagnostics Complete"
echo "======================================"
