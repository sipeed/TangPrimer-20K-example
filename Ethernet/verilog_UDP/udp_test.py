#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Host-side UDP loopback test for the Ethernet/verilog_UDP (udp_18k) demo.

The FPGA application receives a UDP datagram sent to port P+1 and returns
the same payload to the sender IP at source port + 1.  This script sends
random ASCII payloads from a host port P to the board port P+1 and checks
that every echoed datagram arrives intact on host port P+1.

Defaults match the bitstream defaults:
  board IP : 192.168.15.14 (top-level parameter IP_ADR)
  host IP  : 192.168.15.15 (default MY_IP of the upstream test script)
  port     : 5000 (send from host:5000 to board:5001, receive on host:5001)

On a host whose wired interface is in a different subnet, either add a
192.168.15.15/24 alias on that interface or use IP broadcast mode, which the
firmware also accepts (destination IP 255.255.255.255):
  python3 udp_test.py --board-ip 255.255.255.255 --host-ip <host-ip> \\
      --bind-dev <iface> --count 100
"""

import argparse
import random
import socket
import string
import sys
import time

DEFAULT_BOARD_IP = "192.168.15.14"
DEFAULT_HOST_IP = "192.168.15.15"
DEFAULT_PORT = 5000
DEFAULT_COUNT = 500
DEFAULT_MIN_LEN = 0
DEFAULT_MAX_LEN = 1400
DEFAULT_TIMEOUT = 1.0
DEFAULT_INTERVAL = 0.01


def get_random_payload(rng, min_len, max_len):
    length = rng.randint(min_len, max_len)
    chars = string.ascii_letters + string.digits + string.punctuation + " "
    return "".join(rng.choice(chars) for _ in range(length)).encode("ascii")


def bind_device_socket(sock, iface):
    """Bind a socket to a Linux network interface (SO_BINDTODEVICE)."""
    if not iface:
        return
    if not hasattr(socket, "SO_BINDTODEVICE"):
        raise RuntimeError("--bind-dev is supported only on Linux")
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_BINDTODEVICE, iface.encode())


def make_socket(host_ip, port, iface, broadcast=False):
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    if broadcast:
        sock.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
    try:
        bind_device_socket(sock, iface)
        sock.bind((host_ip, port))
    except Exception:
        sock.close()
        raise
    return sock


def run_test(args):
    rng = random.Random(args.seed)
    board_port = args.port + 1
    broadcast = args.board_ip == "255.255.255.255"

    send_sock = make_socket(args.host_ip, args.port, args.bind_dev, broadcast)
    recv_sock = make_socket(args.host_ip, board_port, args.bind_dev)

    try:
        for index in range(args.count):
            payload = get_random_payload(rng, args.min_len, args.max_len)
            try:
                send_sock.sendto(payload, (args.board_ip, board_port))
            except OSError as exc:
                print(
                    f"[FAIL] iteration {index + 1}/{args.count}: send failed: {exc}",
                    file=sys.stderr,
                )
                return 1

            deadline = time.monotonic() + args.timeout
            received = None
            while time.monotonic() < deadline:
                recv_sock.settimeout(max(0.01, deadline - time.monotonic()))
                try:
                    data, addr = recv_sock.recvfrom(2048)
                except socket.timeout:
                    break
                # Ignore our own broadcast copy delivered locally by the host.
                if addr[0] == args.host_ip and addr[1] == args.port:
                    continue
                if data != payload:
                    print(
                        f"[FAIL] iteration {index + 1}/{args.count}: payload mismatch "
                        f"from {addr[0]}:{addr[1]} (sent {len(payload)} B, "
                        f"received {len(data)} B)",
                        file=sys.stderr,
                    )
                    return 1
                received = addr
                break

            if received is None:
                print(
                    f"[FAIL] iteration {index + 1}/{args.count}: timeout after "
                    f"{args.timeout:.2f}s (sent {len(payload)} B from "
                    f"{args.host_ip}:{args.port} to {args.board_ip}:{board_port})",
                    file=sys.stderr,
                )
                return 1

            if args.verbose and ((index + 1) % args.progress == 0 or index == 0):
                print(
                    f"[ OK ] {index + 1}/{args.count}: {len(payload)} B "
                    f"echo from {received[0]}:{received[1]}"
                )
            if args.interval > 0 and index + 1 < args.count:
                time.sleep(args.interval)
    finally:
        send_sock.close()
        recv_sock.close()

    print(
        f"RESULT: PASS ({args.count} UDP echo replies matched; "
        f"host={args.host_ip}:{args.port} board={args.board_ip}:{board_port} "
        f"min_len={args.min_len} max_len={args.max_len})"
    )
    return 0


def parse_args():
    parser = argparse.ArgumentParser(
        description="UDP loopback host test for the tang primer 20K verilog_UDP demo"
    )
    parser.add_argument(
        "--board-ip",
        default=DEFAULT_BOARD_IP,
        help=f"board destination IP (default {DEFAULT_BOARD_IP}; "
        "use 255.255.255.255 for broadcast)",
    )
    parser.add_argument(
        "--host-ip",
        default=DEFAULT_HOST_IP,
        help=f"host source/receive IP (default {DEFAULT_HOST_IP})",
    )
    parser.add_argument(
        "--bind-dev",
        default="",
        help="Linux host network interface to bind, e.g. eth0",
    )
    parser.add_argument(
        "--port",
        type=int,
        default=DEFAULT_PORT,
        help=f"host send port; board port is port+1 (default {DEFAULT_PORT})",
    )
    parser.add_argument(
        "--count",
        type=int,
        default=DEFAULT_COUNT,
        help=f"number of echo iterations (default {DEFAULT_COUNT})",
    )
    parser.add_argument(
        "--min-len",
        type=int,
        default=DEFAULT_MIN_LEN,
        help=f"minimum random payload length in bytes (default {DEFAULT_MIN_LEN})",
    )
    parser.add_argument(
        "--max-len",
        type=int,
        default=DEFAULT_MAX_LEN,
        help=f"maximum random payload length in bytes (default {DEFAULT_MAX_LEN})",
    )
    parser.add_argument(
        "--timeout",
        type=float,
        default=DEFAULT_TIMEOUT,
        help=f"per-packet reply timeout in seconds (default {DEFAULT_TIMEOUT})",
    )
    parser.add_argument(
        "--interval",
        type=float,
        default=DEFAULT_INTERVAL,
        help=f"delay between iterations in seconds (default {DEFAULT_INTERVAL})",
    )
    parser.add_argument(
        "--seed",
        type=int,
        default=None,
        help="random seed for reproducible payloads (default random)",
    )
    parser.add_argument(
        "--verbose",
        action="store_true",
        help="print progress messages while testing",
    )
    parser.add_argument(
        "--progress",
        type=int,
        default=50,
        help="progress print interval when --verbose is used (default 50)",
    )
    args = parser.parse_args()
    if not 1 <= args.port <= 65534:
        parser.error("--port must be between 1 and 65534")
    if args.count < 1:
        parser.error("--count must be >= 1")
    if args.min_len < 0 or args.max_len > 1400 or args.min_len > args.max_len:
        parser.error("require 0 <= --min-len <= --max-len <= 1400")
    if args.timeout <= 0:
        parser.error("--timeout must be > 0")
    if args.interval < 0:
        parser.error("--interval must be >= 0")
    if args.progress < 1:
        parser.error("--progress must be >= 1")
    return args


if __name__ == "__main__":
    try:
        sys.exit(run_test(parse_args()))
    except KeyboardInterrupt:
        print("\nInterrupted.", file=sys.stderr)
        sys.exit(130)
    except OSError as exc:
        print(f"[FAIL] host socket/setup error: {exc}", file=sys.stderr)
        sys.exit(1)
