#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Meles USB Yazıcı yardımcı betiği (root / pkexec ile çalışır).

Kullanım:
  meles-usb-yazici-yardimci.py list
  meles-usb-yazici-yardimci.py write <iso_dosyasi> <hedef_aygit> [--no-verify]

list: çıkarılabilir USB bellekleri JSON olarak yazar.
write: ISO'yu dd benzeri güvenli akışla yazar, ardından doğrular.

Çıktı biçimi (write):
  PROGRESS <yazilan_bayt> <toplam_bayt>
  VERIFY <okunan_bayt> <toplam_bayt>
  DONE
  ERROR <Türkçe hata mesajı>
"""
import json
import os
import shutil
import subprocess
import sys
import time

CHUNK = 4 * 1024 * 1024
PROTECTED_PREFIXES = (
    "/",
    "/boot",
    "/boot/efi",
    "/usr",
    "/home",
    "/var",
    "/run/live",
    "/lib/live",
    "/usr/lib/live",
    "/cdrom",
    "/run/meles",
    "/tmp/meles",
)


def emit(line):
    try:
        sys.stdout.write(line + "\n")
        sys.stdout.flush()
    except Exception:
        pass


def fail(message, code=1):
    emit("ERROR " + str(message).replace("\n", " ").strip())
    sys.exit(code)


def run_quiet(argv):
    try:
        return subprocess.run(argv, capture_output=True, text=True, timeout=15)
    except Exception:
        return None


def lsblk_tree():
    lsblk = shutil.which("lsblk")
    if not lsblk:
        return []
    res = run_quiet([
        lsblk, "-J", "-b", "-o",
        "NAME,PATH,TYPE,SIZE,RM,HOTPLUG,RO,MODEL,VENDOR,TRAN,FSTYPE,LABEL,MOUNTPOINTS,PKNAME",
    ])
    if not res or res.returncode != 0:
        return []
    try:
        data = json.loads(res.stdout or "{}")
    except Exception:
        return []
    return data.get("blockdevices") or []


def children_of(dev):
    out = []
    for ch in dev.get("children") or []:
        out.append(ch)
        out.extend(children_of(ch))
    return out


def mountpoints_of(dev):
    points = []
    raw = dev.get("mountpoints")
    if isinstance(raw, list):
        for p in raw:
            if p:
                points.append(str(p))
    mp = dev.get("mountpoint")
    if mp:
        points.append(str(mp))
    return points


def is_protected_mount(mp):
    mp = os.path.normpath(mp or "")
    if mp in ("/", "/boot", "/boot/efi", "/usr", "/home", "/var", "/opt", "/srv"):
        return True
    for pref in ("/run/live", "/lib/live", "/usr/lib/live", "/cdrom", "/run/meles"):
        if mp == pref or mp.startswith(pref + "/"):
            return True
    return False


def device_is_removable(dev):
    devtype = (dev.get("type") or "").lower()
    if devtype != "disk":
        return False
    name = (dev.get("name") or "").lower()
    path = (dev.get("path") or "").lower()
    if name.startswith(("loop", "zram", "ram", "sr", "fd", "md", "dm-")):
        return False
    if path.startswith(("/dev/loop", "/dev/zram", "/dev/sr", "/dev/fd")):
        return False
    tran = (dev.get("tran") or "").lower()
    rm = dev.get("rm")
    hotplug = dev.get("hotplug")
    try:
        rm = int(rm) if rm is not None else 0
    except Exception:
        rm = 1 if str(rm).lower() in ("1", "true") else 0
    try:
        hotplug = int(hotplug) if hotplug is not None else 0
    except Exception:
        hotplug = 1 if str(hotplug).lower() in ("1", "true") else 0
    return tran == "usb" or rm == 1 or hotplug == 1


def device_payload(dev):
    all_nodes = [dev] + children_of(dev)
    mounts = []
    for node in all_nodes:
        mounts.extend(mountpoints_of(node))
    mounts = sorted(set(m for m in mounts if m))
    size = 0
    try:
        size = int(dev.get("size") or 0)
    except Exception:
        size = 0
    model = " ".join(x for x in (dev.get("vendor"), dev.get("model")) if x).strip()
    if not model:
        model = dev.get("name") or "USB Bellek"
    return {
        "path": dev.get("path") or ("/dev/" + str(dev.get("name") or "")),
        "name": dev.get("name") or "",
        "size": size,
        "model": model,
        "tran": (dev.get("tran") or "").lower(),
        "rm": bool(dev.get("rm") in (1, "1", True)),
        "hotplug": bool(dev.get("hotplug") in (1, "1", True)),
        "readonly": bool(dev.get("ro") in (1, "1", True)),
        "fstype": dev.get("fstype") or "",
        "label": dev.get("label") or "",
        "mounts": mounts,
        "protected": any(is_protected_mount(m) for m in mounts),
    }


def list_devices():
    devices = []
    for dev in lsblk_tree():
        if not device_is_removable(dev):
            continue
        payload = device_payload(dev)
        if payload["protected"]:
            continue
        if payload["readonly"]:
            continue
        devices.append(payload)
    devices.sort(key=lambda d: d["path"])
    emit(json.dumps({"devices": devices}, ensure_ascii=False))
    return 0


def find_block_device(path):
    for dev in lsblk_tree():
        if os.path.realpath(dev.get("path") or ("/dev/" + str(dev.get("name") or ""))) == path:
            return dev
        for ch in children_of(dev):
            if os.path.realpath(ch.get("path") or "") == path:
                return None
    return None


def validate_target(device_path):
    if not device_path.startswith("/dev/"):
        fail("Geçersiz hedef aygıt yolu.")
    if os.path.realpath(device_path) != os.path.normpath(device_path):
        fail("Sembolik bağlantılı aygıt hedefi kabul edilmez.")
    if not os.path.exists(device_path) or not os.path.isfile(device_path) and not os.path.exists(device_path):
        fail("Hedef aygıt bulunamadı: " + device_path)
    dev = find_block_device(device_path)
    if not dev:
        fail("Hedef aygıt bir blok aygıtı değil veya disk değil.")
    if (dev.get("type") or "").lower() != "disk":
        fail("Yalnızca tüm USB disk aygıtlarına yazılabilir; bölüme yazma desteklenmez.")
    if not device_is_removable(dev):
        fail("Güvenlik nedeniyle yalnızca çıkarılabilir USB bellekler kabul edilir.")
    payload = device_payload(dev)
    if payload["protected"]:
        fail("Bu aygıt sistem veya canlı ortam tarafından kullanılıyor; güvenlik için yazılamaz.")
    if payload["readonly"]:
        fail("Hedef USB salt okunur durumda.")
    return dev, payload


def unmount_device(dev):
    all_nodes = [dev] + children_of(dev)
    paths = []
    for node in all_nodes:
        p = node.get("path") or ("/dev/" + str(node.get("name") or ""))
        if p and mountpoints_of(node):
            paths.append(p)
    # Önce alt bölümleri, sonra diski ayır.
    paths = sorted(set(paths), reverse=True)
    for p in paths:
        res = run_quiet(["umount", p])
        if res is None or res.returncode != 0:
            # Tembel ayırma son çare (kullanıcı zaten onay verdi).
            res2 = run_quiet(["umount", "-l", p])
            if res2 is None or res2.returncode != 0:
                err = (res.stderr if res else "").strip()
                fail(f"USB bölümü ayrılamadı ({p}). Açık dosyaları kapatın. {err}".strip())
    # Kalan bağlı nokta var mı?
    dev_after = find_block_device(dev.get("path") or ("/dev/" + str(dev.get("name") or "")))
    for node in [dev_after] + children_of(dev_after or {}):
        if node and any(mountpoints_of(node)):
            fail("USB üzerinde hâlâ bağlı bölümler var; lütfen tüm dosyaları kapatın.")


def wipe_signatures(device_path):
    wipefs = shutil.which("wipefs")
    if wipefs:
        run_quiet([wipefs, "-a", device_path])
    blockdev = shutil.which("blockdev")
    if blockdev:
        run_quiet([blockdev, "--rereadpt", device_path])


def drop_caches():
    try:
        os.sync()
        with open("/proc/sys/vm/drop_caches", "w", encoding="ascii") as f:
            f.write("3\n")
    except Exception:
        pass


def do_write(iso_path, device_path, verify=True):
    if os.geteuid() != 0:
        fail("Bu işlem yönetici (root) yetkisi gerektirir.")
    if not os.path.isfile(iso_path):
        fail("ISO dosyası bulunamadı: " + iso_path)
    iso_real = os.path.realpath(iso_path)
    try:
        iso_size = os.path.getsize(iso_real)
    except OSError as exc:
        fail(f"ISO dosyası okunamadı: {exc}")
    if iso_size <= 0:
        fail("ISO dosyası boş görünüyor.")

    device_real = os.path.realpath(device_path)
    if not device_real.startswith("/dev/"):
        fail("Geçersiz hedef aygıt.")
    dev, payload = validate_target(device_real)
    if payload["size"] <= 0:
        fail("USB bellek kapasitesi okunamadı.")
    if iso_size > payload["size"]:
        fail(
            f"ISO dosyası USB belleğe sığmıyor: ISO {iso_size / (1024 ** 3):.2f} GB, "
            f"USB {payload['size'] / (1024 ** 3):.2f} GB."
        )

    try:
        # Yazma sırasında okunacak ISO'yu açık tut.
        src = open(iso_real, "rb")
    except OSError as exc:
        fail(f"ISO dosyası açılamadı: {exc}")

    unmount_device(dev)
    wipe_signatures(device_real)

    written = 0
    last_report = 0.0
    try:
        fd = os.open(device_real, os.O_WRONLY | os.O_SYNC)
    except OSError as exc:
        src.close()
        fail(f"USB aygıtı yazmaya açılamadı: {exc}")

    try:
        emit(f"PROGRESS 0 {iso_size}")
        with os.fdopen(fd, "wb", buffering=0) as dst:
            while True:
                try:
                    data = src.read(CHUNK)
                except OSError as exc:
                    fail(f"ISO okuma hatası: {exc}")
                if not data:
                    break
                try:
                    view = memoryview(data)
                    while view:
                        n = dst.write(view)
                        if not n:
                            raise OSError("diske yazılamadı (0 bayt)")
                        view = view[n:]
                        written += n
                except OSError as exc:
                    fail(f"USB yazma hatası: {exc}")
                now = time.monotonic()
                if now - last_report >= 0.15 or written >= iso_size:
                    emit(f"PROGRESS {min(written, iso_size)} {iso_size}")
                    last_report = now
            try:
                dst.flush()
                os.fsync(dst.fileno())
            except OSError as exc:
                fail(f"USB önbelleği diske yazılamadı: {exc}")
    finally:
        src.close()

    os.sync()
    emit(f"PROGRESS {iso_size} {iso_size}")

    if verify:
        drop_caches()
        try:
            src = open(iso_real, "rb")
            devf = open(device_real, "rb", buffering=0)
        except OSError as exc:
            fail(f"Doğrulama için aygıt açılamadı: {exc}")
        try:
            checked = 0
            last_report = 0.0
            emit(f"VERIFY 0 {iso_size}")
            while True:
                a = src.read(CHUNK)
                if not a:
                    break
                b = devf.read(len(a))
                if b != a:
                    fail("Doğrulama başarısız: USB belleğe yazılan veri ISO ile uyuşmuyor. USB bellek arızalı olabilir.")
                checked += len(a)
                now = time.monotonic()
                if now - last_report >= 0.15 or checked >= iso_size:
                    emit(f"VERIFY {min(checked, iso_size)} {iso_size}")
                    last_report = now
            if checked != iso_size:
                fail("Doğrulama başarısız: USB üzerindeki veri boyutu ISO boyutuyla eşleşmiyor.")
        finally:
            try:
                src.close()
                devf.close()
            except Exception:
                pass
        emit(f"VERIFY {iso_size} {iso_size}")

    os.sync()
    emit("DONE")
    return 0


def main(argv):
    if len(argv) < 2:
        fail("Kullanım: meles-usb-yazici-yardimci.py list | write <iso> <aygit> [--no-verify]")
    cmd = argv[1]
    if cmd == "list":
        return list_devices()
    if cmd == "write":
        if len(argv) < 4:
            fail("Kullanım: write <iso_dosyasi> <hedef_aygit>")
        verify = "--no-verify" not in argv[4:]
        return do_write(argv[2], argv[3], verify=verify)
    fail("Bilinmeyen komut: " + cmd)


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv))
    except SystemExit:
        raise
    except KeyboardInterrupt:
        emit("ERROR İşlem kullanıcı tarafından iptal edildi.")
        sys.exit(130)
    except Exception as exc:  # pragma: no cover
        emit("ERROR Beklenmeyen hata: " + str(exc))
        sys.exit(1)
