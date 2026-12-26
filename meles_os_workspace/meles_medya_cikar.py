#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Meles OS canlı kurulum medyası yardımcısı.

Kurulum tamamlandıktan sonra canlı ISO/DVD sürücüde takılı kalırsa makine
yeniden başlatıldığında kurulu disk yerine tekrar canlı ortam açılabilir.
Bu yardımcı canlı medyayı algılar, optik sürücüyü güvenle çıkarmayı dener ve
sanal makine ortamını (VirtualBox, VMware, QEMU/KVM vb.) tanır.
"""

import ctypes
import fcntl
import json
import os
import shutil
import subprocess
import sys

LIVE_MOUNT_POINTS = (
    "/run/live/medium",
    "/lib/live/mount/medium",
    "/usr/lib/live/mount/medium",
    "/cdrom",
    "/media/cdrom",
)

CDROM_DRIVE_STATUS = 0x5326
CDROMEJECT = 0x5309
CDROM_LOCKDOOR = 0x5329
CDS_DISC_OK = 4
SG_IO = 0x2285
SG_DXFER_NONE = -1


class _SgIoHdr(ctypes.Structure):
    _fields_ = [
        ("interface_id", ctypes.c_int),
        ("dxfer_direction", ctypes.c_int),
        ("cmd_len", ctypes.c_ubyte),
        ("mx_sb_len", ctypes.c_ubyte),
        ("iovec_count", ctypes.c_ushort),
        ("dxfer_len", ctypes.c_uint),
        ("dxferp", ctypes.c_void_p),
        ("cmdp", ctypes.c_void_p),
        ("sbp", ctypes.c_void_p),
        ("timeout", ctypes.c_uint),
        ("flags", ctypes.c_uint),
        ("pack_id", ctypes.c_int),
        ("usr_ptr", ctypes.c_void_p),
        ("status", ctypes.c_ubyte),
        ("masked_status", ctypes.c_ubyte),
        ("msg_status", ctypes.c_ubyte),
        ("sb_len_wr", ctypes.c_ubyte),
        ("host_status", ctypes.c_ushort),
        ("driver_status", ctypes.c_ushort),
        ("resid", ctypes.c_int),
        ("duration", ctypes.c_uint),
        ("info", ctypes.c_uint),
    ]


_LIBC = None


def _libc_ioctl():
    global _LIBC
    if _LIBC is None:
        lib = ctypes.CDLL("libc.so.6", use_errno=True)
        lib.ioctl.argtypes = [ctypes.c_int, ctypes.c_ulong, ctypes.c_void_p]
        lib.ioctl.restype = ctypes.c_int
        _LIBC = lib
    return _LIBC


def _drive_status(fd):
    try:
        return int(fcntl.ioctl(fd, CDROM_DRIVE_STATUS, 0))
    except OSError:
        return None


def _sg_command(fd, cdb):
    """Send one short SCSI command through SG_IO.  Never raises."""
    result = {
        "rv": -1,
        "errno": 0,
        "host_status": 0,
        "driver_status": 0,
        "status": 0,
    }
    try:
        libc = _libc_ioctl()
        buf = (ctypes.c_ubyte * len(cdb))(*cdb)
        sense = (ctypes.c_ubyte * 32)()
        hdr = _SgIoHdr()
        hdr.interface_id = ord("S")
        hdr.dxfer_direction = SG_DXFER_NONE
        hdr.cmd_len = len(cdb)
        hdr.mx_sb_len = 32
        hdr.cmdp = ctypes.addressof(buf)
        hdr.sbp = ctypes.addressof(sense)
        hdr.timeout = 10000
        ctypes.set_errno(0)
        rv = libc.ioctl(fd, SG_IO, ctypes.byref(hdr))
        result.update(
            {
                "rv": int(rv),
                "errno": ctypes.get_errno(),
                "host_status": int(hdr.host_status),
                "driver_status": int(hdr.driver_status),
                "status": int(hdr.status),
            }
        )
    except Exception as exc:
        result["errno"] = getattr(exc, "errno", 0) or 0
        result["detail"] = str(exc)
    return result


def _sg_eject(fd):
    """Eject through SCSI START_STOP UNIT; on VirtualBox this requires root."""
    # ALLOW MEDIUM REMOVAL, then START (load) and START_STOP UNIT with LoEj=1.
    _sg_command(fd, [0x1E, 0, 0, 0, 0, 0])
    _sg_command(fd, [0x1B, 0, 0, 0, 1, 0])
    ej = _sg_command(fd, [0x1B, 0, 0, 0, 2, 0])
    ok = (
        ej.get("rv") == 0
        and ej.get("host_status") == 0
        and ej.get("driver_status") == 0
        and ej.get("status") == 0
    )
    detail = (
        f"SG_IO: rv={ej.get('rv')} errno={ej.get('errno')} "
        f"host={ej.get('host_status')} driver={ej.get('driver_status')} "
        f"status={ej.get('status')}"
    )
    return ok, detail


def _read_text(path):
    try:
        with open(path, "r", encoding="utf-8", errors="replace") as fh:
            return fh.read().strip()
    except OSError:
        return ""


def detect_virtual_machine():
    """Return a friendly virtual-machine name, or an empty string."""
    values = []
    for rel in (
        "sys_vendor",
        "product_name",
        "product_version",
        "board_vendor",
        "board_name",
        "bios_vendor",
        "bios_version",
    ):
        values.append(_read_text(os.path.join("/sys/class/dmi/id", rel)))
    values.append(_read_text("/sys/hypervisor/type"))
    blob = " ".join(values).lower()
    if not blob.strip():
        return ""
    if "virtualbox" in blob or "innotek" in blob:
        return "VirtualBox"
    if "vmware" in blob:
        return "VMware"
    if "parallels" in blob:
        return "Parallels"
    if "qemu" in blob or "kvm" in blob:
        return "QEMU/KVM"
    if "xen" in blob:
        return "Xen"
    if "hyper-v" in blob or "hyperv" in blob or (
        "microsoft corporation" in blob and "virtual" in blob
    ):
        return "Hyper-V"
    if "bochs" in blob:
        return "Bochs"
    return ""


def _lsblk_props(device):
    props = {"tran": "", "rm": False, "type": "", "name": ""}
    try:
        res = subprocess.run(
            ["lsblk", "-dn", "-J", "-o", "NAME,TYPE,TRAN,RM", device],
            capture_output=True,
            text=True,
            timeout=3,
        )
        if res.returncode == 0:
            data = json.loads(res.stdout or "{}")
            items = data.get("blockdevices") or []
            if items:
                item = items[0]
                props["name"] = str(item.get("name") or "")
                props["type"] = str(item.get("type") or "")
                props["tran"] = str(item.get("tran") or "")
                props["rm"] = bool(item.get("rm"))
    except Exception:
        pass
    return props


def _disk_for_device(device):
    try:
        real = os.path.realpath(device)
        res = subprocess.run(
            ["lsblk", "-s", "-n", "-l", "-o", "NAME,TYPE", real],
            capture_output=True,
            text=True,
            timeout=3,
        )
        for line in res.stdout.splitlines():
            parts = line.split()
            if len(parts) == 2 and parts[1] == "disk":
                name = parts[0]
                if name.startswith(("loop", "ram", "zram")):
                    continue
                return f"/dev/{name}"
        if props := _lsblk_props(real):
            if props.get("type") in ("disk", "rom"):
                return real
    except Exception:
        pass
    return ""


def _classify_device(device, disk):
    props = _lsblk_props(disk or device)
    name = os.path.basename(os.path.realpath(device))
    disk_name = os.path.basename(disk or device)
    tran = str(props.get("tran") or "").lower()
    removable = bool(props.get("rm"))
    if (
        name.startswith(("sr", "cdrom"))
        or disk_name.startswith(("sr", "cdrom"))
        or props.get("type") == "rom"
        or tran == "cdrom"
    ):
        kind = "optical"
    elif tran == "usb" or removable:
        kind = "usb"
    else:
        kind = "disk"
    return kind, tran, removable


def detect_live_media():
    """Return live-medium records parsed from /proc/mounts."""
    found = {}
    try:
        with open("/proc/mounts", "r", encoding="utf-8") as mounts:
            for line in mounts:
                fields = line.split()
                if len(fields) < 3:
                    continue
                src = fields[0]
                mp = fields[1].replace("\\040", " ")
                if mp not in LIVE_MOUNT_POINTS:
                    continue
                if not src.startswith("/dev/"):
                    continue
                try:
                    real = os.path.realpath(src)
                except OSError:
                    real = src
                disk = _disk_for_device(real) or real
                kind, tran, removable = _classify_device(real, disk)
                found[real] = {
                    "device": real,
                    "disk": disk,
                    "mountpoint": mp,
                    "kind": kind,
                    "transport": tran,
                    "removable": removable,
                }
    except OSError:
        pass
    return list(found.values())


def _elevated_eject(device):
    """Ask for root once to run the SCSI eject path when direct ioctls fail."""
    if os.geteuid() == 0 or os.environ.get("MELES_MEDYA_ELEVATED") == "1":
        return None
    sudo_bin = shutil.which("sudo")
    if not sudo_bin:
        return None
    commands = []
    wrapper = "/usr/local/bin/meles-medya-cikar"
    if os.path.isfile(wrapper) and os.access(wrapper, os.X_OK):
        commands.append([sudo_bin, "-n", wrapper, "--eject-device", device, "--json"])
    commands.append(
        [sudo_bin, "-n", "python3", os.path.realpath(__file__), "--eject-device", device, "--json"]
    )
    env = os.environ.copy()
    env["MELES_MEDYA_ELEVATED"] = "1"
    for cmd in commands:
        try:
            completed = subprocess.run(
                cmd, capture_output=True, text=True, timeout=20, env=env
            )
        except Exception:
            continue
        out = (completed.stdout or "").strip()
        if not out:
            continue
        try:
            data = json.loads(out.splitlines()[-1])
        except Exception:
            continue
        if isinstance(data, dict) and data.get("device") == device:
            data["elevated"] = True
            return data
    return None


def eject_optical_device(device):
    """Try to eject an optical device.  Never raises.

    On Linux 6.1+ with the sr driver, CDROMEJECT can return success without
    opening/detaching the tray (notably inside VirtualBox).  So only trust it
    when the drive status actually changes, then use the SCSI SG_IO
    START_STOP path (which needs root inside a VM).  If the current user is
    not root, the helper re-runs itself through passwordless sudo (the live
    image allows this for /usr/local/bin/meles-medya-cikar).
    """
    result = {"device": device, "ok": False, "detail": ""}
    details = []
    fd = None
    for flags in (os.O_RDONLY | os.O_NONBLOCK, os.O_RDWR | os.O_NONBLOCK):
        try:
            fd = os.open(device, flags)
            break
        except OSError as exc:
            details.append(f"open: {exc}")
    if fd is not None:
        try:
            status_before = _drive_status(fd)
            result["status_before"] = status_before
            # Unlock the tray door first (0 = unlock); best effort.  On a
            # mounted live medium this can return EBUSY without root; SG_IO
            # below still works as root.
            try:
                fcntl.ioctl(fd, CDROM_LOCKDOOR, 0)
            except OSError:
                pass

            # 1) Classic CDROMEJECT ioctl: trust only a real status change.
            if status_before == CDS_DISC_OK:
                try:
                    rv = fcntl.ioctl(fd, CDROMEJECT, 0)
                    st = _drive_status(fd)
                    if st is not None and st != CDS_DISC_OK:
                        result["ok"] = True
                        result["detail"] = "CDROMEJECT"
                    else:
                        details.append(f"CDROMEJECT rc={rv}, durum={st}")
                except OSError as exc:
                    details.append(f"CDROMEJECT: {exc}")

            # 2) SCSI START_STOP UNIT via SG_IO (works in VirtualBox/QEMU as root).
            if not result["ok"]:
                sg_ok, sg_detail = _sg_eject(fd)
                if sg_ok:
                    result["ok"] = True
                    result["detail"] = "SG_IO"
                else:
                    details.append(sg_detail)

            result["status_after"] = _drive_status(fd)
        finally:
            try:
                os.close(fd)
            except OSError:
                pass

    # 3) Passwordless root retry (live desktop UI runs as the live user).
    # This must run before any userspace `eject` fallback: in VirtualBox the
    # unprivileged ioctl/eject paths can report success without detaching.
    if not result["ok"]:
        elevated = _elevated_eject(device)
        if elevated is not None:
            result["ok"] = bool(elevated.get("ok"))
            if elevated.get("detail"):
                result["detail"] = f"root/{elevated.get('detail')}"
            for key in ("status_before", "status_after"):
                if elevated.get(key) is not None:
                    result[key] = elevated[key]

    # 4) Fallback: util-linux eject binary if it happens to be installed.
    if not result["ok"]:
        eject_bin = shutil.which("eject")
        if eject_bin:
            try:
                completed = subprocess.run(
                    [eject_bin, device],
                    capture_output=True,
                    text=True,
                    timeout=5,
                )
                if completed.returncode == 0:
                    result["ok"] = True
                    result["detail"] = "eject"
                elif completed.stderr.strip():
                    details.append(f"eject: {completed.stderr.strip()}")
            except Exception as exc:
                details.append(f"eject: {exc}")

    if not result["ok"]:
        result["detail"] = "; ".join(details) or result["detail"] or "eject başarısız"
    return result


def inspect_and_prepare(eject=True):
    """Detect live media and optionally eject all optical live devices."""
    media = detect_live_media()
    ejected = []
    failed = []
    if eject:
        for item in media:
            if item.get("kind") != "optical":
                continue
            res = eject_optical_device(item["device"])
            rec = {
                "device": item["device"],
                "ok": bool(res.get("ok")),
                "detail": res.get("detail", ""),
            }
            if rec["ok"]:
                ejected.append(rec)
            else:
                failed.append(rec)
    return {
        "vm": detect_virtual_machine(),
        "media": media,
        "ejected": ejected,
        "failed": failed,
        "usb_present": any(m.get("kind") == "usb" for m in media),
        "optical_present": any(m.get("kind") == "optical" for m in media),
    }


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    if "--eject-device" in argv:
        try:
            idx = argv.index("--eject-device")
            device = argv[idx + 1]
        except (ValueError, IndexError):
            print("kullanim: --eject-device /dev/sr0 [--json]", file=sys.stderr)
            return 2
        res = eject_optical_device(device)
        if "--json" in argv:
            print(json.dumps(res, ensure_ascii=False))
            return 0
        if res.get("ok"):
            print(f"Optik medya cikarildi: {device} ({res.get('detail', '')})")
            return 0
        print(f"Optik medya cikarilamadi: {device} ({res.get('detail', '')})")
        return 1
    do_eject = "--eject" in argv
    as_json = "--json" in argv
    info = inspect_and_prepare(eject=do_eject)
    if as_json:
        print(json.dumps(info, ensure_ascii=False))
        return 0
    for item in info["ejected"]:
        print(f"Optik medya cikarildi: {item['device']} ({item['detail']})")
    for item in info["failed"]:
        print(f"Optik medya cikarilamadi: {item['device']} ({item['detail']})")
    for item in info["media"]:
        if item.get("kind") != "optical":
            print(f"Canli medya cikarilmali ({item.get('kind')}): {item['device']} -> {item['mountpoint']}")
    if info["vm"]:
        print(f"Sanal makine ortami: {info['vm']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
