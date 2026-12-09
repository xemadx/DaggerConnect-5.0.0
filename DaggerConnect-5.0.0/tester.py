#!/usr/bin/env python3
"""Real end-to-end DaggerConnect v5.0.0 tunnel tester and benchmark suite."""

import argparse
import base64
import glob
import hmac
import http.server
import ipaddress
import json
import os
import pathlib
import random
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

USE_COLOR = sys.stdout.isatty() and os.environ.get("TERM") != "dumb" and "NO_COLOR" not in os.environ
USE_256 = False
if not USE_COLOR:
    BOLD = DIM = RED = GREEN = YELLOW = CYAN = NC = ""
else:
    term_val = os.environ.get("TERM", "")
    if "256color" in term_val or os.environ.get("COLORTERM"):
        USE_256 = True

if not USE_COLOR:
    C_BORDER = C_ACCENT = C_ACCENT2 = C_GOLD = C_OK = C_WARN = C_ERR = C_MUTED = C_TITLE = C_WHITE = ""
elif USE_256:
    C_BORDER = "\033[38;5;60m"
    C_ACCENT = "\033[38;5;45m"
    C_ACCENT2 = "\033[38;5;141m"
    C_GOLD = "\033[38;5;220m"
    C_OK = "\033[38;5;82m"
    C_WARN = "\033[38;5;214m"
    C_ERR = "\033[38;5;196m"
    C_MUTED = "\033[38;5;244m"
    C_TITLE = "\033[1;38;5;51m"
    C_WHITE = "\033[1;38;5;255m"
else:
    C_BORDER = "\033[0;36m"
    C_ACCENT = "\033[1;36m"
    C_ACCENT2 = "\033[1;35m"
    C_GOLD = "\033[1;33m"
    C_OK = "\033[1;32m"
    C_WARN = "\033[1;33m"
    C_ERR = "\033[1;31m"
    C_MUTED = "\033[2m"
    C_TITLE = "\033[1;36m"
    C_WHITE = "\033[1;37m"

USE_UTF8 = "utf" in (getattr(sys.stdout, "encoding", None) or "").lower()
if USE_UTF8:
    B_TL, B_TR, B_BL, B_BR = "╭", "╮", "╰", "╯"
    B_H, B_V, B_LT, B_RT, B_DH = "─", "│", "├", "┤", "━"
    B_T_DN, B_T_UP, B_CROSS = "┬", "┴", "┼"
    S_OK, S_WARN, S_ERR, S_PTR, S_DIA, S_STAR = "✓", "!", "✗", "▸", "◆", "★"
else:
    B_TL, B_TR, B_BL, B_BR = "+", "+", "+", "+"
    B_H, B_V, B_LT, B_RT, B_DH = "-", "|", "+", "+", "="
    B_T_DN, B_T_UP, B_CROSS = "+", "+", "+"
    S_OK, S_WARN, S_ERR, S_PTR, S_DIA, S_STAR = "+", "!", "x", ">", "*", "*"

ANSI_RE = re.compile(r"\033\[[0-9;]*m")


def vis_len(text):
    return len(ANSI_RE.sub("", text))


def pad_vis(text, width):
    pad = width - vis_len(text)
    return text + (" " * pad if pad > 0 else "")


def cprint(msg="", end="\n"):
    sys.stdout.write(msg + end)
    sys.stdout.flush()


def ui_width():
    cols = shutil.get_terminal_size((80, 24)).columns
    if cols < 78:
        return 76
    if cols > 88:
        return 84
    return cols - 4


def box_top(title="", badge="", width=None):
    w = width or ui_width()
    inner = w - 2
    if title and badge:
        t_txt = f" {S_DIA} {title} "
        b_txt = f" {badge} "
        mid = max(1, inner - 3 - len(t_txt) - len(b_txt))
        cprint(f"  {C_BORDER}{B_TL}{B_H * 2}{C_TITLE}{t_txt}{C_BORDER}{B_H * mid}{C_MUTED}{b_txt}{C_BORDER}{B_H}{B_TR}{NC}")
    elif title:
        t_txt = f" {S_DIA} {title} "
        right = max(1, inner - 2 - len(t_txt))
        cprint(f"  {C_BORDER}{B_TL}{B_H * 2}{C_TITLE}{t_txt}{C_BORDER}{B_H * right}{B_TR}{NC}")
    else:
        cprint(f"  {C_BORDER}{B_TL}{B_H * inner}{B_TR}{NC}")


def box_sep(width=None):
    w = width or ui_width()
    cprint(f"  {C_BORDER}{B_LT}{B_H * (w - 2)}{B_RT}{NC}")


def box_bottom(width=None):
    w = width or ui_width()
    cprint(f"  {C_BORDER}{B_BL}{B_H * (w - 2)}{B_BR}{NC}")


def box_line(content="", width=None):
    w = width or ui_width()
    inner = w - 4
    pad = max(0, inner - vis_len(content))
    cprint(f"  {C_BORDER}{B_V}{NC} {content}{' ' * pad} {C_BORDER}{B_V}{NC}")


def box_kv(key, val, val_color=None, kw=14, width=None):
    w = width or ui_width()
    vc = C_WHITE if val_color is None else val_color
    val_s = str(val)
    max_val = w - 4 - kw - 3
    if max_val > 8 and len(val_s) > max_val:
        val_s = "..." + val_s[-(max_val - 3):]
    box_line(f"{C_MUTED}{key:<{kw}}{NC} {C_BORDER}:{NC} {vc}{val_s}{NC}", width=w)


def accent_bar(label="", width=None):
    w = width or ui_width()
    if label:
        txt = f" {S_DIA} {label} "
        rest = max(1, w - 3 - len(txt))
        cprint(f"  {C_ACCENT}{B_DH * 3}{C_TITLE}{txt}{C_ACCENT}{B_DH * rest}{NC}")
    else:
        cprint(f"  {C_ACCENT}{B_DH * w}{NC}")


def pick_free_tcp_port():
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def scan_occupied_resources(cfg_dir=None):
    """Collect busy OS sockets, configured DaggerConnect ports, TUN IPs/routes, and interfaces."""
    cfg_dir = cfg_dir or os.environ.get("CONFIG_DIR", "/etc/DaggerConnect")
    busy_ports = set()
    for kind, pth in (("tcp", "/proc/net/tcp"), ("tcp", "/proc/net/tcp6"), ("udp", "/proc/net/udp"), ("udp", "/proc/net/udp6")):
        try:
            with open(pth, encoding="utf-8", errors="ignore") as f:
                for ln in f.readlines()[1:]:
                    cols = ln.split()
                    if len(cols) < 4 or ":" not in cols[1]:
                        continue
                    p = int(cols[1].rsplit(":", 1)[1], 16)
                    if p > 0 and (kind == "udp" or cols[3] == "0A"):
                        busy_ports.add(p)
        except OSError:
            pass

    tun_ips = set()
    tun_names = set()
    routes = []

    def add_addr_port(v):
        m = re.search(r":(\d{1,5})$", str(v or "").strip())
        if m:
            pv = int(m.group(1))
            if 1 <= pv <= 65535:
                busy_ports.add(pv)

    if cfg_dir and os.path.isdir(cfg_dir):
        for fp in glob.glob(os.path.join(cfg_dir, "*.json")) + glob.glob(os.path.join(cfg_dir, "*.yaml")):
            try:
                txt = open(fp, encoding="utf-8", errors="ignore").read()
            except OSError:
                continue
            doc = None
            if fp.endswith(".json") or txt.lstrip().startswith("{"):
                try:
                    doc = json.loads(txt)
                except Exception:
                    doc = None
            if isinstance(doc, dict):
                tr = str(doc.get("transport", ""))
                for lst in (doc.get("listeners") or []):
                    if isinstance(lst, dict):
                        addr = str(lst.get("addr", ""))
                        add_addr_port(addr)
                        m = re.search(r":(\d{1,5})$", addr)
                        if m and tr == "quantum+":
                            busy_ports.add(min(65535, int(m.group(1)) + 10000))
                        for mp in (lst.get("maps") or []):
                            if isinstance(mp, dict):
                                add_addr_port(mp.get("bind"))
                s5 = doc.get("socks5")
                if isinstance(s5, dict) and s5.get("enabled"):
                    add_addr_port(s5.get("bind"))
                cdn = (doc.get("xhttp") or {}).get("cdn") or {}
                if isinstance(cdn, dict) and cdn.get("enabled"):
                    add_addr_port(cdn.get("origin_bind"))
                ipx = doc.get("ipx") or {}
                if isinstance(ipx, dict) and ipx.get("l4_port"):
                    try:
                        busy_ports.add(int(ipx["l4_port"]))
                    except Exception:
                        pass
                tun = doc.get("tun") or {}
                if isinstance(tun, dict):
                    for k in ("local_addr", "remote_addr"):
                        ip_s = str(tun.get(k, "")).split("/")[0].strip()
                        if ip_s:
                            tun_ips.add(ip_s)
                    if tun.get("name"):
                        tun_names.add(str(tun["name"]).strip())
            else:
                for m in re.finditer(r'(?m)^\s*(?:listen|origin_bind):\s*"?([^"\n]+)"?\s*$', txt):
                    add_addr_port(m.group(1))
                for m in re.finditer(r'(?m)^\s*-\s*listen:\s*"?([^"\n]+)"?\s*$', txt):
                    add_addr_port(m.group(1))
                in_l = False
                for ln in txt.splitlines():
                    if re.match(r'^listen:\s*$', ln):
                        in_l = True; continue
                    if in_l:
                        m = re.match(r'^\s+addr:\s*"?([^"\s]+)"?', ln)
                        if m:
                            add_addr_port(m.group(1)); in_l = False
                        elif not ln.startswith((" ", "\t")):
                            in_l = False
                for m in re.finditer(r'(?m)^\s*(?:local_addr|remote_addr):\s*"?(\d+\.\d+\.\d+\.\d+)', txt):
                    tun_ips.add(m.group(1))
                m = re.search(r'(?m)^\s*l4_port:\s*(\d+)', txt)
                if m:
                    busy_ports.add(int(m.group(1)))
                for m in re.finditer(r'(?m)^\s+name:\s*"?([A-Za-z0-9_-]{1,15})"?', txt):
                    tun_names.add(m.group(1))

    try:
        tun_names.update(os.listdir("/sys/class/net"))
    except OSError:
        pass
    try:
        out = subprocess.check_output(["ip", "-4", "route", "show"], stderr=subprocess.DEVNULL, text=True, timeout=2)
        for ln in out.splitlines():
            toks = ln.split()
            if "via" in toks and toks.index("via") + 1 < len(toks):
                tun_ips.add(toks[toks.index("via") + 1])
            if toks and "/" in toks[0]:
                try:
                    routes.append(ipaddress.IPv4Network(toks[0], strict=False))
                except ValueError:
                    pass
    except Exception:
        pass
    try:
        out = subprocess.check_output(["ip", "-4", "-o", "addr", "show"], stderr=subprocess.DEVNULL, text=True, timeout=2)
        for ln in out.splitlines():
            cols = ln.split()
            if len(cols) >= 4:
                tun_ips.add(cols[3].split("/")[0])
                try:
                    routes.append(ipaddress.IPv4Network(cols[3], strict=False))
                except ValueError:
                    pass
    except Exception:
        pass

    return {"ports": busy_ports, "tun_ips": tun_ips, "tun_names": tun_names, "routes": routes}


def _can_bind_both(port):
    for sock_t in (socket.SOCK_STREAM, socket.SOCK_DGRAM):
        try:
            with socket.socket(socket.AF_INET, sock_t) as s:
                s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
                s.bind(("0.0.0.0", port))
        except OSError:
            return False
    return True


def pick_smart_free_port(preferred=None, exclude=None, need_quantum_plus=False, scan=None):
    scan = scan or scan_occupied_resources()
    busy = scan["ports"] | set(exclude or ()) | {22, 80, 443}
    def ok(p):
        if p < 1024 or p > 65535 or p in busy or not _can_bind_both(p):
            return False
        if need_quantum_plus:
            qp = min(65535, p + 10000)
            if qp in busy or not _can_bind_both(qp):
                return False
        return True
    if preferred is not None and ok(int(preferred)):
        return int(preferred)
    hi = 54000 if need_quantum_plus else 61000
    for _ in range(120):
        cand = random.randint(10000, hi)
        if ok(cand):
            return cand
    for cand in range(10000, 65000):
        if ok(cand):
            return cand
    return preferred if preferred is not None else pick_free_tcp_port()


def pick_free_tun_resources(extra_ips=None, extra_names=None, scan=None):
    scan = scan or scan_occupied_resources()
    busy_ips = scan["tun_ips"] | set(extra_ips or ())
    busy_names = scan["tun_names"] | set(extra_names or ())
    routes = scan["routes"]

    def pair_free(a, b):
        if a in busy_ips or b in busy_ips:
            return False
        ia, ib = ipaddress.IPv4Address(a), ipaddress.IPv4Address(b)
        return not any(net.prefixlen >= 8 and (ia in net or ib in net) for net in routes)

    chosen_la, chosen_ra = "10.255.254.1", "10.255.254.2"
    found = False
    for second in (255, 253, 252, 251, 254):
        for third in range(254, 0, -1):
            a, b = f"10.{second}.{third}.1", f"10.{second}.{third}.2"
            if pair_free(a, b):
                chosen_la, chosen_ra = a, b
                found = True
                break
        if found:
            break

    def pick_name(base):
        if base not in busy_names:
            busy_names.add(base)
            return base
        for n in range(1, 999):
            cand = f"dctst{n}"[:15]
            if cand not in busy_names:
                busy_names.add(cand)
                return cand
        return base

    srv_name = pick_name("dctst0")
    # Client and Server live on different hosts, pick distinct safe names
    cli_name = "dctst0" if "dctst0" not in (extra_names or ()) else pick_name("dctstc0")
    return chosen_la, chosen_ra, srv_name, cli_name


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


MAC_RE = re.compile(r"^([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}$")


def resolve_paqet_binary(cli_arg=""):
    cands = []
    if cli_arg:
        cands.append(cli_arg)
    cands.extend([
        "/usr/local/bin/quantom-paqet-x",
        os.path.join(os.path.dirname(os.path.abspath(__file__)), "quantom-paqet-x"),
        shutil.which("quantom-paqet-x") or "",
    ])
    for path in cands:
        if path and os.path.isfile(path) and os.access(path, os.X_OK):
            return path
    return ""


def _parse_neigh_mac(text):
    for line in text.splitlines():
        low = line.lower()
        if "failed" in low or "incomplete" in low:
            continue
        m = re.search(r"\blladdr\s+([0-9a-fA-F]{2}(?::[0-9a-fA-F]{2}){5})\b", line)
        if m:
            mac = m.group(1).lower()
            if mac != "00:00:00:00:00:00":
                return mac
    return ""


def _read_proc_arp_mac(ip_addr, iface):
    try:
        with open("/proc/net/arp", encoding="utf-8") as f:
            lines = f.read().splitlines()[1:]
        for ln in lines:
            cols = ln.split()
            if len(cols) >= 6 and cols[0] == ip_addr and cols[5] == iface:
                mac = cols[3].lower()
                if MAC_RE.match(mac) and mac != "00:00:00:00:00:00":
                    return mac
    except OSError:
        pass
    return ""


def _trigger_arp(ip_addr, iface):
    if not ip_addr:
        return
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.settimeout(0.2)
            s.sendto(b"\x00", (ip_addr, 53))
    except Exception:
        pass
    if shutil.which("ping"):
        try:
            subprocess.run(
                ["ping", "-c", "1", "-W", "1", ip_addr],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=2,
            )
        except Exception:
            pass
    if shutil.which("arping") and iface:
        try:
            subprocess.run(
                ["arping", "-c", "1", "-w", "1", "-I", iface, ip_addr],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=2,
            )
        except Exception:
            pass


def detect_paqet_network(target_ip="1.1.1.1"):
    iface = ""
    local_ip = ""
    gw_ip = ""
    for probe_ip in (target_ip or "1.1.1.1", "1.1.1.1"):
        try:
            out = subprocess.check_output(
                ["ip", "-4", "route", "get", probe_ip],
                stderr=subprocess.DEVNULL,
                text=True,
                timeout=3,
            )
            tokens = out.split()
            if "dev" in tokens:
                idx = tokens.index("dev")
                if idx + 1 < len(tokens):
                    iface = tokens[idx + 1]
            if "src" in tokens:
                idx = tokens.index("src")
                if idx + 1 < len(tokens):
                    local_ip = tokens[idx + 1]
            if "via" in tokens:
                idx = tokens.index("via")
                if idx + 1 < len(tokens):
                    gw_ip = tokens[idx + 1]
            if iface:
                break
        except Exception:
            pass

    if not iface:
        return {"ok": False, "reason": "cannot detect default network interface"}

    if len(iface) > 15:
        return {"ok": False, "reason": f"interface name '{iface}' exceeds 15 chars"}

    try:
        link_out = subprocess.check_output(
            ["ip", "link", "show", "dev", iface],
            stderr=subprocess.DEVNULL,
            text=True,
            timeout=3,
        )
        if "link/ether" not in link_out:
            return {"ok": False, "reason": f"interface {iface} is not Ethernet L2"}
    except Exception:
        return {"ok": False, "reason": f"cannot inspect interface {iface}"}

    if not local_ip:
        try:
            addr_out = subprocess.check_output(
                ["ip", "-4", "-o", "addr", "show", "dev", iface, "scope", "global"],
                stderr=subprocess.DEVNULL,
                text=True,
                timeout=3,
            )
            m = re.search(r"\binet\s+(\d+\.\d+\.\d+\.\d+)/", addr_out)
            if m:
                local_ip = m.group(1)
        except Exception:
            pass

    if not local_ip:
        return {"ok": False, "reason": f"no IPv4 address found on {iface}"}

    arp_target = gw_ip or target_ip
    mac = ""
    if arp_target:
        try:
            nout = subprocess.check_output(
                ["ip", "-4", "neigh", "show", arp_target, "dev", iface],
                stderr=subprocess.DEVNULL,
                text=True,
                timeout=3,
            )
            mac = _parse_neigh_mac(nout)
        except Exception:
            pass
        if not mac:
            _trigger_arp(arp_target, iface)
            try:
                nout = subprocess.check_output(
                    ["ip", "-4", "neigh", "show", arp_target, "dev", iface],
                    stderr=subprocess.DEVNULL,
                    text=True,
                    timeout=3,
                )
                mac = _parse_neigh_mac(nout)
            except Exception:
                pass
        if not mac:
            mac = _read_proc_arp_mac(arp_target, iface)

    if not mac and gw_ip and target_ip and target_ip != gw_ip:
        _trigger_arp(target_ip, iface)
        mac = _read_proc_arp_mac(target_ip, iface)

    if not mac or not MAC_RE.match(mac):
        return {"ok": False, "reason": f"cannot detect gateway MAC on {iface}"}

    return {
        "ok": True,
        "interface": iface,
        "local_ip": local_ip,
        "gateway_ip": gw_ip,
        "router_mac": mac,
    }


def _yaml_scalar(val):
    if isinstance(val, bool):
        return "true" if val else "false"
    if isinstance(val, int):
        return str(val)
    return json.dumps(str(val))


def dump_simple_yaml(obj, indent=0):
    lines = []
    pad = " " * indent
    if isinstance(obj, dict):
        for k, v in obj.items():
            if isinstance(v, dict):
                lines.append(f"{pad}{k}:")
                lines.extend(dump_simple_yaml(v, indent + 2))
            elif isinstance(v, list):
                if not v:
                    lines.append(f"{pad}{k}: []")
                elif all(not isinstance(item, (dict, list)) for item in v):
                    items = ", ".join(_yaml_scalar(item) for item in v)
                    lines.append(f"{pad}{k}: [{items}]")
                else:
                    lines.append(f"{pad}{k}:")
                    for item in v:
                        if isinstance(item, dict):
                            first = True
                            for ik, iv in item.items():
                                prefix = f"{pad}  - " if first else f"{pad}    "
                                first = False
                                if isinstance(iv, (dict, list)):
                                    lines.append(f"{prefix}{ik}:")
                                    lines.extend(dump_simple_yaml(iv, indent + 6))
                                else:
                                    lines.append(f"{prefix}{ik}: {_yaml_scalar(iv)}")
                        else:
                            lines.append(f"{pad}  - {_yaml_scalar(item)}")
            else:
                lines.append(f"{pad}{k}: {_yaml_scalar(v)}")
    return lines


def build_paqet_config(role, ctx):
    """Build paqet YAML config dict.

    DaggerConnect 'server' (Entry/Iran) maps to paqet role='client' (forward listener).
    DaggerConnect 'client' (Exit/Foreign) maps to paqet role='server' (packet listener).
    """
    net_info = ctx["paqet_net"]
    tp = int(ctx["tunnel_port"])
    psk = ctx["psk"]
    kcp_cfg = {
        "mode": "fast",
        "mtu": 1350,
        "rcvwnd": 1024,
        "sndwnd": 512 if role == "server" else 1024,
        "block": "aes-128-gcm",
        "key": psk,
        "smuxbuf": 4194304,
        "streambuf": 2097152,
        "smuxkalive": 2,
        "smuxktimeout": 8,
    }
    if role == "server":
        return {
            "role": "client",
            "log": {"level": "info"},
            "forward": [{
                "listen": f"0.0.0.0:{ctx['map_bind']}",
                "target": f"127.0.0.1:{ctx['map_target']}",
                "protocol": "tcp",
            }],
            "network": {
                "interface": net_info["interface"],
                "ipv4": {
                    "addr": f"{net_info['local_ip']}:0",
                    "router_mac": net_info["router_mac"],
                },
                "tcp": {"local_flag": ["PA"], "remote_flag": ["PA"]},
                "pcap": {"sockbuf": 4194304},
            },
            "server": {"addr": f"{ctx['client_ip']}:{tp}"},
            "transport": {"protocol": "kcp", "conn": 4, "kcp": kcp_cfg},
        }
    return {
        "role": "server",
        "log": {"level": "info"},
        "listen": {"addr": f":{tp}"},
        "network": {
            "interface": net_info["interface"],
            "ipv4": {
                "addr": f"{net_info['local_ip']}:{tp}",
                "router_mac": net_info["router_mac"],
            },
            "tcp": {"local_flag": ["PA"]},
            "pcap": {"sockbuf": 8388608},
        },
        "transport": {"protocol": "kcp", "conn": 1, "kcp": kcp_cfg},
    }


def apply_paqet_iptables(role, tunnel_port, peer_ip=""):
    if not shutil.which("iptables"):
        return []
    tp = str(int(tunnel_port))
    if role == "client":
        rules = [
            ["iptables", "-t", "raw", "PREROUTING", "-p", "tcp", "--dport", tp, "-j", "NOTRACK"],
            ["iptables", "-t", "raw", "OUTPUT", "-p", "tcp", "--sport", tp, "-j", "NOTRACK"],
            ["iptables", "-t", "mangle", "OUTPUT", "-p", "tcp", "--sport", tp, "--tcp-flags", "RST", "RST", "-j", "DROP"],
        ]
    else:
        rules = [
            ["iptables", "-t", "raw", "PREROUTING", "-s", peer_ip, "-p", "tcp", "--sport", tp, "-j", "NOTRACK"],
            ["iptables", "-t", "raw", "OUTPUT", "-d", peer_ip, "-p", "tcp", "--dport", tp, "-j", "NOTRACK"],
            ["iptables", "-t", "mangle", "OUTPUT", "-d", peer_ip, "-p", "tcp", "--dport", tp, "--tcp-flags", "RST", "RST", "-j", "DROP"],
        ]
    added = []
    for base in rules:
        exe, t_flag, table, chain, *rest = base
        chk = [exe, t_flag, table, "-C", chain, *rest]
        if subprocess.run(chk, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0:
            continue
        add = [exe, t_flag, table, "-A", chain, *rest]
        if subprocess.run(add, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0:
            added.append([exe, t_flag, table, "-D", chain, *rest])
    return added


def cleanup_paqet_iptables(undo_cmds):
    for cmd in undo_cmds:
        try:
            subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=3)
        except Exception:
            pass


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
                    "name": ctx.get("srv_tun_name", "dctst0"),
                    "local_addr": ctx.get("tun_la", "10.255.254.1"),
                    "remote_addr": ctx.get("tun_ra", "10.255.254.2"),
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
                "name": ctx.get("cli_tun_name", "dctst0"),
                "local_addr": ctx.get("tun_ra", "10.255.254.2"),
                "remote_addr": ctx.get("tun_la", "10.255.254.1"),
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
    def __init__(self, launcher, workdir, extra_env=None, paqet_bin=""):
        self.launcher = launcher
        self.paqet_bin = paqet_bin
        self.workdir = workdir
        self.extra_env = dict(extra_env or {})
        self.proc = None
        self.log_path = None
        self._iptables_undo = []

    def start(self, config_doc, tag, extra_env=None, is_paqet=False, paqet_role="", tunnel_port=0, peer_ip=""):
        self.stop()
        self.log_path = os.path.join(self.workdir, f"{tag}.log")
        env = os.environ.copy()
        if is_paqet:
            cfg_path = os.path.join(self.workdir, f"{tag}.yaml")
            yaml_text = "\n".join(dump_simple_yaml(config_doc)) + "\n"
            with open(cfg_path, "w", encoding="utf-8") as f:
                f.write(yaml_text)
            os.chmod(cfg_path, 0o600)
            self._iptables_undo = apply_paqet_iptables(paqet_role, tunnel_port, peer_ip)
            cmd = [self.paqet_bin, "run", "-c", cfg_path]
        else:
            cfg_path = os.path.join(self.workdir, f"{tag}.json")
            with open(cfg_path, "w", encoding="utf-8") as f:
                json.dump(config_doc, f, indent=2)
            os.chmod(cfg_path, 0o600)
            env["DC_CHANNEL"] = "offline"
            env["DC_VERSION"] = "v5.0.0"
            if self.extra_env:
                env.update(self.extra_env)
            else:
                env.pop("DC_SERVER_PUBLIC_IP", None)
            cmd = [self.launcher, "-c", cfg_path]
        if extra_env:
            env.update(extra_env)
        logf = open(self.log_path, "w+b")
        self.proc = subprocess.Popen(
            cmd,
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
        ready_markers = (
            "Ready",
            "Connected",
            "server listening for packets",
            "TCP forwarder listening",
            "client IPv4:",
        )
        while time.monotonic() < deadline:
            if not self.is_alive():
                return False
            tail = self.read_log_tail()
            if any(m in tail for m in ready_markers):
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
        err_lines = [
            ln for ln in lines
            if any(k in ln for k in ("[FATAL]", "[ERROR]", "failed to", "encountered an error", "validation failed"))
        ]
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
        if self._iptables_undo:
            cleanup_paqet_iptables(self._iptables_undo)
            self._iptables_undo = []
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
                    progress_mode = len(parts) > 1 and parts[1] == "PROGRESS"
                    total = 0
                    last_report = time.monotonic()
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
                        if progress_mode:
                            now = time.monotonic()
                            if now - last_report >= 0.15:
                                try:
                                    self.request.sendall(f"P {total}\n".encode("ascii"))
                                except OSError:
                                    break
                                last_report = now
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
    max_down_wait = max(12.0, stream_secs + 10.0)

    def run_down(idx):
        sock = None
        try:
            sock = socket.create_connection((host, port), timeout=5.0)
            sock.settimeout(6.5)
            sock.sendall(f"DOWN {stream_secs:.2f}\n".encode("ascii"))
            while time.monotonic() - t_down0 < max_down_wait:
                buf = sock.recv(65536)
                if not buf:
                    break
                down_bytes[idx] += len(buf)
        except Exception:
            down_errs[idx] += 1
        finally:
            if sock is not None:
                try:
                    sock.close()
                except OSError:
                    pass

    t_down0 = time.monotonic()
    threads = [threading.Thread(target=run_down, args=(i,), daemon=True) for i in range(streams)]
    for th in threads:
        th.start()
    down_join_deadline = t_down0 + max_down_wait + 2.0
    for th in threads:
        th.join(timeout=max(0.05, down_join_deadline - time.monotonic()))
    t_down = max(0.2, time.monotonic() - t_down0)
    total_down = sum(down_bytes)
    down_mbps = round((total_down * 8.0) / (t_down * 1_000_000.0), 2)

    # 4. Upload speed (Server -> Client, parallel streams; counts only peer-confirmed bytes)
    up_bytes = [0] * streams
    up_errs = [0] * streams
    max_up_wait = max(14.0, stream_secs + 12.0)

    def run_up(idx):
        sock = None
        confirmed = 0
        try:
            sock = socket.create_connection((host, port), timeout=5.0)
            sock.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
            sock.settimeout(max(8.0, stream_secs + 5.0))
            sock.sendall(b"UP PROGRESS\n")
            frame = struct.pack("!I", len(CHUNK_64K)) + CHUNK_64K
            end_at = time.monotonic() + stream_secs
            while time.monotonic() < end_at:
                sock.sendall(frame)
            sock.sendall(struct.pack("!I", 0))

            resp_buf = b""
            last_progress = time.monotonic()
            sock.settimeout(1.0)
            got_final = False
            while True:
                now = time.monotonic()
                if now - t_up0 >= max_up_wait:
                    if confirmed == 0:
                        up_errs[idx] += 1
                    break
                if now - last_progress >= 6.5:
                    up_errs[idx] += 1
                    break
                try:
                    part = sock.recv(1024)
                except socket.timeout:
                    continue
                if not part:
                    if not got_final:
                        up_errs[idx] += 1
                    break
                resp_buf += part
                while b"\n" in resp_buf:
                    raw_line, resp_buf = resp_buf.split(b"\n", 1)
                    line = raw_line.decode("ascii", errors="replace").strip()
                    if line.startswith("P "):
                        try:
                            val = int(line[2:])
                            if val > confirmed:
                                confirmed = val
                                last_progress = time.monotonic()
                        except ValueError:
                            pass
                    elif line.startswith("RECEIVED "):
                        try:
                            confirmed = max(confirmed, int(line[9:]))
                        except ValueError:
                            pass
                        got_final = True
                        break
                if got_final:
                    break
            up_bytes[idx] = confirmed
        except Exception:
            up_bytes[idx] = confirmed
            up_errs[idx] += 1
        finally:
            if sock is not None:
                try:
                    sock.close()
                except OSError:
                    pass

    t_up0 = time.monotonic()
    threads = [threading.Thread(target=run_up, args=(i,), daemon=True) for i in range(streams)]
    for th in threads:
        th.start()
    up_join_deadline = t_up0 + max_up_wait + 2.0
    for th in threads:
        th.join(timeout=max(0.05, up_join_deadline - time.monotonic()))
    t_up = max(0.2, time.monotonic() - t_up0)
    total_up = sum(up_bytes)
    up_mbps = round((total_up * 8.0) / (t_up * 1_000_000.0), 2)

    ok = total_down > 0 and total_up > 0
    res = {
        "ok": ok,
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
    if not ok:
        if total_down == 0 and total_up == 0:
            res["error"] = "no tunnel throughput (0 bytes received)"
        elif total_down == 0:
            res["error"] = "download stalled (0 bytes received)"
        else:
            res["error"] = "upload stalled (0 bytes confirmed by peer)"
    return res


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
    col_widths = [16, 6, 5, 8, 7, 7, 6]
    inner_w = sum(col_widths) + (len(col_widths) * 2) + (len(col_widths) - 1)
    box_w = inner_w + 2

    def tbl_border(left, mid, right):
        segs = [B_H * (cw + 2) for cw in col_widths]
        cprint(f"  {C_BORDER}{left}{mid.join(segs)}{right}{NC}")

    def tbl_row(cells):
        parts = [f" {pad_vis(cells[i], col_widths[i])} " for i in range(len(col_widths))]
        sep = f"{C_BORDER}{B_V}{NC}"
        cprint(f"  {C_BORDER}{B_V}{NC}{sep.join(parts)}{C_BORDER}{B_V}{NC}")

    def tbl_msg_row(col0, col1, msg_text):
        span_w = sum(col_widths[2:]) + (len(col_widths) - 3) * 3
        sep = f"{C_BORDER}{B_V}{NC}"
        p0 = f" {pad_vis(col0, col_widths[0])} "
        p1 = f" {pad_vis(col1, col_widths[1])} "
        p2 = f" {pad_vis(msg_text, span_w)} "
        cprint(f"  {C_BORDER}{B_V}{NC}{p0}{sep}{p1}{sep}{p2}{C_BORDER}{B_V}{NC}")

    cprint("")
    box_top("DAGGER TUNNEL - REAL END-TO-END TUNNEL REPORT", "v5.0.0", width=box_w)
    box_bottom(width=box_w)
    tbl_border(B_TL, B_T_DN, B_TR)
    tbl_row([
        f"{C_TITLE}{'Transport':<16}{NC}",
        f"{C_TITLE}{'Status':<6}{NC}",
        f"{C_TITLE}{'Conn':>5}{NC}",
        f"{C_TITLE}{'Ping/Jit':>8}{NC}",
        f"{C_TITLE}{'Down Mb':>7}{NC}",
        f"{C_TITLE}{'Up Mb':>7}{NC}",
        f"{C_TITLE}{'Score':>6}{NC}",
    ])
    tbl_border(B_LT, B_CROSS, B_RT)

    ranked = []
    for item in results:
        if not item.get("skipped") and item.get("ok"):
            sc = score_result(item)
            item["score"] = sc
            ranked.append(item)
    best_label = max(ranked, key=lambda x: x["score"])["label"] if ranked else ""

    for item in results:
        name = item["label"]
        if len(name) > 16:
            name = name[:14] + ".."
        if item.get("skipped"):
            reason = item.get("reason", "")
            if len(reason) > 45:
                reason = reason[:42] + "..."
            tbl_msg_row(
                f"{C_MUTED}{name:<16}{NC}",
                f"{C_WARN}{S_WARN} SKIP{NC}",
                f"{C_MUTED}{reason}{NC}",
            )
            continue
        if not item.get("ok"):
            reason = item.get("error", "failed")
            if len(reason) > 45:
                reason = reason[:42] + "..."
            tbl_msg_row(
                f"{C_WHITE}{name:<16}{NC}",
                f"{C_ERR}{S_ERR} FAIL{NC}",
                f"{C_ERR}{reason}{NC}",
            )
            continue
        sc = item["score"]
        is_best = item["label"] == best_label
        if is_best:
            b_name = item["label"][:12] + ".." if len(item["label"]) > 14 else item["label"]
            name_col = f"{C_GOLD}{S_STAR} {b_name:<14}{NC}"
        else:
            name_col = f"{C_WHITE}{name:<16}{NC}"
        pj = f"{item['avg_ms']:.0f}/{item['jitter_ms']:.0f}ms"
        conn_s = f"{item['connect_ms']:.0f}ms"
        dn_s = f"{item['down_mbps']:.1f}"
        up_s = f"{item['up_mbps']:.1f}"
        sc_s = f"{sc:.1f}"
        tbl_row([
            name_col,
            f"{C_OK}{S_OK} OK{NC}",
            f"{C_MUTED}{conn_s:>5}{NC}",
            f"{C_ACCENT}{pj:>8}{NC}",
            f"{C_OK}{dn_s:>7}{NC}",
            f"{C_ACCENT2}{up_s:>7}{NC}",
            f"{C_GOLD if is_best else C_WHITE}{sc_s:>6}{NC}",
        ])

    tbl_border(B_BL, B_T_UP, B_BR)
    cprint("")
    summary = {}
    if ranked:
        ranked.sort(key=lambda x: x["score"], reverse=True)
        best = ranked[0]
        fastest = max(ranked, key=lambda x: x["down_mbps"] + x["up_mbps"])
        lowest_lat = min(ranked, key=lambda x: x["avg_ms"] + x["jitter_ms"] * 2.0)
        summary = {"best": best, "fastest": fastest, "gaming": lowest_lat, "ranked": ranked}

        box_top("Recommendations", f"{len(ranked)} passed", width=box_w)
        box_line(
            f"{C_OK}{S_STAR} BEST  {NC}{C_BORDER}:{NC} {C_GOLD}{best['label']:<15}{NC} "
            f"{C_MUTED}D:{C_OK}{best['down_mbps']}{C_MUTED} U:{C_ACCENT2}{best['up_mbps']} Mb{C_MUTED} | {C_ACCENT}{best['avg_ms']}ms{C_MUTED} | Jit {best['jitter_ms']}ms{NC}",
            width=box_w,
        )
        if fastest["label"] != best["label"]:
            box_line(
                f"{C_ACCENT}{S_DIA} SPEED {NC}{C_BORDER}:{NC} {C_WHITE}{fastest['label']:<15}{NC} "
                f"{C_MUTED}Down {C_OK}{fastest['down_mbps']} Mbps{C_MUTED} | Up {C_ACCENT2}{fastest['up_mbps']} Mbps{NC}",
                width=box_w,
            )
        if lowest_lat["label"] != best["label"]:
            box_line(
                f"{C_ACCENT2}{S_DIA} GAMING{NC}{C_BORDER}:{NC} {C_WHITE}{lowest_lat['label']:<15}{NC} "
                f"{C_MUTED}Ping {C_ACCENT}{lowest_lat['avg_ms']} ms{C_MUTED} | Jitter {lowest_lat['jitter_ms']} ms{NC}",
                width=box_w,
            )
        box_bottom(width=box_w)
    else:
        box_top("No Direct Transport Succeeded", "Diagnostics", width=box_w)
        box_line(f"{C_ERR}{S_ERR} All tested transports failed to pass traffic.{NC}", width=box_w)
        box_sep(width=box_w)
        box_line(f"{C_WARN}Possible causes:{NC}", width=box_w)
        box_line("  1) Firewall / cloud panel blocks the tunnel port or protocol.", width=box_w)
        box_line("  2) Severe filtering - try Server on Foreign VPS & Client on Iran,", width=box_w)
        box_line("     or enable xhttps via Cloudflare CDN.", width=box_w)
        box_bottom(width=box_w)
    cprint("")
    return summary


# --- Server Controller ---
def run_server_mode(args):
    workdir = tempfile.mkdtemp(prefix="dc-test-srv-")
    os.chmod(workdir, 0o700)
    udp_stop = threading.Event()
    server_local_ip = detect_local_ipv4("1.1.1.1")
    server_pub_ip = resolve_server_public_ip(args.ip, server_local_ip)
    paqet_bin = resolve_paqet_binary(getattr(args, "paqet", ""))
    runner = CoreRunner(args.launcher, workdir, extra_env={"DC_SERVER_PUBLIC_IP": server_pub_ip}, paqet_bin=paqet_bin)
    srv_ip6 = detect_global_ipv6()
    psk = secrets.token_hex(32)
    token = secrets.token_hex(12)
    cert, key = generate_self_signed_cert(workdir)
    srv_scan = scan_occupied_resources()
    smart_ctrl = pick_smart_free_port(args.ctrl_port, scan=srv_scan)
    if smart_ctrl != args.ctrl_port:
        cprint(f"{YELLOW}  ! Control port {args.ctrl_port} busy — switched to free port {smart_ctrl}{NC}")
        args.ctrl_port = smart_ctrl
    smart_tp = pick_smart_free_port(args.tunnel_port, exclude={args.ctrl_port}, need_quantum_plus=True, scan=srv_scan)
    if smart_tp != args.tunnel_port:
        cprint(f"{YELLOW}  ! Tunnel port {args.tunnel_port} busy — switched to free port {smart_tp}{NC}")
        args.tunnel_port = smart_tp

    done_event = threading.Event()
    lock = threading.Lock()
    state = {"map_bind": None, "map_target": None, "spec": None, "client_ip": "", "server_local_ip": server_local_ip, "cf_cfg": None, "tun_la": "10.255.254.1", "tun_ra": "10.255.254.2"}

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
                    if spec["transport"] == "quantom-paqet-x":
                        if not paqet_bin:
                            cprint(f"  [{data.get('idx', '?')}/{data.get('total', '?')}] Server skipping {spec['label']} (quantom-paqet-x binary missing)")
                            return self._reply(200, {"ok": False, "skipped": True, "reason": "quantom-paqet-x binary missing on server"})
                        paqet_net = detect_paqet_network(cli_ip)
                        if not paqet_net.get("ok"):
                            reason = paqet_net.get("reason", "network detection failed")
                            cprint(f"  [{data.get('idx', '?')}/{data.get('total', '?')}] Server skipping {spec['label']} ({reason})")
                            return self._reply(200, {"ok": False, "skipped": True, "reason": f"server: {reason}"})
                    tun_la, tun_ra, srv_tun_name, cli_tun_name = pick_free_tun_resources(
                        extra_ips=data.get("client_busy_tun_ips"),
                        extra_names=data.get("client_busy_ifaces"),
                    )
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
                        "tun_la": tun_la,
                        "tun_ra": tun_ra,
                        "srv_tun_name": srv_tun_name,
                        "cli_tun_name": cli_tun_name,
                    }
                    if spec["transport"] == "quantom-paqet-x":
                        ctx["paqet_net"] = paqet_net
                        cfg = build_paqet_config("server", ctx)
                        cprint(f"  [{data.get('idx', '?')}/{data.get('total', '?')}] Server starting: {BOLD}{spec['label']}{NC} ...", end="")
                        runner.start(cfg, f"srv-{spec['id']}", is_paqet=True, paqet_role="server", tunnel_port=args.tunnel_port, peer_ip=cli_ip)
                    else:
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
                    state["tun_la"] = tun_la
                    state["tun_ra"] = tun_ra
                    return self._reply(200, {"ok": True, "map_bind": map_bind, "tun_la": tun_la, "tun_ra": tun_ra, "cli_tun_name": cli_tun_name})

            if self.path == "/probe_tunnel":
                with lock:
                    if not runner.is_alive():
                        err = runner.read_error_summary() or "server core stopped"
                        runner.stop()
                        cprint(f" {RED}FAIL{NC} ({err})")
                        return self._reply(200, {"ok": False, "error": f"server: {err}"})
                    targets = [("127.0.0.1", state["map_bind"])]
                    if state["spec"] and state["spec"]["transport"] == "tun":
                        targets.append((state.get("tun_ra", "10.255.254.2"), state["map_target"]))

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
    box_top("DAGGER TUNNEL — Server Test Listener Ready", "Option 11")
    box_kv("Server IPv4", args.ip, C_ACCENT, 14)
    if srv_ip6:
        box_kv("Server IPv6", srv_ip6, C_ACCENT2, 14)
    box_kv("Control Port", f"TCP/UDP {args.ctrl_port}", C_WHITE, 14)
    box_kv("Tunnel Port", f"{args.tunnel_port} (quantum/nova: {args.tunnel_port}..{args.tunnel_port + 256})", C_GOLD, 14)
    box_kv("Extra Ports", f"quantum+ UDP {min(65535, args.tunnel_port + 10000)} | paqet-x TCP {args.tunnel_port} raw", C_MUTED, 14)
    box_bottom()
    cprint("")
    accent_bar("Copy Test Link & Paste on Client (Option 11 -> 2)")
    cprint(f"  {C_WHITE}{link}{NC}")
    accent_bar()
    cprint("")
    cprint(f"  {C_WARN}{S_PTR} Waiting for Client to connect... (Press Ctrl+C to cancel){NC}")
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
        {"id": "quantom-paqet-x", "label": "quantom-paqet-x", "transport": "quantom-paqet-x"},
    ]
    if has_ipv6:
        suite.append({"id": "dc6", "label": "dc6 (IPv6)", "transport": "dc6"})
    else:
        suite.append({"id": "dc6", "label": "dc6 (IPv6)", "transport": "dc6", "skip_reason": "no global IPv6 on both hosts"})
    if cf_cfg:
        suite.append({"id": "xhttps-cdn", "label": "xhttps (CF CDN)", "transport": "xhttps", "cf": cf_cfg})
    return suite


def pick_protocols_tui(include_cf=False, test_mode="full"):
    """Interactive keyboard checklist on /dev/tty to select 1 or more protocols."""
    import select
    import termios
    import tty

    cf_cfg = {"host": "", "port": 443, "edge_ip": ""} if include_cf else None
    items = build_test_suite(True, cf_cfg)
    selected = [False] * len(items)
    cursor = 0  # 0..len(items)-1 = protocols, len(items) = OK button, len(items)+1 = Cancel
    scroll_offset = 0
    warn_msg = ""

    close_r = False
    tty_w = None
    try:
        tty_r = os.open("/dev/tty", os.O_RDONLY)
        tty_w = open("/dev/tty", "w", encoding="utf-8", errors="replace", buffering=1)
        close_r = True
    except OSError:
        tty_r = sys.stdin.fileno()
        tty_w = sys.stderr

    use_color = os.isatty(tty_r) and os.environ.get("TERM") != "dumb" and "NO_COLOR" not in os.environ
    use_256 = use_color and ("256color" in os.environ.get("TERM", "") or bool(os.environ.get("COLORTERM")))
    c_bold = "\033[1m" if use_color else ""
    c_dim = "\033[2m" if use_color else ""
    c_green = ("\033[38;5;82m" if use_256 else "\033[1;32m") if use_color else ""
    c_yellow = ("\033[38;5;220m" if use_256 else "\033[1;33m") if use_color else ""
    c_cyan = ("\033[38;5;45m" if use_256 else "\033[1;36m") if use_color else ""
    c_violet = ("\033[38;5;141m" if use_256 else "\033[1;35m") if use_color else ""
    c_border = ("\033[38;5;60m" if use_256 else "\033[0;36m") if use_color else ""
    c_white = ("\033[1;38;5;255m" if use_256 else "\033[1;37m") if use_color else ""
    c_red = ("\033[38;5;196m" if use_256 else "\033[1;31m") if use_color else ""
    c_nc = "\033[0m" if use_color else ""

    tty_enc = (getattr(tty_w, "encoding", None) or "").lower()
    use_u8 = "utf" in tty_enc
    chk_mark = "✓" if use_u8 else "x"
    b_tl, b_tr, b_bl, b_br = ("╭", "╮", "╰", "╯") if use_u8 else ("+", "+", "+", "+")
    b_h, b_v, b_lt, b_rt = ("─", "│", "├", "┤") if use_u8 else ("-", "|", "+", "+")
    ptr_sym = "▸" if use_u8 else ">"
    dia_sym = "◆" if use_u8 else "*"
    up_sym = "▲" if use_u8 else "^"
    dn_sym = "▼" if use_u8 else "v"

    def proto_tag(spec):
        tr = spec["transport"]
        if spec.get("cf"):
            return "CF CDN"
        if spec.get("dcpi"):
            return "L3 DCPI"
        if tr == "tun":
            return f"L3 {spec.get('tun_profile', 'ipx')}"
        if tr in ("quantum", "quantum+", "quantum-gaming", "nova"):
            return "anti-DPI"
        if tr == "quantom-paqet-x":
            return "KCP/pcap"
        if tr == "dc6":
            return "IPv6"
        if tr in ("wss", "https", "xhttps"):
            return "TLS"
        return "stream"

    def read_key():
        ch = os.read(tty_r, 1)
        if not ch:
            return "QUIT"
        if ch == b"\x03":
            raise KeyboardInterrupt
        if ch in (b"\r", b"\n"):
            return "ENTER"
        if ch == b" ":
            return "SPACE"
        if ch in (b"a", b"A"):
            return "ALL"
        if ch in (b"q", b"Q"):
            return "QUIT"
        if ch in (b"k", b"K", b"w", b"W"):
            return "UP"
        if ch in (b"j", b"J", b"s", b"S"):
            return "DOWN"
        if ch == b"\x1b":
            r, _, _ = select.select([tty_r], [], [], 0.05)
            if not r:
                return "QUIT"
            seq = os.read(tty_r, 1)
            if seq in (b"[", b"O"):
                r2, _, _ = select.select([tty_r], [], [], 0.05)
                if not r2:
                    return "NONE"
                code = os.read(tty_r, 1)
                if code == b"A":
                    return "UP"
                if code == b"B":
                    return "DOWN"
                if code == b"C":
                    return "RIGHT"
                if code == b"D":
                    return "LEFT"
                if code == b"H":
                    return "HOME"
                if code == b"F":
                    return "END"
                # Consume any trailing tilde/modifier bytes (e.g. \x1b[1~)
                while select.select([tty_r], [], [], 0.01)[0]:
                    extra = os.read(tty_r, 1)
                    if extra.isalpha() or extra == b"~":
                        break
            return "NONE"
        return "NONE"

    def render():
        nonlocal scroll_offset
        term_size = shutil.get_terminal_size((80, 24))
        box_w = min(76, max(64, term_size.columns - 4))
        inner_w = box_w - 4
        max_visible = max(6, min(len(items), term_size.lines - 13))
        if cursor < len(items):
            if cursor < scroll_offset:
                scroll_offset = cursor
            elif cursor >= scroll_offset + max_visible:
                scroll_offset = cursor - max_visible + 1

        def tui_line(content):
            pad = max(0, inner_w - len(ANSI_RE.sub("", content)))
            return f"  {c_border}{b_v}{c_nc} {content}{' ' * pad} {c_border}{b_v}{c_nc}"

        sel_count = sum(1 for v in selected if v)
        title_txt = f" {dia_sym} DAGGER TUNNEL — Custom Test ({test_mode.upper()}) "
        badge_txt = f" @CyberPatcher "
        top_fill = max(1, (box_w - 2) - 3 - len(title_txt) - len(badge_txt))
        lines = [
            f"\033[H\033[J",
            f"  {c_border}{b_tl}{b_h * 2}{c_cyan}{c_bold}{title_txt}{c_border}{b_h * top_fill}{c_violet}{badge_txt}{c_border}{b_h}{b_tr}{c_nc}",
            tui_line(f"{c_dim}Arrows/WS: Move  |  Space/Enter: Toggle  |  A: All  |  Q: Cancel{c_nc}"),
            f"  {c_border}{b_lt}{b_h * (box_w - 2)}{b_rt}{c_nc}",
        ]
        if scroll_offset > 0:
            lines.append(tui_line(f"  {c_dim}{up_sym} ({scroll_offset} more above){c_nc}"))
        else:
            lines.append(tui_line(""))

        end_idx = min(len(items), scroll_offset + max_visible)
        for idx in range(scroll_offset, end_idx):
            is_cur = idx == cursor
            is_sel = selected[idx]
            ptr = f"{c_cyan}{c_bold}{ptr_sym}{c_nc}" if is_cur else " "
            box = f"{c_green}{c_bold}[{chk_mark}]{c_nc}" if is_sel else f"{c_dim}[ ]{c_nc}"
            lbl = items[idx]["label"]
            tag = proto_tag(items[idx])
            if is_cur:
                lbl_fmt = f"{c_bold}{c_cyan}{lbl:<20}{c_nc}"
                tag_fmt = f"{c_yellow}[{tag}]{c_nc}"
            elif is_sel:
                lbl_fmt = f"{c_green}{lbl:<20}{c_nc}"
                tag_fmt = f"{c_dim}[{tag}]{c_nc}"
            else:
                lbl_fmt = f"{c_white}{lbl:<20}{c_nc}"
                tag_fmt = f"{c_dim}[{tag}]{c_nc}"
            lines.append(tui_line(f" {ptr} {box} {c_dim}{idx + 1:2d}.{c_nc} {lbl_fmt} {tag_fmt}"))

        rem = len(items) - end_idx
        if rem > 0:
            lines.append(tui_line(f"  {c_dim}{dn_sym} ({rem} more below){c_nc}"))
        else:
            lines.append(tui_line(""))

        lines.append(f"  {c_border}{b_lt}{b_h * (box_w - 2)}{b_rt}{c_nc}")
        status_line = f"Selected: {c_yellow}{c_bold}{sel_count}/{len(items)}{c_nc}"
        if warn_msg:
            status_line += f"   {c_red}{c_bold}{warn_msg}{c_nc}"
        lines.append(tui_line(status_line))

        ok_label = f"[ {chk_mark} OK — Run {sel_count} ({test_mode}) ]"
        cancel_label = "[ Cancel ]"
        if cursor == len(items):
            ok_fmt = f"{c_green}{c_bold}{ptr_sym} {ok_label} {c_nc}"
        elif sel_count > 0:
            ok_fmt = f"{c_green}  {ok_label}  {c_nc}"
        else:
            ok_fmt = f"{c_dim}  {ok_label}  {c_nc}"

        if cursor == len(items) + 1:
            cancel_fmt = f"{c_red}{c_bold}{ptr_sym} {cancel_label} {c_nc}"
        else:
            cancel_fmt = f"{c_dim}  {cancel_label}  {c_nc}"

        lines.append(tui_line(f"{ok_fmt}    {cancel_fmt}"))
        lines.append(f"  {c_border}{b_bl}{b_h * (box_w - 2)}{b_br}{c_nc}")
        tty_w.write("\n".join(lines))
        tty_w.flush()

    old_attrs = termios.tcgetattr(tty_r)
    total_rows = len(items) + 2
    try:
        tty.setcbreak(tty_r)
        tty_w.write("\033[?1049h\033[?25l")
        tty_w.flush()
        while True:
            render()
            key = read_key()
            warn_msg = ""
            if key == "UP":
                cursor = (cursor - 1) % total_rows
            elif key == "DOWN":
                cursor = (cursor + 1) % total_rows
            elif key == "RIGHT":
                if cursor == len(items):
                    cursor = len(items) + 1
            elif key == "LEFT":
                if cursor == len(items) + 1:
                    cursor = len(items)
            elif key == "HOME":
                cursor = 0
            elif key == "END":
                cursor = len(items)
            elif key == "ALL":
                target_state = not all(selected)
                selected = [target_state] * len(items)
            elif key in ("SPACE", "ENTER"):
                if cursor < len(items):
                    selected[cursor] = not selected[cursor]
                elif cursor == len(items):
                    chosen = [items[i]["id"] for i, ok in enumerate(selected) if ok]
                    if chosen:
                        return chosen
                    warn_msg = "Select at least 1 protocol first!"
                else:
                    return None
            elif key == "QUIT":
                return None
    finally:
        try:
            termios.tcsetattr(tty_r, termios.TCSADRAIN, old_attrs)
        except Exception:
            pass
        try:
            tty_w.write("\033[?25h\033[?1049l")
            tty_w.flush()
        except Exception:
            pass
        if close_r:
            try:
                os.close(tty_r)
            except OSError:
                pass
            try:
                tty_w.close()
            except Exception:
                pass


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

    cprint(f"  {C_OK}{S_OK}  Control channel connected!{NC} {C_MUTED}(Client seen as {seen_cli_ip}){NC}")
    cprint("")
    icmp_res = measure_icmp_ping(srv_ip)
    udp_res = measure_direct_udp(srv_ip, ctrl_port, token)
    box_top(f"Pre-flight Baseline ({srv_ip})", f"{args.mode} mode")
    icmp_col = C_OK if icmp_res["ok"] else C_ERR
    udp_col = C_OK if udp_res["ok"] else C_ERR
    v6_col = C_OK if has_ipv6 else C_MUTED
    box_kv("ICMP Ping", f"{'OK' if icmp_res['ok'] else 'FAIL'} (avg {icmp_res['avg']}, {icmp_res['loss']})", icmp_col, 14)
    box_kv("Direct UDP", f"{'OK' if udp_res['ok'] else 'FAIL'} (port {ctrl_port}, loss {udp_res['loss_pct']}%)", udp_col, 14)
    box_kv("IPv6 Ready", "YES" if has_ipv6 else "NO", v6_col, 14)
    box_bottom()
    cprint("")

    is_quick = args.mode == "quick"
    ping_count = 8 if is_quick else 15
    stream_secs = 1.6 if is_quick else 3.5
    streams = 2 if is_quick else 4

    cf_cfg = None
    cli_scan = scan_occupied_resources()
    if args.cf_domain and args.cf_edge_ip:
        smart_orig = pick_smart_free_port(args.cf_origin_port, scan=cli_scan)
        if smart_orig != args.cf_origin_port:
            cprint(f"{YELLOW}  ! CF origin port {args.cf_origin_port} busy — using {smart_orig}{NC}")
        cf_cfg = {
            "host": args.cf_domain,
            "port": args.cf_port,
            "edge_ip": args.cf_edge_ip,
            "origin_port": smart_orig,
        }

    paqet_bin = resolve_paqet_binary(getattr(args, "paqet", ""))
    suite = build_test_suite(has_ipv6, cf_cfg)
    only_raw = getattr(args, "only", "")
    if only_raw:
        only_ids = [x.strip() for x in only_raw.split(",") if x.strip()]
        only_set = set(only_ids)
        suite = [s for s in suite if s["id"] in only_set]
        if not suite:
            cprint(f"{RED}  No matching protocols selected ({only_raw}).{NC}")
            sys.exit(1)
        cprint(f"  {CYAN}Custom {args.mode} test ({len(suite)}):{NC} {', '.join(s['label'] for s in suite)}")
        cprint("")
    total = len(suite)
    workdir = tempfile.mkdtemp(prefix="dc-test-cli-")
    os.chmod(workdir, 0o700)
    runner = CoreRunner(args.launcher, workdir, paqet_bin=paqet_bin)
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
            paqet_net = None
            if spec["transport"] == "quantom-paqet-x":
                if not paqet_bin:
                    cprint(f"  [{idx:2d}/{total}] {label:<18} -> {YELLOW}SKIP{NC} (quantom-paqet-x binary missing on client)")
                    results.append({"label": label, "skipped": True, "reason": "quantom-paqet-x binary missing on client"})
                    continue
                paqet_net = detect_paqet_network(srv_ip)
                if not paqet_net.get("ok"):
                    reason = paqet_net.get("reason", "network detection failed")
                    cprint(f"  [{idx:2d}/{total}] {label:<18} -> {YELLOW}SKIP{NC} ({reason})")
                    results.append({"label": label, "skipped": True, "reason": f"client: {reason}"})
                    continue

            cprint(f"  [{idx:2d}/{total}] Testing {BOLD}{label:<16}{NC} ...", end="")
            try:
                srv_resp = api_call(
                    base_url,
                    "/start_server",
                    token,
                    method="POST",
                    payload={
                        "spec": spec,
                        "map_target": echo_port,
                        "client_ip": seen_cli_ip,
                        "idx": idx,
                        "total": total,
                        "client_busy_tun_ips": sorted(cli_scan["tun_ips"]),
                        "client_busy_ifaces": sorted(cli_scan["tun_names"]),
                    },
                    timeout=20,
                )
            except Exception as exc:
                cprint(f" {RED}FAIL{NC} (control error: {exc})")
                results.append({"label": label, "ok": False, "error": f"control error: {exc}"})
                continue

            if not srv_resp.get("ok"):
                if srv_resp.get("skipped"):
                    reason = srv_resp.get("reason", "skipped by server")
                    cprint(f" {YELLOW}SKIP{NC} ({reason})")
                    results.append({"label": label, "skipped": True, "reason": reason})
                    continue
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
                "tun_la": srv_resp.get("tun_la", "10.255.254.1"),
                "tun_ra": srv_resp.get("tun_ra", "10.255.254.2"),
                "cli_tun_name": srv_resp.get("cli_tun_name", "dctst0"),
            }
            if spec["transport"] == "quantom-paqet-x":
                ctx["paqet_net"] = paqet_net
                cfg = build_paqet_config("client", ctx)
                runner.start(cfg, f"cli-{spec['id']}", is_paqet=True, paqet_role="client", tunnel_port=tunnel_port)
            else:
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
                    timeout=int(stream_secs * 3 + 55),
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
    ps.add_argument("--paqet", default="")

    pc = sub.add_parser("client")
    pc.add_argument("--launcher", required=True)
    pc.add_argument("--link", required=True)
    pc.add_argument("--mode", choices=["full", "quick"], default="full")
    pc.add_argument("--only", default="")
    pc.add_argument("--paqet", default="")
    pc.add_argument("--cf-domain", default="")
    pc.add_argument("--cf-port", type=int, default=443)
    pc.add_argument("--cf-edge-ip", default="")
    pc.add_argument("--cf-origin-port", type=int, default=8443)

    pp = sub.add_parser("pick")
    pp.add_argument("--with-cf", action="store_true")
    pp.add_argument("--mode", choices=["full", "quick"], default="full")

    args = p.parse_args()
    if args.cmd == "server":
        run_server_mode(args)
    elif args.cmd == "pick":
        try:
            chosen = pick_protocols_tui(include_cf=args.with_cf, test_mode=args.mode)
        except KeyboardInterrupt:
            sys.exit(130)
        if not chosen:
            sys.exit(2)
        print(",".join(chosen))
    else:
        run_client_mode(args)


if __name__ == "__main__":
    main()
