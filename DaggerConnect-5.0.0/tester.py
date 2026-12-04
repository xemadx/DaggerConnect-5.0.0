#!/usr/bin/env python3
"""Real end-to-end DaggerConnect v5.0.0 tunnel tester and benchmark suite."""

import argparse
import base64
import hmac
import http.server
import ipaddress
import json
import os
import pathlib
import re
import secrets
import shutil
import signal
import socket
import socketserver
import struct
import subprocess
import sys
import tempfile
import threading
import time
import urllib.error
import urllib.request


BOLD = "\033[1m"
DIM = "\033[2m"
RED = "\033[0;31m"
GREEN = "\033[0;32m"
YELLOW = "\033[1;33m"
CYAN = "\033[0;36m"
NC = "\033[0m"
if not sys.stdout.isatty() or os.environ.get("TERM") == "dumb" or "NO_COLOR" in os.environ:
    BOLD = DIM = RED = GREEN = YELLOW = CYAN = NC = ""


def cprint(msg="", end="\n"):
    sys.stdout.write(msg + end)
    sys.stdout.flush()


def pick_free_tcp_port():
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def detect_local_ipv4(target_ip="1.1.1.1"):
    try:
        out = subprocess.check_output(
            ["ip", "-4", "route", "get", target_ip],
            stderr=subprocess.DEVNULL,
            text=True,
            timeout=3,
        )
        parts = out.split()
        if "src" in parts:
            idx = parts.index("src")
            if idx + 1 < len(parts):
                return parts[idx + 1]
    except Exception:
        pass
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.connect((target_ip, 80))
            return s.getsockname()[0]
    except Exception:
        return "0.0.0.0"


def detect_global_ipv6():
    try:
        out = subprocess.check_output(
            ["ip", "-6", "-j", "addr", "show", "scope", "global"],
            stderr=subprocess.DEVNULL,
            text=True,
            timeout=3,
        )
        data = json.loads(out)
        for iface in data:
            for addr in iface.get("addr_info", []):
                local = addr.get("local")
                if not local:
                    continue
                ip = ipaddress.ip_address(local)
                if ip.version == 6 and not ip.is_link_local and not ip.is_loopback and not ip.is_multicast:
                    return str(ip)
    except Exception:
        pass
    return ""


def generate_self_signed_cert(directory, common_name="daggerconnect.local"):
    cert_path = os.path.join(directory, "test.crt")
    key_path = os.path.join(directory, "test.key")
    if os.path.exists(cert_path) and os.path.exists(key_path):
        return cert_path, key_path
    if not shutil.which("openssl"):
        return "", ""
    cmd = [
        "openssl", "req", "-x509", "-newkey", "rsa:2048", "-sha256",
        "-days", "7", "-nodes", "-keyout", key_path, "-out", cert_path,
        "-subj", f"/CN={common_name}", "-addext", f"subjectAltName=DNS:{common_name}",
    ]
    res = subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    if res.returncode != 0:
        cmd2 = [
            "openssl", "req", "-x509", "-newkey", "rsa:2048", "-sha256",
            "-days", "7", "-nodes", "-keyout", key_path, "-out", cert_path,
            "-subj", f"/CN={common_name}",
        ]
        res2 = subprocess.run(cmd2, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if res2.returncode != 0:
            return "", ""
    os.chmod(key_path, 0o600)
    return cert_path, key_path


def encode_test_link(payload):
    raw = json.dumps(payload, separators=(",", ":")).encode("utf-8")
    token = base64.urlsafe_b64encode(raw).decode("ascii").rstrip("=")
    return f"dc-test://{token}"


def decode_test_link(link):
    s = link.strip()
    if not s.startswith("dc-test://"):
        raise ValueError("Link must start with dc-test://")
    b64 = s[len("dc-test://"):]
    pad = "=" * ((4 - len(b64) % 4) % 4)
    raw = base64.urlsafe_b64decode(b64 + pad)
    doc = json.loads(raw.decode("utf-8"))
    for key in ("ip", "cp", "tp", "k", "t"):
        if key not in doc:
            raise ValueError(f"Missing field '{key}' in test link")
    return doc


def build_core_config(role, spec, ctx):
    """Build exact DaggerCore JSON config matching install.sh schemas."""
    transport = spec["transport"]
    tun_profile = spec.get("tun_profile", "")
    dcpi = spec.get("dcpi", False)
    cf = spec.get("cf")
    psk = ctx["psk"]
    profile_id = ctx["profile_id"]
    tp = ctx["tunnel_port"]
    srv_ip = ctx["server_ip"]
    srv_ip6 = ctx.get("server_ip6", "")
    cli_ip = ctx.get("client_ip", "")
    map_bind = ctx.get("map_bind", 0)
    map_target = ctx.get("map_target", 0)
    cert = ctx.get("cert", "")
    key = ctx.get("key", "")

    maps = [{"type": "tcp", "bind": f"0.0.0.0:{map_bind}", "target": f"127.0.0.1:{map_target}"}]

    if transport == "dc6":
        if role == "server":
            return {
                "profile_id": profile_id,
                "mode": "server",
                "transport": "dc6",
                "psk": psk,
                "log_level": "info",
                "listeners": [{"addr": f"[{srv_ip6}]:{tp}", "transport": "dc6", "maps": maps}],
                "socks5": {"enabled": False, "bind": ""},
            }
        return {
            "profile_id": profile_id,
            "mode": "client",
            "transport": "dc6",
            "psk": psk,
            "log_level": "info",
            "paths": [{
                "transport": "dc6",
                "addr": f"{srv_ip}:{tp}",
                "ipv6_addr": f"[{srv_ip6}]:{tp}",
                "connection_pool": 4,
                "retry_interval": 1,
                "dial_timeout": 8,
            }],
        }

    if transport == "tun":
        if role == "server":
            ipx = {
                "mode": "server",
                "profile": tun_profile,
                "listen_ip": ctx["server_local_ip"],
                "dst_ip": cli_ip,
                "sock_buf": 0,
            }
            if tun_profile in ("tcp", "udp"):
                ipx["l4_port"] = tp
            if dcpi:
                ipx["dcpi_mode"] = True
            return {
                "mode": "server",
                "transport": "tun",
                "psk": psk,
                "log_level": "info",
                "listeners": [{"addr": f"0.0.0.0:{tp}", "transport": "tun", "maps": maps}],
                "tun": {
                    "encapsulation": "ipx",
                    "name": "dctst0",
                    "local_addr": "10.254.254.1",
                    "remote_addr": "10.254.254.2",
                    "encrypt": True,
                    "heartbeat_sec": 5,
                    "idle_timeout_sec": 20,
                },
                "ipx": ipx,
                "socks5": {"enabled": False, "bind": ""},
                "profile_id": profile_id,
            }
        ipx = {
            "mode": "client",
            "profile": tun_profile,
            "listen_ip": ctx["client_local_ip"],
            "dst_ip": srv_ip,
            "sock_buf": 0,
        }
        if tun_profile in ("tcp", "udp"):
            ipx["l4_port"] = tp
        if dcpi:
            ipx["dcpi_mode"] = True
        return {
            "mode": "client",
            "transport": "tun",
            "psk": psk,
            "log_level": "info",
            "paths": [{"transport": "tun", "addr": f"{srv_ip}:{tp}", "retry_interval": 1, "dial_timeout": 10}],
            "tun": {
                "encapsulation": "ipx",
                "name": "dctst0",
                "local_addr": "10.254.254.2",
                "remote_addr": "10.254.254.1",
                "encrypt": True,
                "heartbeat_sec": 5,
                "idle_timeout_sec": 20,
            },
            "ipx": ipx,
            "profile_id": profile_id,
        }

    if transport in ("xhttp", "xhttps"):
        if cf and transport == "xhttps":
            if role == "server":
                return {
                    "mode": "server",
                    "transport": "xhttps",
                    "psk": psk,
                    "log_level": "info",
                    "listeners": [{
                        "addr": f"0.0.0.0:{cf['port']}",
                        "connection_pool": 4,
                        "peer_ips": [],
                        "maps": maps,
                    }],
                    "xhttp": {
                        "path": "/api/v2",
                        "mode": "auto",
                        "up_max_bytes": 65536,
                        "up_concurrency": 8,
                        "buffer_bytes": 32768,
                        "separate_conns": True,
                        "probe_ms": 8000,
                        "socket_buf_bytes": 131072,
                        "allow_insecure_tls": False,
                        "cdn": {"enabled": True, "host": cf["host"], "port": cf["port"], "edge_ips": [cf["edge_ip"]]},
                    },
                    "socks5": {"enabled": False, "bind": ""},
                    "profile_id": profile_id,
                }
            return {
                "mode": "client",
                "transport": "xhttps",
                "psk": psk,
                "log_level": "info",
                "cert_file": cert,
                "key_file": key,
                "paths": [{
                    "addr": f"{srv_ip}:{cf['origin_port']}",
                    "peer_ips": [srv_ip],
                    "public_ip": cli_ip,
                    "retry_interval": 1,
                    "dial_timeout": 10,
                }],
                "xhttp": {
                    "path": "/api/v2",
                    "mode": "auto",
                    "up_max_bytes": 65536,
                    "up_concurrency": 8,
                    "buffer_bytes": 32768,
                    "separate_conns": True,
                    "probe_ms": 8000,
                    "socket_buf_bytes": 131072,
                    "cdn": {"enabled": True, "origin_bind": f"0.0.0.0:{cf['origin_port']}"},
                },
                "profile_id": profile_id,
            }

        xhttp_cfg = {
            "path": "/api/v2",
            "mode": "auto",
            "up_max_bytes": 65536,
            "up_concurrency": 2,
            "buffer_bytes": 32768,
            "separate_conns": True,
            "probe_ms": 8000,
            "socket_buf_bytes": 131072,
        }
        if role == "server":
            doc = {
                "mode": "server",
                "transport": transport,
                "psk": psk,
                "log_level": "info",
                "listeners": [{"addr": f"0.0.0.0:{tp}", "maps": maps}],
                "xhttp": xhttp_cfg,
                "socks5": {"enabled": False, "bind": ""},
                "profile_id": profile_id,
            }
            if transport == "xhttps":
                doc["cert_file"] = cert
                doc["key_file"] = key
            return doc
        xhttp_cfg["allow_insecure_tls"] = True
        return {
            "mode": "client",
            "transport": transport,
            "psk": psk,
            "log_level": "info",
            "paths": [{"addr": f"{srv_ip}:{tp}", "connection_pool": 4, "retry_interval": 1, "dial_timeout": 8}],
            "xhttp": xhttp_cfg,
            "profile_id": profile_id,
        }

    # tcp, ws, wss, http, https, nova, quantum, quantum-gaming, quantum+
    real_transport = "quantum" if transport == "quantum-gaming" else transport
    if role == "server":
        listener = {"addr": f"0.0.0.0:{tp}", "transport": real_transport, "maps": maps}
        if real_transport in ("wss", "https"):
            listener["cert_file"] = cert
            listener["key_file"] = key
        doc = {
            "mode": "server",
            "transport": real_transport,
            "psk": psk,
            "log_level": "info",
            "listeners": [listener],
            "socks5": {"enabled": False, "bind": ""},
            "profile_id": profile_id,
        }
    else:
        doc = {
            "mode": "client",
            "transport": real_transport,
            "psk": psk,
            "log_level": "info",
            "paths": [{
                "transport": real_transport,
                "addr": f"{srv_ip}:{tp}",
                "connection_pool": 4,
                "retry_interval": 1,
                "dial_timeout": 8,
            }],
            "profile_id": profile_id,
        }

    if real_transport in ("ws", "wss"):
        doc["ws_settings"] = {"path": "/ws"}
    elif real_transport in ("http", "https"):
        doc["http_settings"] = {"fake_domain": "www.google.com", "path": "/search"}
    elif real_transport == "quantum":
        qcfg = {"mtu": 1350, "block": "aes"}
        if transport == "quantum-gaming":
            qcfg["profile"] = "gaming"
        doc["quantum"] = qcfg
    return doc


def cleanup_tun_device(name="dctst0"):
    subprocess.run(["ip", "link", "del", name], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def resolve_server_public_ip(ip_arg, fallback_ip):
    for cand in (ip_arg, fallback_ip):
        if not cand:
            continue
        try:
            addr = ipaddress.ip_address(cand)
            if addr.version == 4 and not addr.is_loopback and not addr.is_unspecified:
                return str(addr)
        except ValueError:
            pass
    return ip_arg or fallback_ip


class CoreRunner:
    def __init__(self, launcher, workdir, extra_env=None):
        self.launcher = launcher
        self.workdir = workdir
        self.extra_env = dict(extra_env or {})
        self.proc = None
        self.log_path = None

    def start(self, config_doc, tag, extra_env=None):
        self.stop()
        cfg_path = os.path.join(self.workdir, f"{tag}.json")
        self.log_path = os.path.join(self.workdir, f"{tag}.log")
        with open(cfg_path, "w", encoding="utf-8") as f:
            json.dump(config_doc, f, indent=2)
        os.chmod(cfg_path, 0o600)
        logf = open(self.log_path, "w+b")
        env = os.environ.copy()
        env["DC_CHANNEL"] = "offline"
        env["DC_VERSION"] = "v5.0.0"
        if self.extra_env:
            env.update(self.extra_env)
        else:
            env.pop("DC_SERVER_PUBLIC_IP", None)
        if extra_env:
            env.update(extra_env)
        self.proc = subprocess.Popen(
            [self.launcher, "-c", cfg_path],
            stdout=logf,
            stderr=subprocess.STDOUT,
            env=env,
            start_new_session=True,
        )
        logf.close()

    def is_alive(self):
        return self.proc is not None and self.proc.poll() is None

    def wait_ready(self, timeout=6.0):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            if not self.is_alive():
                return False
            tail = self.read_log_tail()
            if "Ready" in tail or "Connected" in tail:
                time.sleep(0.25)
                return self.is_alive()
            time.sleep(0.1)
        return self.is_alive()

    def _read_clean_lines(self):
        if not self.log_path or not os.path.exists(self.log_path):
            return []
        try:
            text = pathlib.Path(self.log_path).read_text(encoding="utf-8", errors="replace")
            return [
                ln.strip()
                for ln in text.splitlines()
                if ln.strip() and "Patched By" not in ln and "t.me/CyberPatcher" not in ln
            ]
        except Exception:
            return []

    def read_log_tail(self, max_chars=800):
        lines = self._read_clean_lines()
        if not lines:
            return ""
        return " | ".join(lines[-5:])[-max_chars:]

    def read_error_summary(self, max_chars=300):
        lines = self._read_clean_lines()
        if not lines:
            return ""
        err_lines = [ln for ln in lines if "[FATAL]" in ln or "[ERROR]" in ln]
        chosen = err_lines[-1] if err_lines else lines[-1]
        chosen = re.sub(r"^\d{4}/\d{2}/\d{2}\s+\d{2}:\d{2}:\d{2}\s+", "", chosen)
        return chosen[-max_chars:]

    def stop(self):
        if self.proc is not None:
            if self.proc.poll() is None:
                try:
                    os.killpg(self.proc.pid, signal.SIGTERM)
                except ProcessLookupError:
                    pass
                deadline = time.monotonic() + 3.0
                while self.proc.poll() is None and time.monotonic() < deadline:
                    time.sleep(0.05)
                if self.proc.poll() is None:
                    try:
                        os.killpg(self.proc.pid, signal.SIGKILL)
                    except ProcessLookupError:
                        pass
                    self.proc.wait(timeout=2)
            self.proc = None
        cleanup_tun_device("dctst0")


# --- Data Echo & Throughput Server (runs on Client machine inside tunnel) ---
CHUNK_64K = os.urandom(65536)


def recv_exact(sock, n):
    buf = bytearray()
    while len(buf) < n:
        chunk = sock.recv(n - len(buf))
        if not chunk:
            return None
        buf.extend(chunk)
    return bytes(buf)


class EchoHandler(socketserver.BaseRequestHandler):
    def handle(self):
        self.request.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        f = self.request.makefile("rwb", buffering=0)
        try:
            while True:
                line = f.readline(256)
                if not line:
                    break
                parts = line.decode("ascii", errors="replace").strip().split()
                if not parts:
                    continue
                cmd = parts[0]
                if cmd == "HELLO":
                    f.write(b"DAGGER_OK\n")
                elif cmd == "PING":
                    seq = parts[1] if len(parts) > 1 else "0"
                    f.write(f"PONG {seq}\n".encode("ascii"))
                elif cmd == "DOWN":
                    secs = min(10.0, max(0.3, float(parts[1]) if len(parts) > 1 else 2.0))
                    end_at = time.monotonic() + secs
                    while time.monotonic() < end_at:
                        try:
                            self.request.sendall(CHUNK_64K)
                        except OSError:
                            break
                    break
                elif cmd == "UP":
                    total = 0
                    while True:
                        hdr = recv_exact(self.request, 4)
                        if not hdr:
                            break
                        sz = struct.unpack("!I", hdr)[0]
                        if sz == 0:
                            break
                        if sz > 1048576:
                            break
                        payload = recv_exact(self.request, sz)
                        if not payload:
                            break
                        total += len(payload)
                    try:
                        self.request.sendall(f"RECEIVED {total}\n".encode("ascii"))
                    except OSError:
                        pass
                    break
                else:
                    break
        except Exception:
            pass
        finally:
            try:
                f.close()
            except Exception:
                pass


class ThreadedTCPServer(socketserver.ThreadingMixIn, socketserver.TCPServer):
    allow_reuse_address = True
    daemon_threads = True


def probe_tunnel_from_server(targets, connect_timeout, ping_count, stream_secs, streams=4, abort_check=None):
    """Connect through the active DaggerCore tunnel and benchmark RTT, jitter, download, upload."""
    # 1. Wait for HELLO -> DAGGER_OK through the tunnel
    deadline = time.monotonic() + connect_timeout
    chosen_target = None
    connect_ms = None
    t0 = time.monotonic()
    last_err = "timeout"

    while time.monotonic() < deadline:
        if abort_check is not None:
            abort_err = abort_check()
            if abort_err:
                return {"ok": False, "error": abort_err if isinstance(abort_err, str) else "tunnel core stopped"}
        for host, port in targets:
            try:
                s = socket.create_connection((host, port), timeout=1.2)
                s.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
                s.settimeout(1.2)
                s.sendall(b"HELLO\n")
                resp = s.recv(64)
                s.close()
                if b"DAGGER_OK" in resp:
                    chosen_target = (host, port)
                    connect_ms = round((time.monotonic() - t0) * 1000.0, 1)
                    break
                last_err = "unexpected echo response"
            except Exception as exc:
                last_err = str(exc)
        if chosen_target:
            break
        time.sleep(0.25)

    if not chosen_target:
        return {"ok": False, "error": f"tunnel connect timeout ({last_err})"}

    host, port = chosen_target

    # 2. Latency & Jitter over persistent tunnel stream
    rtts = []
    ping_errs = 0
    try:
        s = socket.create_connection((host, port), timeout=4.0)
        s.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        s.settimeout(3.0)
        f = s.makefile("rwb", buffering=0)
        for seq in range(ping_count):
            t_start = time.perf_counter()
            f.write(f"PING {seq}\n".encode("ascii"))
            line = f.readline(128)
            dt = (time.perf_counter() - t_start) * 1000.0
            if line.startswith(b"PONG"):
                rtts.append(dt)
            else:
                ping_errs += 1
        f.close()
        s.close()
    except Exception:
        ping_errs += max(1, ping_count - len(rtts))

    if not rtts:
        return {"ok": False, "error": "tunnel connected but ping echo failed"}

    avg_ms = sum(rtts) / len(rtts)
    min_ms = min(rtts)
    max_ms = max(rtts)
    jitter_ms = (
        sum(abs(rtts[i] - rtts[i - 1]) for i in range(1, len(rtts))) / (len(rtts) - 1)
        if len(rtts) > 1
        else 0.0
    )
    loss_pct = round((ping_errs / ping_count) * 100.0, 1)

    # 3. Download speed (Client -> Server, parallel streams)
    down_bytes = [0] * streams
    down_errs = [0] * streams

    def run_down(idx):
        try:
            sock = socket.create_connection((host, port), timeout=5.0)
            sock.settimeout(max(8.0, stream_secs + 6.0))
            sock.sendall(f"DOWN {stream_secs:.2f}\n".encode("ascii"))
            while True:
                buf = sock.recv(65536)
                if not buf:
                    break
                down_bytes[idx] += len(buf)
            sock.close()
        except Exception:
            down_errs[idx] += 1

    t_down0 = time.monotonic()
    threads = [threading.Thread(target=run_down, args=(i,), daemon=True) for i in range(streams)]
    for th in threads:
        th.start()
    for th in threads:
        th.join(timeout=max(10.0, stream_secs + 8.0))
    t_down = max(0.2, time.monotonic() - t_down0)
    total_down = sum(down_bytes)
    down_mbps = round((total_down * 8.0) / (t_down * 1_000_000.0), 2)

    # 4. Upload speed (Server -> Client, parallel streams)
    up_bytes = [0] * streams
    up_errs = [0] * streams

    def run_up(idx):
        try:
            sock = socket.create_connection((host, port), timeout=5.0)
            sock.settimeout(max(8.0, stream_secs + 6.0))
            sock.sendall(b"UP\n")
            frame = struct.pack("!I", len(CHUNK_64K)) + CHUNK_64K
            end_at = time.monotonic() + stream_secs
            while time.monotonic() < end_at:
                sock.sendall(frame)
            sock.sendall(struct.pack("!I", 0))
            resp = b""
            while True:
                part = sock.recv(128)
                if not part:
                    break
                resp += part
                if b"\n" in resp:
                    break
            sock.close()
            if resp.startswith(b"RECEIVED "):
                up_bytes[idx] = int(resp.decode("ascii").split()[1])
        except Exception:
            up_errs[idx] += 1

    t_up0 = time.monotonic()
    threads = [threading.Thread(target=run_up, args=(i,), daemon=True) for i in range(streams)]
    for th in threads:
        th.start()
    for th in threads:
        th.join(timeout=max(10.0, stream_secs + 8.0))
    t_up = max(0.2, time.monotonic() - t_up0)
    total_up = sum(up_bytes)
    up_mbps = round((total_up * 8.0) / (t_up * 1_000_000.0), 2)

    return {
        "ok": total_down > 0 or total_up > 0,
        "connect_ms": connect_ms,
        "avg_ms": round(avg_ms, 1),
        "min_ms": round(min_ms, 1),
        "max_ms": round(max_ms, 1),
        "jitter_ms": round(jitter_ms, 1),
        "loss_pct": loss_pct,
        "down_mbps": down_mbps,
        "up_mbps": up_mbps,
        "stream_errs": sum(down_errs) + sum(up_errs),
    }


def start_udp_echo_server(port, stop_event):
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    sock.bind(("0.0.0.0", port))
    sock.settimeout(0.5)

    def loop():
        while not stop_event.is_set():
            try:
                data, addr = sock.recvfrom(2048)
                if data.startswith(b"DCUDP:"):
                    sock.sendto(data, addr)
            except socket.timeout:
                continue
            except Exception:
                break
        sock.close()

    th = threading.Thread(target=loop, daemon=True)
    th.start()
    return th


def measure_direct_udp(ip, port, token, count=8):
    ok_rtts = []
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.settimeout(0.8)
    for seq in range(count):
        pkt = f"DCUDP:{token}:{seq}".encode("ascii")
        t0 = time.perf_counter()
        try:
            sock.sendto(pkt, (ip, port))
            resp, _ = sock.recvfrom(2048)
            if resp == pkt:
                ok_rtts.append((time.perf_counter() - t0) * 1000.0)
        except Exception:
            pass
    sock.close()
    loss = round(((count - len(ok_rtts)) / count) * 100.0, 1)
    avg = round(sum(ok_rtts) / len(ok_rtts), 1) if ok_rtts else None
    return {"ok": len(ok_rtts) > 0, "avg_ms": avg, "loss_pct": loss}


def measure_icmp_ping(ip):
    try:
        out = subprocess.check_output(
            ["ping", "-c", "4", "-W", "2", ip],
            stderr=subprocess.STDOUT,
            text=True,
            timeout=12,
        )
        loss = None
        avg = None
        for line in out.splitlines():
            if "packet loss" in line:
                for tok in line.split(","):
                    if "packet loss" in tok:
                        loss = tok.strip()
            if "rtt " in line or "round-trip" in line:
                avg = line.split("=")[-1].strip().split("/")[1] + " ms"
        return {"ok": True, "avg": avg or "-", "loss": loss or "-"}
    except Exception:
        return {"ok": False, "avg": "-", "loss": "100%"}


def score_result(r):
    if not r.get("ok"):
        return 0.0
    speed_score = min(r["down_mbps"], r["up_mbps"]) * 0.6 + ((r["down_mbps"] + r["up_mbps"]) / 2.0) * 0.4
    lat_penalty = (r["avg_ms"] * 0.25) + (r["jitter_ms"] * 1.5)
    loss_penalty = (r["loss_pct"] * 5.0) + (r.get("stream_errs", 0) * 15.0)
    return round(max(1.0, 100.0 + speed_score - lat_penalty - loss_penalty), 1)


def print_scoreboard(results):
    cprint("")
    cprint(f"{BOLD}{'=' * 84}{NC}")
    cprint(f"{BOLD}  DAGGERCONNECT REAL END-TO-END TUNNEL TEST REPORT{NC}")
    cprint(f"{BOLD}{'=' * 84}{NC}")
    cprint(f"  {'Transport':<18} {'Status':<7} {'Conn':>7} {'Ping/Jit':>14} {'Down':>10} {'Up':>10} {'Score':>7}")
    cprint("  " + "-" * 80)

    ranked = []
    for item in results:
        name = item["label"]
        if item.get("skipped"):
            cprint(f"  {name:<18} {YELLOW}{'SKIP':<7}{NC} {DIM}{item.get('reason', '')}{NC}")
            continue
        if not item.get("ok"):
            reason = item.get("error", "failed")
            if len(reason) > 48:
                reason = reason[:45] + "..."
            cprint(f"  {name:<18} {RED}{'FAIL':<7}{NC} {DIM}{reason}{NC}")
            continue
        sc = score_result(item)
        item["score"] = sc
        ranked.append(item)
        pj = f"{item['avg_ms']:.0f}/{item['jitter_ms']:.0f} ms"
        cprint(
            f"  {name:<18} {GREEN}{'OK':<7}{NC} "
            f"{item['connect_ms']:>5.0f}ms "
            f"{pj:>14} "
            f"{item['down_mbps']:>7.1f} Mb "
            f"{item['up_mbps']:>7.1f} Mb "
            f"{sc:>7.1f}"
        )

    cprint(f"{BOLD}{'=' * 84}{NC}")
    summary = {}
    if ranked:
        ranked.sort(key=lambda x: x["score"], reverse=True)
        best = ranked[0]
        fastest = max(ranked, key=lambda x: x["down_mbps"] + x["up_mbps"])
        lowest_lat = min(ranked, key=lambda x: x["avg_ms"] + x["jitter_ms"] * 2.0)
        summary = {"best": best, "fastest": fastest, "gaming": lowest_lat, "ranked": ranked}

        cprint(f"  {GREEN}{BOLD}BEST OVERALL :{NC} {BOLD}{best['label']}{NC}  (Down {best['down_mbps']} Mbps | Up {best['up_mbps']} Mbps | Ping {best['avg_ms']} ms | Jitter {best['jitter_ms']} ms)")
        if fastest["label"] != best["label"]:
            cprint(f"  {CYAN}HIGHEST SPEED:{NC} {fastest['label']}  (Down {fastest['down_mbps']} Mbps | Up {fastest['up_mbps']} Mbps)")
        if lowest_lat["label"] != best["label"]:
            cprint(f"  {CYAN}BEST GAMING  :{NC} {lowest_lat['label']}  (Ping {lowest_lat['avg_ms']} ms | Jitter {lowest_lat['jitter_ms']} ms)")
    else:
        cprint(f"  {RED}{BOLD}NO DIRECT TRANSPORT SUCCEEDED.{NC}")
        cprint(f"  {YELLOW}Possible causes:{NC}")
        cprint("   1) Server firewall / cloud panel blocks the tunnel port or protocol.")
        cprint("   2) Severe filtering in this direction — try running Server on the Foreign VPS and Client on Iran,")
        cprint("      or use xhttps with Cloudflare CDN enabled.")
    cprint("")
    return summary


# --- Server Controller ---
def run_server_mode(args):
    workdir = tempfile.mkdtemp(prefix="dc-test-srv-")
    os.chmod(workdir, 0o700)
    udp_stop = threading.Event()
    server_local_ip = detect_local_ipv4("1.1.1.1")
    server_pub_ip = resolve_server_public_ip(args.ip, server_local_ip)
    runner = CoreRunner(args.launcher, workdir, extra_env={"DC_SERVER_PUBLIC_IP": server_pub_ip})
    srv_ip6 = detect_global_ipv6()
    psk = secrets.token_hex(32)
    token = secrets.token_hex(12)
    cert, key = generate_self_signed_cert(workdir)
    done_event = threading.Event()
    lock = threading.Lock()
    state = {"map_bind": None, "map_target": None, "spec": None, "client_ip": "", "server_local_ip": server_local_ip, "cf_cfg": None}

    link_payload = {
        "v": 1,
        "ip": args.ip,
        "cp": args.ctrl_port,
        "tp": args.tunnel_port,
        "k": psk,
        "t": token,
    }
    if srv_ip6:
        link_payload["ip6"] = srv_ip6
    link = encode_test_link(link_payload)

    class CtrlHandler(http.server.BaseHTTPRequestHandler):
        def log_message(self, fmt, *a):
            return

        def _auth(self):
            got = self.headers.get("X-DC-Token", "")
            return hmac.compare_digest(got, token)

        def _reply(self, code, obj):
            body = json.dumps(obj).encode("utf-8")
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def _read_json(self):
            n = int(self.headers.get("Content-Length", "0"))
            raw = self.rfile.read(n) if n > 0 else b"{}"
            return json.loads(raw.decode("utf-8"))

        def do_GET(self):
            if not self._auth():
                return self._reply(403, {"ok": False, "error": "unauthorized"})
            if self.path == "/ping":
                return self._reply(200, {
                    "ok": True,
                    "seen_client_ip": self.client_address[0],
                    "server_ip6": srv_ip6,
                })
            self._reply(404, {"ok": False})

        def do_POST(self):
            if not self._auth():
                return self._reply(403, {"ok": False, "error": "unauthorized"})
            data = self._read_json()

            if self.path == "/start_server":
                with lock:
                    runner.stop()
                    time.sleep(0.15)
                    spec = data["spec"]
                    if spec["transport"] in ("wss", "https", "xhttps") and not spec.get("cf") and (not cert or not key):
                        cprint(f"  [{data.get('idx', '?')}/{data.get('total', '?')}] Server skipping {spec['label']} (openssl missing)")
                        return self._reply(200, {"ok": False, "error": "openssl not installed on server"})
                    map_bind = pick_free_tcp_port()
                    map_target = data["map_target"]
                    cli_ip = data.get("client_ip") or self.client_address[0]
                    srv_local = detect_local_ipv4(cli_ip) if cli_ip else server_local_ip
                    if not srv_local or srv_local == "0.0.0.0":
                        srv_local = server_local_ip
                    state["client_ip"] = cli_ip
                    state["server_local_ip"] = srv_local
                    if spec.get("cf"):
                        state["cf_cfg"] = spec["cf"]
                    ctx = {
                        "psk": psk,
                        "profile_id": "DC-LINKTEST",
                        "tunnel_port": args.tunnel_port,
                        "server_ip": args.ip,
                        "server_local_ip": srv_local,
                        "server_ip6": srv_ip6,
                        "client_ip": cli_ip,
                        "map_bind": map_bind,
                        "map_target": map_target,
                        "cert": cert,
                        "key": key,
                    }
                    cfg = build_core_config("server", spec, ctx)
                    cprint(f"  [{data.get('idx', '?')}/{data.get('total', '?')}] Server starting: {BOLD}{spec['label']}{NC} ...", end="")
                    runner.start(cfg, f"srv-{spec['id']}")
                    if not runner.wait_ready(timeout=6.0):
                        err = runner.read_error_summary() or f"process exited ({runner.proc.returncode if runner.proc else '?'})"
                        runner.stop()
                        cprint(f" {RED}FAIL{NC} ({err})")
                        return self._reply(200, {"ok": False, "error": err})
                    state["map_bind"] = map_bind
                    state["map_target"] = map_target
                    state["spec"] = spec
                    return self._reply(200, {"ok": True, "map_bind": map_bind})

            if self.path == "/probe_tunnel":
                with lock:
                    if not runner.is_alive():
                        err = runner.read_error_summary() or "server core stopped"
                        runner.stop()
                        cprint(f" {RED}FAIL{NC} ({err})")
                        return self._reply(200, {"ok": False, "error": f"server: {err}"})
                    targets = [("127.0.0.1", state["map_bind"])]
                    if state["spec"] and state["spec"]["transport"] == "tun":
                        targets.append(("10.254.254.2", state["map_target"]))

                    def _srv_abort():
                        if not runner.is_alive():
                            return f"server: {runner.read_error_summary() or 'server core stopped'}"
                        return None

                    res = probe_tunnel_from_server(
                        targets,
                        connect_timeout=float(data.get("connect_timeout", 10.0)),
                        ping_count=int(data.get("ping_count", 12)),
                        stream_secs=float(data.get("stream_secs", 3.0)),
                        streams=int(data.get("streams", 4)),
                        abort_check=_srv_abort,
                    )
                    if res.get("ok"):
                        cprint(f" {GREEN}OK{NC} ({res['avg_ms']}ms | D:{res['down_mbps']} U:{res['up_mbps']} Mbps)")
                    else:
                        log_hint = runner.read_log_tail(200)
                        if log_hint and "error" in res:
                            res["server_log"] = log_hint
                        cprint(f" {RED}FAIL{NC} ({res.get('error', '')})")
                    return self._reply(200, res)

            if self.path == "/stop_server":
                with lock:
                    runner.stop()
                return self._reply(200, {"ok": True})

            if self.path == "/finish":
                with lock:
                    runner.stop()
                summary = print_scoreboard(data.get("results", []))
                if args.result_out:
                    out_doc = {
                        "server_ip": args.ip,
                        "server_local_ip": state.get("server_local_ip") or server_local_ip,
                        "server_ip6": srv_ip6,
                        "client_ip": data.get("client_ip") or state["client_ip"],
                        "tunnel_port": args.tunnel_port,
                        "cf": state["cf_cfg"],
                        "summary": summary,
                    }
                    with open(args.result_out, "w", encoding="utf-8") as f:
                        json.dump(out_doc, f, indent=2)
                    os.chmod(args.result_out, 0o600)
                done_event.set()
                return self._reply(200, {"ok": True})

            self._reply(404, {"ok": False})

    class ReusableHTTPServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
        allow_reuse_address = True
        daemon_threads = True

    try:
        start_udp_echo_server(args.ctrl_port, udp_stop)
        httpd = ReusableHTTPServer(("0.0.0.0", args.ctrl_port), CtrlHandler)
    except OSError as exc:
        shutil.rmtree(workdir, ignore_errors=True)
        cprint(f"{RED}  Error: Cannot bind port {args.ctrl_port}: {exc}{NC}")
        sys.exit(1)

    srv_thread = threading.Thread(target=httpd.serve_forever, daemon=True)
    srv_thread.start()

    cprint("")
    cprint(f"  {GREEN}{BOLD}Server Test Listener Ready!{NC}")
    cprint(f"  {DIM}Server IPv4  : {args.ip}{NC}")
    if srv_ip6:
        cprint(f"  {DIM}Server IPv6  : {srv_ip6}{NC}")
    cprint(f"  {DIM}Control Port : TCP/UDP {args.ctrl_port}{NC}")
    cprint(f"  {DIM}Tunnel Port  : {args.tunnel_port} (quantum/nova also use {args.tunnel_port}..{args.tunnel_port + 256}; quantum+ uses UDP {min(65535, args.tunnel_port + 10000)}){NC}")
    cprint("")
    cprint(f"  {CYAN}{BOLD}Copy this Test Link and paste it on the Client server (Option 11 -> 2):{NC}")
    cprint("")
    cprint(f"  {BOLD}{link}{NC}")
    cprint("")
    cprint(f"  {YELLOW}Waiting for Client to connect... (Press Ctrl+C to cancel){NC}")
    cprint("")

    try:
        while not done_event.is_set():
            done_event.wait(0.5)
    except KeyboardInterrupt:
        cprint(f"\n  {YELLOW}Cancelled by user.{NC}")
    finally:
        udp_stop.set()
        httpd.shutdown()
        httpd.server_close()
        runner.stop()
        shutil.rmtree(workdir, ignore_errors=True)


# --- Client Runner ---
def api_call(base_url, path, token, method="GET", payload=None, timeout=45):
    headers = {"X-DC-Token": token}
    data = None
    if payload is not None:
        data = json.dumps(payload).encode("utf-8")
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(base_url + path, data=data, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def build_test_suite(has_ipv6, cf_cfg=None):
    suite = [
        {"id": "tcp", "label": "tcp", "transport": "tcp"},
        {"id": "ws", "label": "ws", "transport": "ws"},
        {"id": "wss", "label": "wss", "transport": "wss"},
        {"id": "http", "label": "http", "transport": "http"},
        {"id": "https", "label": "https", "transport": "https"},
        {"id": "xhttp", "label": "xhttp", "transport": "xhttp"},
        {"id": "xhttps", "label": "xhttps", "transport": "xhttps"},
        {"id": "nova", "label": "nova", "transport": "nova"},
        {"id": "quantum", "label": "quantum", "transport": "quantum"},
        {"id": "quantum-gaming", "label": "quantum-gaming", "transport": "quantum-gaming"},
        {"id": "quantum+", "label": "quantum+", "transport": "quantum+"},
        {"id": "tun-tcp", "label": "tun / tcp", "transport": "tun", "tun_profile": "tcp"},
        {"id": "tun-udp", "label": "tun / udp", "transport": "tun", "tun_profile": "udp"},
        {"id": "tun-icmp", "label": "tun / icmp", "transport": "tun", "tun_profile": "icmp"},
        {"id": "tun-gre", "label": "tun / gre", "transport": "tun", "tun_profile": "gre"},
        {"id": "tun-ipip", "label": "tun / ipip", "transport": "tun", "tun_profile": "ipip"},
        {"id": "tun-bip", "label": "tun / bip", "transport": "tun", "tun_profile": "bip"},
        {"id": "tun-dcpi", "label": "tun / dcpi", "transport": "tun", "tun_profile": "tcp", "dcpi": True},
    ]
    if has_ipv6:
        suite.append({"id": "dc6", "label": "dc6 (IPv6)", "transport": "dc6"})
    else:
        suite.append({"id": "dc6", "label": "dc6 (IPv6)", "transport": "dc6", "skip_reason": "no global IPv6 on both hosts"})
    if cf_cfg:
        suite.append({"id": "xhttps-cdn", "label": "xhttps (CF CDN)", "transport": "xhttps", "cf": cf_cfg})
    return suite


def run_client_mode(args):
    try:
        info = decode_test_link(args.link)
    except Exception as exc:
        cprint(f"{RED}  Invalid Test Link: {exc}{NC}")
        sys.exit(1)

    srv_ip = info["ip"]
    ctrl_port = int(info["cp"])
    tunnel_port = int(info["tp"])
    psk = info["k"]
    token = info["t"]
    srv_ip6 = info.get("ip6", "")
    base_url = f"http://{srv_ip}:{ctrl_port}"

    cprint("")
    cprint(f"  Connecting to Test Server {BOLD}{srv_ip}:{ctrl_port}{NC} ...")
    try:
        hello = api_call(base_url, "/ping", token, timeout=10)
    except urllib.error.HTTPError as exc:
        cprint(f"{RED}  Control channel rejected (HTTP {exc.code}). Check that you pasted the latest Test Link.{NC}")
        sys.exit(1)
    except Exception as exc:
        reason = str(exc)
        cprint(f"{RED}  Could not connect to {srv_ip}:{ctrl_port} -> {reason}{NC}")
        cprint("")
        cprint(f"  {YELLOW}Troubleshooting:{NC}")
        if "timed out" in reason.lower():
            cprint(f"   - Port TCP {ctrl_port} on {srv_ip} is filtered/blocked (check ufw/iptables/cloud firewall).")
            cprint("   - Or incoming traffic to that server is blocked from this side; try reversing Server/Client!")
        else:
            cprint(f"   - Make sure Option 11 -> 1 (Server) is currently running and waiting on {srv_ip}.")
        sys.exit(1)

    seen_cli_ip = hello.get("seen_client_ip", "")
    cli_local_ip = detect_local_ipv4(srv_ip)
    cli_ip6 = detect_global_ipv6()
    has_ipv6 = bool(srv_ip6 and cli_ip6)

    cprint(f"  {GREEN}OK{NC}  Control channel connected! (Client seen as {seen_cli_ip})")
    cprint("")
    cprint(f"  {BOLD}Pre-flight Baseline ({srv_ip}):{NC}")
    icmp_res = measure_icmp_ping(srv_ip)
    udp_res = measure_direct_udp(srv_ip, ctrl_port, token)
    cprint(f"   - ICMP Ping : {'OK' if icmp_res['ok'] else 'FAIL'} (avg {icmp_res['avg']}, {icmp_res['loss']})")
    cprint(f"   - Direct UDP: {'OK' if udp_res['ok'] else 'FAIL'} (port {ctrl_port}, loss {udp_res['loss_pct']}%)")
    cprint(f"   - IPv6 Ready: {'YES' if has_ipv6 else 'NO'}")
    cprint("")

    is_quick = args.mode == "quick"
    ping_count = 8 if is_quick else 15
    stream_secs = 1.6 if is_quick else 3.5
    streams = 2 if is_quick else 4

    cf_cfg = None
    if args.cf_domain and args.cf_edge_ip:
        cf_cfg = {
            "host": args.cf_domain,
            "port": args.cf_port,
            "edge_ip": args.cf_edge_ip,
            "origin_port": args.cf_origin_port,
        }

    suite = build_test_suite(has_ipv6, cf_cfg)
    total = len(suite)
    workdir = tempfile.mkdtemp(prefix="dc-test-cli-")
    os.chmod(workdir, 0o700)
    runner = CoreRunner(args.launcher, workdir)
    cert, key = generate_self_signed_cert(workdir, args.cf_domain or "daggerconnect.local")

    echo_port = pick_free_tcp_port()
    echo_srv = ThreadedTCPServer(("0.0.0.0", echo_port), EchoHandler)
    echo_th = threading.Thread(target=echo_srv.serve_forever, daemon=True)
    echo_th.start()

    results = []
    try:
        for idx, spec in enumerate(suite, 1):
            label = spec["label"]
            if spec.get("skip_reason"):
                cprint(f"  [{idx:2d}/{total}] {label:<18} -> {YELLOW}SKIP{NC} ({spec['skip_reason']})")
                results.append({"label": label, "skipped": True, "reason": spec["skip_reason"]})
                continue
            if spec.get("cf") and (not cert or not key):
                cprint(f"  [{idx:2d}/{total}] {label:<18} -> {YELLOW}SKIP{NC} (openssl missing on client)")
                results.append({"label": label, "skipped": True, "reason": "openssl missing on client"})
                continue

            cprint(f"  [{idx:2d}/{total}] Testing {BOLD}{label:<16}{NC} ...", end="")
            try:
                srv_resp = api_call(
                    base_url,
                    "/start_server",
                    token,
                    method="POST",
                    payload={"spec": spec, "map_target": echo_port, "client_ip": seen_cli_ip, "idx": idx, "total": total},
                    timeout=20,
                )
            except Exception as exc:
                cprint(f" {RED}FAIL{NC} (control error: {exc})")
                results.append({"label": label, "ok": False, "error": f"control error: {exc}"})
                continue

            if not srv_resp.get("ok"):
                err = srv_resp.get("error", "server start failed")
                cprint(f" {RED}FAIL{NC} (server: {err})")
                results.append({"label": label, "ok": False, "error": f"server: {err}"})
                continue

            ctx = {
                "psk": psk,
                "profile_id": "DC-LINKTEST",
                "tunnel_port": tunnel_port,
                "server_ip": srv_ip,
                "server_ip6": srv_ip6,
                "client_ip": seen_cli_ip,
                "client_local_ip": cli_local_ip,
                "cert": cert,
                "key": key,
            }
            cfg = build_core_config("client", spec, ctx)
            runner.start(cfg, f"cli-{spec['id']}")
            if not runner.wait_ready(timeout=6.0):
                err = runner.read_error_summary() or "client core exited"
                runner.stop()
                cprint(f" {RED}FAIL{NC} (client: {err})")
                results.append({"label": label, "ok": False, "error": f"client: {err}"})
                try:
                    api_call(base_url, "/stop_server", token, method="POST", payload={}, timeout=10)
                except Exception:
                    pass
                continue

            try:
                probe_res = api_call(
                    base_url,
                    "/probe_tunnel",
                    token,
                    method="POST",
                    payload={
                        "connect_timeout": 10.0,
                        "ping_count": ping_count,
                        "stream_secs": stream_secs,
                        "streams": streams,
                    },
                    timeout=int(stream_secs * 2 + 45),
                )
            except Exception as exc:
                probe_res = {"ok": False, "error": f"probe error: {exc}"}

            if not probe_res.get("ok") and not runner.is_alive():
                cli_err = runner.read_error_summary()
                if cli_err and "server:" not in str(probe_res.get("error", "")):
                    probe_res["error"] = f"client: {cli_err}"

            runner.stop()
            try:
                api_call(base_url, "/stop_server", token, method="POST", payload={}, timeout=10)
            except Exception:
                pass

            probe_res["label"] = label
            probe_res["spec"] = spec
            results.append(probe_res)
            if probe_res.get("ok"):
                cprint(
                    f" {GREEN}OK{NC}  ping={probe_res['avg_ms']}ms (jit {probe_res['jitter_ms']}ms)  "
                    f"down={probe_res['down_mbps']} Mbps  up={probe_res['up_mbps']} Mbps"
                )
            else:
                cprint(f" {RED}FAIL{NC} ({probe_res.get('error', 'failed')})")

        try:
            api_call(base_url, "/finish", token, method="POST", payload={"results": results, "client_ip": seen_cli_ip}, timeout=15)
        except Exception:
            pass
    except KeyboardInterrupt:
        cprint(f"\n  {YELLOW}Test aborted by user.{NC}")
        try:
            api_call(base_url, "/stop_server", token, method="POST", payload={}, timeout=5)
        except Exception:
            pass
    finally:
        runner.stop()
        echo_srv.shutdown()
        echo_srv.server_close()
        shutil.rmtree(workdir, ignore_errors=True)

    print_scoreboard(results)


def main():
    p = argparse.ArgumentParser(description="DaggerConnect real end-to-end tunnel tester")
    sub = p.add_subparsers(dest="cmd", required=True)

    ps = sub.add_parser("server")
    ps.add_argument("--launcher", required=True)
    ps.add_argument("--ip", required=True)
    ps.add_argument("--ctrl-port", type=int, default=24443)
    ps.add_argument("--tunnel-port", type=int, default=24444)
    ps.add_argument("--result-out", default="")

    pc = sub.add_parser("client")
    pc.add_argument("--launcher", required=True)
    pc.add_argument("--link", required=True)
    pc.add_argument("--mode", choices=["full", "quick"], default="full")
    pc.add_argument("--cf-domain", default="")
    pc.add_argument("--cf-port", type=int, default=443)
    pc.add_argument("--cf-edge-ip", default="")
    pc.add_argument("--cf-origin-port", type=int, default=8443)

    args = p.parse_args()
    if args.cmd == "server":
        run_server_mode(args)
    else:
        run_client_mode(args)


if __name__ == "__main__":
    main()
