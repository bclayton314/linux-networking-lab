#!/usr/bin/env python3
"""Linux Networking Laboratory: portable, idempotent cross-subnet route setup.

Run from anywhere with Python 3, Docker and the lab running. It touches only
routes in the `client` and `isolated` containers; no host routes are changed.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def command(*argv, json_output=False):
    proc = subprocess.run(argv, cwd=ROOT, text=True, capture_output=True, check=False)
    if proc.returncode:
        raise RuntimeError(f"{' '.join(argv)} failed ({proc.returncode}):\n{proc.stderr or proc.stdout}")
    return json.loads(proc.stdout) if json_output else proc.stdout.strip()


def container(service):
    container_id = command('docker', 'compose', 'ps', '-q', service)
    if not container_id:
        raise RuntimeError(f'{service} container is not running')
    info = command('docker', 'inspect', container_id, json_output=True)[0]
    if not info['State']['Running']:
        raise RuntimeError(f'{service} container is stopped')
    return info


def endpoint(container_info, network_id):
    matches = [v for v in container_info['NetworkSettings']['Networks'].values()
               if v['NetworkID'] == network_id]
    if len(matches) != 1:
        raise RuntimeError(f"Expected exactly one endpoint on {network_id}")
    return matches[0]


def subnet(network_id):
    network = command('docker', 'network', 'inspect', network_id, json_output=True)[0]
    subnets = [x['Subnet'] for x in network['IPAM']['Config']
               if x.get('Subnet') and '.' in x['Subnet']]
    if len(subnets) != 1:
        raise RuntimeError(f'Expected one IPv4 subnet on {network_id}: {subnets}')
    return subnets[0]


def exec_service(service, *args):
    return command('docker', 'compose', 'exec', '-T', service, *args)


def main():
    client, isolated, router = (container(name) for name in ('client', 'isolated', 'router'))
    client_ids = {n['NetworkID'] for n in client['NetworkSettings']['Networks'].values()}
    isolated_ids = {n['NetworkID'] for n in isolated['NetworkSettings']['Networks'].values()}
    router_ids = {n['NetworkID'] for n in router['NetworkSettings']['Networks'].values()}
    shared_a, shared_b = client_ids & router_ids, isolated_ids & router_ids
    if len(shared_a) != 1 or len(shared_b) != 1 or shared_a == shared_b:
        raise RuntimeError('Expected distinct networks shared between client/router and isolated/router')
    net_a, net_b = next(iter(shared_a)), next(iter(shared_b))
    subnet_a, subnet_b = subnet(net_a), subnet(net_b)
    router_a, router_b = endpoint(router, net_a)['IPAddress'], endpoint(router, net_b)['IPAddress']
    client_ip = endpoint(client, net_a)['IPAddress']
    isolated_ip = endpoint(isolated, net_b)['IPAddress']
    if not all((router_a, router_b, client_ip, isolated_ip)):
        raise RuntimeError('One or more containers have no IPv4 address')
    print(f'Network A: {subnet_a} | client={client_ip} | router={router_a}', flush=True)
    print(f'Network B: {subnet_b} | isolated={isolated_ip} | router={router_b}', flush=True)

    if exec_service('router', 'cat', '/proc/sys/net/ipv4/ip_forward') != '1':
        raise RuntimeError('Router IPv4 forwarding is disabled')
    exec_service('client', 'ip', '-4', 'route', 'replace', subnet_b, 'via', router_a)
    exec_service('isolated', 'ip', '-4', 'route', 'replace', subnet_a, 'via', router_b)

    outbound = exec_service('client', 'ip', '-4', 'route', 'get', isolated_ip)
    inbound = exec_service('isolated', 'ip', '-4', 'route', 'get', client_ip)
    if not re.search(r'\bvia\s+' + re.escape(router_a) + r'\b', outbound):
        raise RuntimeError(f'Wrong client next hop: {outbound}')
    if not re.search(r'\bvia\s+' + re.escape(router_b) + r'\b', inbound):
        raise RuntimeError(f'Wrong isolated next hop: {inbound}')
    print('PASS: Routing decisions use the correct router addresses.', flush=True)
    print(exec_service('client', 'ping', '-c', '3', '-W', '2', isolated_ip), flush=True)
    print('PASS: Inter-subnet connectivity verified.', flush=True)


if __name__ == '__main__':
    try:
        main()
    except (RuntimeError, ValueError, KeyError, IndexError, OSError) as exc:
        print(f'FAIL: {exc}', file=sys.stderr)
        sys.exit(1)
