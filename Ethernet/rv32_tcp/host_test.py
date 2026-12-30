#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Repeatable host test for the Ethernet/rv32_tcp demo.

Runs ICMP ping, HTTP status-page, TCP echo (port 7) and UDP echo (port 12345)
tests against a Tang Primer 20K running the rv32_tcp bitstream.  Only the
Python 3 standard library is used; ICMP uses the host operating system's
`ping` executable.

Example:
    python3 host_test.py 192.168.123.134 --bind-ip 192.168.123.103

Exits 0 only when every selected test passes.
"""

import argparse
import http.client
import ipaddress
import platform
import re
import shutil
import socket
import subprocess
import sys
import time

DEFAULT_TCP_SIZES = "14,1024,1000"
DEFAULT_UDP_SIZES = "13,1000"
DEFAULT_UDP_BURST = 100
DEFAULT_UDP_BURST_SIZE = 1000


class Results:
    def __init__(self):
        self.rows = []

    def add(self, name, status, detail=""):
        self.rows.append((name, status, detail))
        line = "[%s] %s" % (status, name)
        if detail:
            line += ": " + detail
        print(line, flush=True)

    def passed(self):
        return all(status != "FAIL" for _, status, _ in self.rows)


def parse_sizes(value):
    try:
        sizes = [int(item.strip()) for item in value.split(",") if item.strip()]
    except ValueError:
        raise argparse.ArgumentTypeError("expected comma-separated integers")
    if not sizes or any(size <= 0 or size > 65000 for size in sizes):
        raise argparse.ArgumentTypeError("sizes must be in range 1..65000")
    return sizes


def pattern_for(size, tag):
    seed = (b"rv32_tcp-" + tag + b"-") or b"rv32_tcp-"
    data = (seed * ((size + len(seed) - 1) // len(seed)))[:size]
    return data


def bind_socket(sock, bind_ip, bind_dev):
    """Apply optional source-IP and interface binding to a socket."""
    if bind_ip:
        sock.bind((bind_ip, 0))
    if bind_dev:
        system = platform.system()
        if system == "Linux":
            sock.setsockopt(
                socket.SOL_SOCKET,
                socket.SO_BINDTODEVICE,
                bind_dev.encode("utf-8") + b"\0",
            )
        elif system == "Darwin":
            # IP_BOUND_IF = 25 (not exposed by Python's socket module).
            sock.setsockopt(socket.IPPROTO_IP, 25, socket.if_nametoindex(bind_dev))
        else:
            raise OSError("--bind-dev is supported only on Linux and macOS")


def create_bound_socket(family, socktype, bind_ip, bind_dev):
    sock = socket.socket(family, socktype)
    try:
        bind_socket(sock, bind_ip, bind_dev)
    except Exception:
        sock.close()
        raise
    return sock


class BoundHTTPConnection(http.client.HTTPConnection):
    def __init__(self, host, port, timeout, bind_ip=None, bind_dev=None):
        super().__init__(host, port, timeout=timeout)
        self._bind_ip = bind_ip
        self._bind_dev = bind_dev

    def connect(self):
        self.sock = create_bound_socket(
            socket.AF_INET, socket.SOCK_STREAM, self._bind_ip, self._bind_dev
        )
        self.sock.settimeout(self.timeout)
        self.sock.connect((self.host, self.port))


def run_ping(board_ip, bind_ip, bind_dev, count, timeout, results):
    ping = shutil.which("ping")
    if not ping:
        results.add("icmp ping", "SKIP", "no `ping` executable found")
        return

    system = platform.system()
    timeout_ms = max(1, int(timeout * 1000))
    if system == "Windows":
        cmd = [ping, "-n", str(count), "-w", str(timeout_ms)]
        if bind_ip:
            cmd += ["-S", bind_ip]
    elif system == "Darwin":
        # BSD ping -W is in milliseconds; -S selects the source address and
        # -b binds to an interface.
        cmd = [ping, "-c", str(count), "-W", str(timeout_ms)]
        if bind_dev:
            cmd += ["-b", bind_dev]
        elif bind_ip:
            cmd += ["-S", bind_ip]
    else:
        # Linux iputils ping: -W is the per-reply timeout in seconds and -I
        # selects either a source address or an interface.
        cmd = [ping, "-c", str(count), "-W", str(timeout)]
        if bind_dev:
            cmd += ["-I", bind_dev]
        elif bind_ip:
            cmd += ["-I", bind_ip]
    cmd.append(board_ip)

    try:
        proc = subprocess.run(
            cmd,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            timeout=count * timeout + 10,
            check=False,
        )
    except subprocess.TimeoutExpired:
        results.add("icmp ping", "FAIL", "ping command timed out")
        return
    except OSError as exc:
        results.add("icmp ping", "FAIL", "cannot run ping: %s" % exc)
        return

    out = proc.stdout.decode("utf-8", errors="replace")
    received = None
    loss = None
    if system == "Windows":
        m = re.search(r"Received\s*=\s*(\d+)", out)
        if m:
            received = int(m.group(1))
        m = re.search(r"\(([\d.]+)%\s*loss\)", out)
        if m:
            loss = float(m.group(1))
    else:
        m = re.search(r"(\d+)\s+(?:packets\s+)?received", out)
        if m:
            received = int(m.group(1))
        m = re.search(r"([\d.]+)%\s+packet\s+loss", out)
        if m:
            loss = float(m.group(1))

    if received is None:
        results.add(
            "icmp ping",
            "FAIL",
            "could not parse ping output (rc=%d)" % proc.returncode,
        )
        print(out.rstrip(), flush=True)
        return
    ok = received == count and (loss is None or loss == 0.0) and proc.returncode == 0
    detail = "%d/%d received" % (received, count)
    if loss is not None:
        detail += ", %g%% loss" % loss
    results.add("icmp ping", "PASS" if ok else "FAIL", detail)
    if not ok:
        print(out.rstrip(), flush=True)


def check_http(host, port, bind_ip, bind_dev, timeout, show_http, results):
    conn = None
    try:
        conn = BoundHTTPConnection(
            host, port, timeout=timeout, bind_ip=bind_ip, bind_dev=bind_dev
        )
        conn.request("GET", "/", headers={"Connection": "close"})
        resp = conn.getresponse()
        body = resp.read()
        ctype = resp.getheader("Content-Type", "")
        clen = resp.getheader("Content-Length")
        text = body.decode("utf-8", errors="replace")

        if show_http:
            print("--- HTTP response ---", flush=True)
            print("HTTP/%s %d %s" % (resp.version / 10.0, resp.status, resp.reason))
            for key, value in resp.getheaders():
                print("%s: %s" % (key, value))
            print("")
            print(text.rstrip("\r\n"))
            print("--- end HTTP response ---", flush=True)

        errors = []
        if resp.status != 200:
            errors.append("status=%d" % resp.status)
        if not ctype.lower().startswith("text/plain"):
            errors.append("Content-Type=%r" % ctype)
        if clen is None:
            errors.append("missing Content-Length")
        else:
            try:
                if int(clen) != len(body):
                    errors.append("Content-Length=%s != body %d" % (clen, len(body)))
            except ValueError:
                errors.append("bad Content-Length=%r" % clen)
        if "rv32_tcp" not in text:
            errors.append("missing rv32_tcp banner")
        if "MAC:" not in text or not re.search(r"MAC:\s*([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}", text):
            errors.append("missing/invalid MAC field")
        ip_line = re.search(r"^IP:\s*(\d+\.\d+\.\d+\.\d+)", text, re.MULTILINE)
        if not ip_line:
            errors.append("missing IP field")
        elif ip_line.group(1) != host:
            errors.append("IP field %s != board %s" % (ip_line.group(1), host))
        if not re.search(r"^mode:\s*(DHCP|AutoIP/link-local|static|no-address)\s*$", text, re.MULTILINE):
            errors.append("missing/invalid mode field")
        if "services: tcp-echo:7 http:80 udp-echo:12345 icmp:enabled" not in text:
            errors.append("missing services field")
        for token in ("uptime_ms:", "rx_frames:", "tx_frames:", "tcp_conns:", "http_reqs:", "udp_reqs:"):
            if token not in text:
                errors.append("missing %s" % token)

        if errors:
            results.add("HTTP port %d" % port, "FAIL", "; ".join(errors))
        else:
            results.add(
                "HTTP port %d" % port,
                "PASS",
                "200 OK, text/plain, %d bytes" % len(body),
            )
    except Exception as exc:  # noqa: BLE001 - report any network/parse error
        results.add("HTTP port %d" % port, "FAIL", "%s: %s" % (type(exc).__name__, exc))
    finally:
        if conn is not None:
            try:
                conn.close()
            except Exception:  # noqa: BLE001
                pass


def check_tcp_echo(host, port, bind_ip, bind_dev, timeout, sizes, results):
    for size in sizes:
        tag = ("len%d" % size).encode("ascii")
        payload = pattern_for(size, tag)
        sock = None
        try:
            sock = create_bound_socket(socket.AF_INET, socket.SOCK_STREAM, bind_ip, bind_dev)
            sock.settimeout(timeout)
            sock.connect((host, port))
            sock.sendall(payload)
            received = bytearray()
            deadline = time.monotonic() + max(timeout, 1.0)
            while len(received) < len(payload) and time.monotonic() < deadline:
                chunk = sock.recv(len(payload) - len(received))
                if not chunk:
                    break
                received.extend(chunk)
            ok = bytes(received) == payload
            results.add(
                "TCP echo :%d len %d" % (port, size),
                "PASS" if ok else "FAIL",
                "match" if ok else "got %d/%d bytes %s" % (
                    len(received),
                    len(payload),
                    "match" if bytes(received) == payload else "mismatch",
                ),
            )
        except Exception as exc:  # noqa: BLE001
            results.add(
                "TCP echo :%d len %d" % (port, size),
                "FAIL",
                "%s: %s" % (type(exc).__name__, exc),
            )
        finally:
            if sock is not None:
                try:
                    sock.close()
                except Exception:  # noqa: BLE001
                    pass


def udp_roundtrip(sock, host, port, payload, timeout):
    sock.settimeout(timeout)
    sock.sendto(payload, (host, port))
    data, addr = sock.recvfrom(65535)
    return data, addr


def check_udp_echo(host, port, bind_ip, bind_dev, timeout, sizes, burst, burst_size, allow_loss, results):
    sock = None
    try:
        sock = create_bound_socket(socket.AF_INET, socket.SOCK_DGRAM, bind_ip, bind_dev)
        for size in sizes:
            tag = ("udp%d" % size).encode("ascii")
            payload = pattern_for(size, tag)
            try:
                data, addr = udp_roundtrip(sock, host, port, payload, timeout)
                ok = data == payload and addr[0] == host and addr[1] == port
                detail = "match from %s:%d" % (addr[0], addr[1]) if ok else (
                    "mismatch (got %d bytes from %s:%d, want %d)" % (
                        len(data), addr[0], addr[1], len(payload)
                    )
                )
                results.add("UDP echo :%d len %d" % (port, size), "PASS" if ok else "FAIL", detail)
            except Exception as exc:  # noqa: BLE001
                results.add(
                    "UDP echo :%d len %d" % (port, size),
                    "FAIL",
                    "%s: %s" % (type(exc).__name__, exc),
                )

        if burst <= 0:
            return
        payload = pattern_for(burst_size, b"burst")
        failures = 0
        latencies = []
        for _ in range(burst):
            start = time.monotonic()
            try:
                data, addr = udp_roundtrip(sock, host, port, payload, timeout)
                if data != payload or addr[0] != host:
                    failures += 1
                else:
                    latencies.append((time.monotonic() - start) * 1000.0)
            except Exception:  # noqa: BLE001
                failures += 1
        if latencies:
            detail = "%dx%dB: fails %d, min/avg/max ms %.2f/%.2f/%.2f" % (
                burst,
                burst_size,
                failures,
                min(latencies),
                sum(latencies) / len(latencies),
                max(latencies),
            )
        else:
            detail = "%dx%dB: fails %d" % (burst, burst_size, failures)
        ok = failures == 0 or allow_loss
        results.add(
            "UDP burst :%d" % port,
            "PASS" if ok else "FAIL",
            detail + (" (loss allowed)" if allow_loss and failures else ""),
        )
    except Exception as exc:  # noqa: BLE001
        results.add("UDP echo :%d" % port, "FAIL", "%s: %s" % (type(exc).__name__, exc))
    finally:
        if sock is not None:
            try:
                sock.close()
            except Exception:  # noqa: BLE001
                pass


def main():
    parser = argparse.ArgumentParser(
        description="Repeatable host test for the Ethernet/rv32_tcp demo"
    )
    parser.add_argument("board_ip", help="IPv4 address of the Tang Primer 20K")
    parser.add_argument(
        "--bind-ip",
        default="",
        help="host source IPv4 address to bind (e.g. the wired interface IP)",
    )
    parser.add_argument(
        "--bind-dev",
        default="",
        help="host network interface to bind, e.g. enp100s0 (Linux/macOS)",
    )
    parser.add_argument("--ping-count", type=int, default=4, help="ICMP echo count (default 4)")
    parser.add_argument("--timeout", type=float, default=3.0, help="per-test timeout seconds (default 3)")
    parser.add_argument("--http-port", type=int, default=80, help="HTTP port (default 80)")
    parser.add_argument("--tcp-port", type=int, default=7, help="TCP echo port (default 7)")
    parser.add_argument("--udp-port", type=int, default=12345, help="UDP echo port (default 12345)")
    parser.add_argument(
        "--tcp-sizes",
        type=parse_sizes,
        default=parse_sizes(DEFAULT_TCP_SIZES),
        help="TCP echo payload sizes (default %s)" % DEFAULT_TCP_SIZES,
    )
    parser.add_argument(
        "--udp-sizes",
        type=parse_sizes,
        default=parse_sizes(DEFAULT_UDP_SIZES),
        help="UDP echo payload sizes (default %s)" % DEFAULT_UDP_SIZES,
    )
    parser.add_argument(
        "--udp-burst",
        type=int,
        default=DEFAULT_UDP_BURST,
        help="UDP burst count (default %d; 0 disables)" % DEFAULT_UDP_BURST,
    )
    parser.add_argument(
        "--udp-burst-size",
        type=int,
        default=DEFAULT_UDP_BURST_SIZE,
        help="UDP burst payload size (default %d)" % DEFAULT_UDP_BURST_SIZE,
    )
    parser.add_argument(
        "--allow-loss",
        action="store_true",
        help="do not fail the optional UDP burst on lost replies",
    )
    parser.add_argument("--show-http", action="store_true", help="print the full HTTP response")
    parser.add_argument("--skip-ping", action="store_true", help="skip ICMP ping")
    parser.add_argument("--skip-http", action="store_true", help="skip HTTP status page")
    parser.add_argument("--skip-tcp", action="store_true", help="skip TCP echo")
    parser.add_argument("--skip-udp", action="store_true", help="skip UDP echo")
    args = parser.parse_args()

    try:
        board_ip = str(ipaddress.IPv4Address(args.board_ip))
    except ipaddress.AddressValueError as exc:
        parser.error("invalid board_ip: %s" % exc)
    if args.bind_ip:
        try:
            args.bind_ip = str(ipaddress.IPv4Address(args.bind_ip))
        except ipaddress.AddressValueError as exc:
            parser.error("invalid --bind-ip: %s" % exc)
    if args.ping_count <= 0:
        parser.error("--ping-count must be positive")
    if args.timeout <= 0:
        parser.error("--timeout must be positive")
    if args.udp_burst < 0:
        parser.error("--udp-burst must be >= 0")
    if args.udp_burst_size <= 0 or args.udp_burst_size > 65000:
        parser.error("--udp-burst-size must be in range 1..65000")
    if args.bind_dev and platform.system() not in ("Linux", "Darwin"):
        parser.error("--bind-dev is supported only on Linux and macOS")

    print(
        "board=%s bind_ip=%s bind_dev=%s"
        % (board_ip, args.bind_ip or "(default route)", args.bind_dev or "(default route)"),
        flush=True,
    )
    results = Results()
    if not args.skip_ping:
        run_ping(board_ip, args.bind_ip, args.bind_dev, args.ping_count, args.timeout, results)
    if not args.skip_http:
        check_http(
            board_ip, args.http_port, args.bind_ip, args.bind_dev,
            args.timeout, args.show_http, results,
        )
    if not args.skip_tcp:
        check_tcp_echo(
            board_ip, args.tcp_port, args.bind_ip, args.bind_dev,
            args.timeout, args.tcp_sizes, results,
        )
    if not args.skip_udp:
        check_udp_echo(
            board_ip,
            args.udp_port,
            args.bind_ip,
            args.bind_dev,
            args.timeout,
            args.udp_sizes,
            args.udp_burst,
            args.udp_burst_size,
            args.allow_loss,
            results,
        )

    failed = [name for name, status, _ in results.rows if status == "FAIL"]
    print("", flush=True)
    if failed:
        print("RESULT: FAIL (%d failed: %s)" % (len(failed), ", ".join(failed)))
        return 1
    print("RESULT: PASS (%d checks)" % sum(1 for _, s, _ in results.rows if s == "PASS"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
