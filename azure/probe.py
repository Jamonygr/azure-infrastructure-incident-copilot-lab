#!/usr/bin/python3
"""Run once per systemd restart. Never connect to a fallback public address."""
import ipaddress
import json
import socket
import ssl
import sys
import time


def probe(host, endpoint):
    report = {"host": host, "ip": "", "tls": "skipped"}
    if ipaddress.ip_address(endpoint) not in ipaddress.ip_network("10.20.2.0/24"):
        raise ValueError("unexpected private endpoint subnet")
    try:
        replies = socket.getaddrinfo(host, 443, socket.AF_INET, socket.SOCK_STREAM)
        addresses = sorted({entry[4][0] for entry in replies})
        report["ip"] = ",".join(addresses)
    except socket.gaierror:
        return report
    if addresses != [endpoint]:
        return report
    try:
        # Use the checked IP for transport and the normal service hostname for SNI.
        context = ssl.create_default_context()
        with socket.create_connection((endpoint, 443), timeout=5) as conn:
            with context.wrap_socket(conn, server_hostname=host):
                report["tls"] = "passed"
    except (OSError, ssl.SSLError):
        report["tls"] = "failed"
    return report


if __name__ == "__main__":
    result = probe(*sys.argv[1:])
    result["time"] = int(time.time())
    print("IC_PROBE " + json.dumps(result, separators=(",", ":")), flush=True)
