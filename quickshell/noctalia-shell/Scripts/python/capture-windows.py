#!/usr/bin/env python3
"""Capture downscaled window preview BMPs via Wayland ext-image-copy-capture."""

import array
import json
import mmap
import os
import socket
import struct
import sys
import time

WL_SHM_ARGB8888 = 0
WL_SHM_XRGB8888 = 1


def _pack_str(text: str) -> bytes:
    raw = text.encode("utf-8") + b"\x00"
    pad = (-len(raw)) & 3
    return struct.pack("<I", len(raw)) + raw + (b"\x00" * pad)


class WaylandClient:
    def __init__(self) -> None:
        runtime_dir = os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}"
        display = os.environ.get("WAYLAND_DISPLAY") or "wayland-0"
        sock_path = display if os.path.isabs(display) else os.path.join(runtime_dir, display)
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.settimeout(1.0)
        self.sock.connect(sock_path)
        self.next_id = 2
        self.buf = b""
        self.handlers = {}

    def close(self) -> None:
        try:
            self.sock.close()
        except OSError:
            pass

    def new_id(self) -> int:
        oid = self.next_id
        self.next_id += 1
        return oid

    def send(self, oid: int, op: int, payload: bytes = b"", fds=None) -> None:
        header = struct.pack("<II", oid, ((8 + len(payload)) << 16) | op)
        msg = header + payload
        if fds:
            self.sock.sendmsg([msg], [(socket.SOL_SOCKET, socket.SCM_RIGHTS, array.array("i", fds))])
        else:
            self.sock.sendall(msg)

    def recv_until(self, done_fn, timeout: float = 1.0) -> None:
        deadline = time.monotonic() + timeout
        while not done_fn() and time.monotonic() < deadline:
            try:
                chunk = self.sock.recv(65536)
                if not chunk:
                    break
                self.buf += chunk
            except socket.timeout:
                break

            while len(self.buf) >= 8:
                oid, size_op = struct.unpack_from("<II", self.buf, 0)
                size = size_op >> 16
                op = size_op & 0xFFFF
                if size < 8 or len(self.buf) < size:
                    break
                payload = self.buf[8:size]
                self.buf = self.buf[size:]
                handler = self.handlers.get(oid)
                if handler is not None:
                    handler(op, payload)


def _write_bmp_downscaled(out_path: str, fd: int, bsize: int, w: int, h: int, target_w: int = 380) -> None:
    step = max(1, (w + (target_w // 2)) // target_w)
    dw = len(range(0, w, step))
    dh = len(range(0, h, step))
    pix_bytes = dw * dh * 4

    hdr = (
        struct.pack("<2sIHHI", b"BM", 54 + pix_bytes, 0, 0, 54)
        + struct.pack("<IiiHHIIiiII", 40, dw, -dh, 1, 32, 0, pix_bytes, 2835, 2835, 0, 0)
    )
    out = bytearray(54 + pix_bytes)
    out[:54] = hdr

    mm = mmap.mmap(fd, bsize, mmap.MAP_SHARED, mmap.PROT_READ)
    mv = memoryview(mm)
    stride = w * 4
    try:
        if step == 1:
            out_mv = memoryview(out)[54:]
            out_mv[:] = mv[:pix_bytes]
            out_mv[3::4] = b"\xff" * (dw * dh)
            out_mv.release()
        else:
            step4 = step * 4
            row_out = dw * 4
            alpha_row = b"\xff" * dw
            out_mv = memoryview(out)[54:]
            for idx, sy in enumerate(range(0, h, step)):
                row_mv = mv[sy * stride:(sy + 1) * stride]
                dst_row = out_mv[idx * row_out:(idx + 1) * row_out]
                dst_row[0::4] = row_mv[0::step4]
                dst_row[1::4] = row_mv[1::step4]
                dst_row[2::4] = row_mv[2::step4]
                dst_row[3::4] = alpha_row
                row_mv.release()
                dst_row.release()
            out_mv.release()
    finally:
        mv.release()
        mm.close()

    tmp_path = f"{out_path}.tmp"
    with open(tmp_path, "wb") as fh:
        fh.write(out)
    os.replace(tmp_path, out_path)


def capture_all(out_dir: str, rev: str) -> dict:
    os.makedirs(out_dir, exist_ok=True)
    client = WaylandClient()
    results = {}
    opened_fds = []

    try:
        globals_map = {}
        reg_id = client.new_id()
        client.send(1, 1, struct.pack("<I", reg_id))

        def on_reg(op: int, payload: bytes) -> None:
            if op == 0 and len(payload) >= 12:
                name, slen = struct.unpack_from("<II", payload, 0)
                iface = payload[8:8 + slen - 1].decode("utf-8", "replace")
                off = 8 + ((slen + 3) & ~3)
                ver = struct.unpack_from("<I", payload, off)[0]
                globals_map[iface] = (name, ver)

        client.handlers[reg_id] = on_reg
        sync1 = client.new_id()
        done1 = [False]
        client.handlers[sync1] = lambda op, p: done1.__setitem__(0, True)
        client.send(1, 0, struct.pack("<I", sync1))
        client.recv_until(lambda: done1[0], timeout=0.8)

        required = (
            "wl_shm",
            "ext_foreign_toplevel_list_v1",
            "ext_foreign_toplevel_image_capture_source_manager_v1",
            "ext_image_copy_capture_manager_v1",
        )
        if not all(k in globals_map for k in required):
            return {}

        def bind_global(iface: str) -> int:
            name, gver = globals_map[iface]
            oid = client.new_id()
            client.send(
                reg_id,
                0,
                struct.pack("<I", name) + _pack_str(iface) + struct.pack("<II", min(1, gver), oid),
            )
            return oid

        shm_id = bind_global("wl_shm")
        ft_list_id = bind_global("ext_foreign_toplevel_list_v1")
        src_mgr_id = bind_global("ext_foreign_toplevel_image_capture_source_manager_v1")
        cap_mgr_id = bind_global("ext_image_copy_capture_manager_v1")

        toplevels = {}

        def on_ft_list(op: int, payload: bytes) -> None:
            if op == 0:
                tl_id = struct.unpack_from("<I", payload, 0)[0]
                toplevels[tl_id] = {"ident": "", "closed": False}

                def on_tl(tl_op: int, tl_p: bytes, tid: int = tl_id) -> None:
                    if tl_op == 0:
                        toplevels[tid]["closed"] = True
                    elif tl_op == 4:
                        slen = struct.unpack_from("<I", tl_p, 0)[0]
                        toplevels[tid]["ident"] = tl_p[4:4 + slen - 1].decode("utf-8", "replace")

                client.handlers[tl_id] = on_tl

        client.handlers[ft_list_id] = on_ft_list
        sync2 = client.new_id()
        done2 = [False]
        client.handlers[sync2] = lambda op, p: done2.__setitem__(0, True)
        client.send(1, 0, struct.pack("<I", sync2))
        client.recv_until(lambda: done2[0], timeout=0.8)

        sessions = {}
        for tid, info in toplevels.items():
            if info["closed"] or not info["ident"]:
                continue
            src_id = client.new_id()
            client.send(src_mgr_id, 0, struct.pack("<II", src_id, tid))
            sess_id = client.new_id()
            client.send(cap_mgr_id, 0, struct.pack("<III", sess_id, src_id, 0))
            sess = {
                "ident": info["ident"],
                "w": 0,
                "h": 0,
                "fmts": [],
                "done": False,
                "stopped": False,
                "ready": False,
                "failed": None,
                "fd": -1,
                "bsize": 0,
            }
            sessions[sess_id] = sess

            def on_sess(sop: int, sp: bytes, ref=sess) -> None:
                if sop == 0:
                    ref["w"], ref["h"] = struct.unpack_from("<II", sp, 0)
                elif sop == 1:
                    ref["fmts"].append(struct.unpack_from("<I", sp, 0)[0])
                elif sop == 4:
                    ref["done"] = True
                elif sop == 5:
                    ref["stopped"] = True

            client.handlers[sess_id] = on_sess

        if not sessions:
            return {}

        client.recv_until(
            lambda: all(s["done"] or s["stopped"] for s in sessions.values()),
            timeout=1.0,
        )

        frames = {}
        for sid, s in sessions.items():
            if not s["done"] or s["stopped"] or s["w"] <= 0 or s["h"] <= 0:
                continue
            if WL_SHM_XRGB8888 in s["fmts"]:
                fmt = WL_SHM_XRGB8888
            elif WL_SHM_ARGB8888 in s["fmts"]:
                fmt = WL_SHM_ARGB8888
            else:
                continue

            stride = s["w"] * 4
            bsize = stride * s["h"]
            fd = os.memfd_create("noctalia-winprev", os.MFD_CLOEXEC)
            opened_fds.append(fd)
            os.ftruncate(fd, bsize)

            pool_id = client.new_id()
            client.send(shm_id, 0, struct.pack("<Ii", pool_id, bsize), fds=[fd])
            buf_id = client.new_id()
            client.send(pool_id, 0, struct.pack("<IiiiiI", buf_id, 0, s["w"], s["h"], stride, fmt))

            frm_id = client.new_id()
            client.send(sid, 0, struct.pack("<I", frm_id))
            client.send(frm_id, 1, struct.pack("<I", buf_id))
            client.send(frm_id, 2, struct.pack("<iiii", 0, 0, s["w"], s["h"]))
            client.send(frm_id, 3)

            s["fd"] = fd
            s["bsize"] = bsize

            def on_frm(fop: int, fp: bytes, ref=s) -> None:
                if fop == 3:
                    ref["ready"] = True
                elif fop == 4:
                    ref["failed"] = struct.unpack_from("<I", fp, 0)[0]

            client.handlers[frm_id] = on_frm
            frames[frm_id] = s

        if frames:
            client.recv_until(
                lambda: all(s["ready"] or s["failed"] is not None or s["stopped"] for s in frames.values()),
                timeout=1.2,
            )

        suffix = f"_{rev}.bmp"
        for s in frames.values():
            if s["ready"] and s["fd"] >= 0:
                safe_ident = "".join(ch for ch in s["ident"] if ch.isalnum() or ch in ("-", "_"))
                if not safe_ident:
                    continue
                out_path = os.path.join(out_dir, f"{safe_ident}{suffix}")
                _write_bmp_downscaled(out_path, s["fd"], s["bsize"], s["w"], s["h"])
                results[s["ident"]] = out_path

        # Prune stale BMPs from older revisions
        for entry in os.listdir(out_dir):
            if entry.endswith(".bmp") and not entry.endswith(suffix):
                try:
                    os.unlink(os.path.join(out_dir, entry))
                except OSError:
                    pass
    finally:
        for fd in opened_fds:
            try:
                os.close(fd)
            except OSError:
                pass
        client.close()

    return results


def main() -> int:
    default_dir = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or "/tmp", "noctalia-winpreviews")
    out_dir = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] else default_dir
    rev = sys.argv[2] if len(sys.argv) > 2 and sys.argv[2] else str(int(time.time() * 1000))
    try:
        mapping = capture_all(out_dir, rev)
    except Exception:
        mapping = {}
    print(json.dumps(mapping, separators=(",", ":")))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
