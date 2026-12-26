#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Meles Güncelleme Merkezi — GitHub tabanlı betik/ikili güncelleme,
masaüstü bildirimi ve test dosya gönderme/alma uygulaması.
"""

import base64
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime
from pathlib import Path

from PyQt5.QtCore import Qt, QThread, pyqtSignal
from PyQt5.QtGui import QColor, QPalette
from PyQt5.QtWidgets import (
    QApplication,
    QCheckBox,
    QFileDialog,
    QFrame,
    QHBoxLayout,
    QHeaderView,
    QLabel,
    QLineEdit,
    QMainWindow,
    QMessageBox,
    QProgressBar,
    QPushButton,
    QTabWidget,
    QTableWidget,
    QTableWidgetItem,
    QTextEdit,
    QVBoxLayout,
    QWidget,
)

DEFAULT_REPO = "ODE-CEO/Meles-Os"
DEFAULT_BRANCH = "main"
DEFAULT_SUBDIR = "meles_os_workspace"
DEFAULT_VERSION = "26S03"
MANIFEST_NAME = "melesguncelleme.sh"
INFO_NOTE = (
    "Bu güncelleme sadece uygulamaları günceller; çekirdek ile ilgili değişiklikler "
    "için baştan kurulum gerekir. (Not: Eski sürümler için uzun süreli destek olacaktır.)"
)

# GitHub'dan yalnızca Meles uygulama dosyaları çekilir; ISO derleme/kurulum/çekirdek
# betikleri (01-04, app.sh, app_part2.sh, baslat.sh, melesguncelleme.sh, README vb.)
# bu listede yer almadığı için güncelleme kapsamı dışındadır.
# Anahtar: depo içindeki göreli yol; değer: kurulumdaki hedef yol (kök "/" e göre).
APP_FILE_MAP = {
    # Meles Merkez ve uygulama merkezleri
    "meles_merkez.py": "/usr/local/bin/meles_merkez.py",
    "meles_guncelleme_merkezi.py": "/usr/local/bin/meles_guncelleme_merkezi.py",
    "meles_surucu_merkezi.py": "/usr/local/bin/meles_surucu_merkezi.py",
    "meles_glass_center.py": "/usr/local/bin/meles_glass_center.py",
    "meles_first_run.py": "/usr/local/bin/meles_first_run.py",
    "meles-sistem-onarim.py": "/usr/local/bin/meles-sistem-onarim.py",
    "meles-sistem-onarim.sh": "/usr/local/bin/meles-sistem-onarim.sh",
    "meles-sistem-araci.sh": "/usr/local/bin/meles-sistem-araci.sh",
    "meles-post-install.sh": "/usr/local/bin/meles-post-install.sh",
    "meles-hizli-yukleyici.sh": "/usr/local/bin/meles-hizli-yukleyici.sh",
    "gelismis_ayarlar.sh": "/usr/local/bin/meles-ayarlar",
    "meles_ayarlar_menu.py": "/usr/local/bin/meles-ayarlar-gui",
    "meles-suite.sh": "/usr/local/bin/meles-suite",
    "meles_app.sh": "/usr/local/bin/meles-app",
    "cihaz_baglama.sh": "/usr/local/bin/meles-baglanti",
    "guncelleme_merkezi.sh": "/usr/local/bin/meles-guncelleme-merkezi",
    # Meles Kurulum / medya
    "meles_kurulum_ui.py": "/usr/local/share/meles_kurulum/meles_kurulum_ui.py",
    "meles_kurulum_backend.sh": "/usr/local/share/meles_kurulum/meles_kurulum_backend.sh",
    "meles_medya_cikar.py": "/usr/local/share/meles_kurulum/meles_medya_cikar.py",
    # Meles Karşılama ve araçları
    "Meles_Karsilama/meles_karsilama.sh": "/usr/local/share/meles_karsilama/meles_karsilama.sh",
    "Meles_Karsilama/meles_karsilama_ui.py": "/usr/local/share/meles_karsilama/meles_karsilama_ui.py",
    "Meles_Karsilama/meles_araclar.sh": "/usr/local/share/meles_karsilama/meles_araclar.sh",
    "Meles_Karsilama/meles_ince_ayar.sh": "/usr/local/share/meles_karsilama/meles_ince_ayar.sh",
    "Meles_Karsilama/meles_ince_ayar_ui.py": "/usr/local/share/meles_karsilama/meles_ince_ayar_ui.py",
    "Meles_Karsilama/meles_tur.sh": "/usr/local/share/meles_karsilama/meles_tur.sh",
    "Meles_Karsilama/meles_tur_ui.py": "/usr/local/share/meles_karsilama/meles_tur_ui.py",
    # Kurtarma / BSOD uygulama betikleri
    "meles-kurtarma.sh": "/usr/local/sbin/meles-kurtarma.sh",
    "meles-kurtarma-islem.sh": "/usr/local/sbin/meles-kurtarma-islem.sh",
    "meles-kurtarma-launcher.sh": "/usr/local/sbin/meles-kurtarma-launcher.sh",
    "meles-kurtarma-x.sh": "/usr/local/share/meles-kurtarma/meles-kurtarma-x.sh",
    "meles-kurtarma-test.sh": "/usr/local/bin/meles-kurtarma-test",
    "meles-bsod.sh": "/usr/local/sbin/meles-bsod.sh",
    "meles-bsod-tetikle.sh": "/usr/local/sbin/meles-bsod-tetikle.sh",
    "meles-hata-denetle.sh": "/usr/local/sbin/meles-hata-denetle.sh",
    "meles-kapatma-temizle.sh": "/usr/local/sbin/meles-kapatma-temizle.sh",
    "meles_bekci.sh": "/usr/local/sbin/meles-bekci",
}
SCRIPT_EXTS = tuple(sorted({Path(k).suffix.lower() for k in APP_FILE_MAP}))

STATE_DIR = Path.home() / ".config" / "meles_guncelleme"
STATE_FILE = STATE_DIR / "state.json"
CACHE_DIR = STATE_DIR / "downloads"
DEFAULT_TARGET_ROOT = Path(os.environ.get("MELES_UPDATE_ROOT", "/") or "/")
VERSION_REL_PATH = "etc/meles-version"


def parse_version_tuple(version_str: str):
    """'26S03' gibi sürüm metinlerini karşılaştırılabilir sayı demetine çevirir."""
    text = (version_str or "").strip().upper()
    m = re.match(r"^(\d+)[A-Z]+(\d+)(?:\.(\d+))?", text)
    if m:
        return (int(m.group(1)), int(m.group(2)), int(m.group(3) or 0))
    nums = [int(x) for x in re.findall(r"\d+", text)]
    return tuple(nums) if nums else (0,)


def extract_manifest_version(content: str) -> str:
    """melesguncelleme.sh içeriğinden MELES_SURUM değerini okur."""
    m = re.search(r'^\s*MELES_SURUM\s*=\s*["\']?([A-Za-z0-9._-]+)["\']?', content, re.M)
    if m:
        return m.group(1).strip()
    m2 = re.search(r"\b(\d{2}[A-Z]\d{2,})\b", content)
    if m2:
        return m2.group(1).strip()
    return ""


def git_blob_sha1(data: bytes) -> str:
    """GitHub Contents API ile birebir uyumlu Git blob SHA-1 hesaplar."""
    header = f"blob {len(data)}\0".encode("ascii")
    return hashlib.sha1(header + data).hexdigest()


def sha256_hex(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def is_elf_file(path: Path) -> bool:
    try:
        with open(path, "rb") as fh:
            return fh.read(4) == b"\x7fELF"
    except OSError:
        return False


def load_state() -> dict:
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    if STATE_FILE.is_file():
        try:
            return json.loads(STATE_FILE.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            pass
    return {
        "repo": DEFAULT_REPO,
        "branch": DEFAULT_BRANCH,
        "subdir": DEFAULT_SUBDIR,
        "target_root": str(DEFAULT_TARGET_ROOT),
        "local_version": read_local_version(),
        "file_shas": {},
        "last_check": "",
    }


def save_state(state: dict) -> None:
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    STATE_FILE.write_text(json.dumps(state, ensure_ascii=False, indent=2), encoding="utf-8")


def version_file_for(root: Path) -> Path:
    """Hedef sistem köküne göre /etc/meles-version yolunu döndürür."""
    root = Path(root or "/")
    return (root / VERSION_REL_PATH) if str(root) not in ("", "/") else Path("/") / VERSION_REL_PATH


def read_local_version(root: Path = None) -> str:
    vf = version_file_for(root if root is not None else DEFAULT_TARGET_ROOT)
    if vf.is_file():
        try:
            v = vf.read_text(encoding="utf-8", errors="ignore").strip()
            if v:
                return v
        except OSError:
            pass
    return DEFAULT_VERSION


def destination_for(name: str, root: Path = None) -> Path:
    """Depo dosyasını hedef sistem kökü altındaki kurulum yoluyla eşleştirir."""
    rel_dest = APP_FILE_MAP.get(name, "")
    if not rel_dest:
        return Path()
    base = Path(root if root is not None else DEFAULT_TARGET_ROOT)
    return base / rel_dest.lstrip("/")


def _run_privileged(argv) -> subprocess.CompletedProcess:
    """Gerekirse pkexec/sudo ile yönetici yetkisiyle komut çalıştırır."""
    if os.geteuid() == 0:
        return subprocess.run(argv, capture_output=True, text=True)
    last = None
    if shutil.which("pkexec") and (os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY")):
        last = subprocess.run(["pkexec", *argv], capture_output=True, text=True)
        if last.returncode == 0:
            return last
    if shutil.which("sudo"):
        res = subprocess.run(["sudo", "-n", *argv], capture_output=True, text=True)
        if res.returncode == 0:
            return res
        last = res
    if last is None:
        last = subprocess.CompletedProcess(argv, 1, "", "pkexec/sudo bulunamadı")
    return last


def install_staged_file(staged: Path, dest: Path) -> tuple:
    """Hazırlanan dosyayı hedefe atomik biçimde yazar; yetki yoksa pkexec/sudo dener."""
    try:
        dest.parent.mkdir(parents=True, exist_ok=True)
        tmp = dest.with_name(dest.name + ".meles-yeni")
        shutil.copy2(staged, tmp)
        os.chmod(tmp, 0o755)
        os.replace(tmp, dest)
        return True, ""
    except PermissionError:
        pass
    except OSError as exc:
        return False, f"yazma hatası: {exc}"

    # Yönetici yetkili kopyalama: geçici kopyayı okuyabilir bir yola al.
    try:
        if dest.parent.exists() is False:
            res = _run_privileged(["mkdir", "-p", str(dest.parent)])
            if res.returncode != 0:
                return False, (res.stderr or res.stdout or "hedef dizin oluşturulamadı").strip()
        tmp = CACHE_DIR / (staged.name + ".meles-yeni")
        CACHE_DIR.mkdir(parents=True, exist_ok=True)
        shutil.copy2(staged, tmp)
        os.chmod(tmp, 0o755)
        remote_tmp = str(dest) + ".meles-yeni"
        res = _run_privileged(["install", "-D", "-m", "0755", str(tmp), remote_tmp])
        if res.returncode != 0:
            return False, (res.stderr or res.stdout or "yönetici yetkisi gerekli").strip()
        res = _run_privileged(["mv", "-f", remote_tmp, str(dest)])
        tmp.unlink(missing_ok=True)
        if res.returncode != 0:
            return False, (res.stderr or res.stdout or "hedefe taşınamadı").strip()
        return True, ""
    except Exception as exc:
        return False, f"yönetici kopyalama hatası: {exc}"


def write_version_file(root: Path, version: str) -> tuple:
    """Hedef sistemdeki /etc/meles-version dosyasını yeni sürümle günceller."""
    vf = version_file_for(root)
    content = (version.strip() + "\n").encode("utf-8")
    try:
        vf.parent.mkdir(parents=True, exist_ok=True)
        vf.write_bytes(content)
        return True, ""
    except PermissionError:
        pass
    except OSError as exc:
        return False, f"sürüm dosyası yazılamadı: {exc}"
    try:
        tmp = CACHE_DIR / "meles-version.yeni"
        CACHE_DIR.mkdir(parents=True, exist_ok=True)
        tmp.write_bytes(content)
        os.chmod(tmp, 0o644)
        res = _run_privileged(["install", "-D", "-m", "0644", str(tmp), str(vf)])
        tmp.unlink(missing_ok=True)
        if res.returncode != 0:
            return False, (res.stderr or res.stdout or "sürüm dosyası için yönetici yetkisi gerekli").strip()
        return True, ""
    except Exception as exc:
        return False, f"sürüm dosyası yazma hatası: {exc}"


def send_notification(title: str, body: str, urgency: str = "normal") -> bool:
    """Masaüstü bildirimi gönderir (notify-send)."""
    notify_bin = shutil.which("notify-send")
    if not notify_bin:
        return False
    try:
        subprocess.Popen(
            [notify_bin, "-u", urgency, "-a", "Meles Güncelleme Merkezi", title, body],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        return True
    except OSError:
        return False


def raw_url(repo: str, branch: str, subdir: str, filename: str) -> str:
    parts = [p.strip("/") for p in (subdir, filename) if p.strip("/")]
    rel = "/".join(urllib.parse.quote(p) for p in parts)
    return f"https://raw.githubusercontent.com/{repo}/{branch}/{rel}"


def contents_api_url(repo: str, branch: str, path: str) -> str:
    rel = "/".join(urllib.parse.quote(p) for p in path.strip("/").split("/") if p)
    return f"https://api.github.com/repos/{repo}/contents/{rel}?ref={urllib.parse.quote(branch)}"


def http_get(url: str, timeout: int = 15, headers: dict = None) -> tuple:
    req_headers = {"User-Agent": "Meles-Guncelleme-Merkezi/1.0"}
    if headers:
        req_headers.update(headers)
    req = urllib.request.Request(url, headers=req_headers)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.status, resp.read(), dict(resp.headers)


def _list_remote_app_entries(repo: str, branch: str, subdir: str, errors: list) -> list:
    """Depodaki yalnızca APP_FILE_MAP'te tanımlı uygulama dosyalarını listeler."""
    dirs = [""] + sorted({str(Path(k).parent) for k in APP_FILE_MAP if "/" in k})
    entries_out = []
    seen = set()
    api_success = False
    for rel_dir in dirs:
        path = "/".join(x.strip("/") for x in (subdir, rel_dir) if x.strip("/"))
        api_url = contents_api_url(repo, branch, path)
        try:
            _, raw_list, _ = http_get(
                api_url,
                timeout=20,
                headers={"Accept": "application/vnd.github+json"},
            )
            entries = json.loads(raw_list.decode("utf-8", errors="replace"))
        except urllib.error.HTTPError as exc:
            errors.append(f"Dosya listesi alınamadı (HTTP {exc.code}): {api_url}")
            continue
        except Exception as exc:
            errors.append(f"Dosya listesi bağlantı hatası: {exc}")
            continue
        if not isinstance(entries, list):
            errors.append(f"Dosya listesi beklenen biçimde değil: {api_url}")
            continue
        api_success = True
        for entry in entries:
            if entry.get("type") != "file":
                continue
            fname = entry.get("name", "")
            rel_name = f"{rel_dir}/{fname}" if rel_dir else fname
            if rel_name not in APP_FILE_MAP or rel_name in seen:
                continue
            seen.add(rel_name)
            entries_out.append(
                {
                    "name": rel_name,
                    "dest": APP_FILE_MAP[rel_name],
                    "sha": entry.get("sha", ""),
                    "size": int(entry.get("size", 0)),
                    "download_url": entry.get("download_url")
                    or raw_url(repo, branch, subdir, rel_name),
                }
            )

    # GitHub Contents API'si (ör. anonim istek limiti) kullanılamıyorsa yalnızca
    # izin verilen uygulama dosyalarını ham (raw) adreslerden doğrula.
    if not entries_out and not api_success:
        raw_ok = False
        for rel_name, dest_rel in APP_FILE_MAP.items():
            url = raw_url(repo, branch, subdir, rel_name)
            try:
                _, data, _ = http_get(url, timeout=20)
            except Exception:
                continue
            raw_ok = True
            entries_out.append(
                {
                    "name": rel_name,
                    "dest": dest_rel,
                    "sha": git_blob_sha1(data),
                    "size": len(data),
                    "download_url": url,
                }
            )
        if raw_ok:
            errors.append("GitHub API listesi alınamadı; ham dosya adresleri kullanıldı.")
        else:
            errors.append("Uygulama dosyası listesi GitHub'dan alınamadı.")
    return entries_out


def check_remote_updates(repo: str, branch: str, subdir: str, local_version: str, known_shas: dict) -> dict:
    """Sunucudaki sürümü ve yalnızca Meles uygulama dosyalarını (.sh/.py) kontrol eder.

    Güncelleme yalnızca sunucudaki MELES_SURUM yerel sürümden yeniyse (ör. 26S03 -> 26S04)
    indirilebilir; uygulama dosyaları dışındaki derleme/çekirdek dosyaları listelenmez.
    """
    manifest_url = raw_url(repo, branch, subdir, MANIFEST_NAME)
    manifest_text = ""
    remote_version = ""
    errors = []

    try:
        _, raw_manifest, _ = http_get(manifest_url, timeout=15)
        manifest_text = raw_manifest.decode("utf-8", errors="replace")
        remote_version = extract_manifest_version(manifest_text)
    except urllib.error.HTTPError as exc:
        errors.append(f"{MANIFEST_NAME} okunamadı (HTTP {exc.code}): {manifest_url}")
    except Exception as exc:
        errors.append(f"{MANIFEST_NAME} bağlantı hatası: {exc}")

    remote_files = []
    for entry in _list_remote_app_entries(repo, branch, subdir, errors):
        prev_sha = known_shas.get(entry["name"], "")
        if not prev_sha:
            prev_sha = _find_local_blob_sha(entry["name"])
        if not prev_sha:
            status = "Yeni"
        elif prev_sha != entry["sha"]:
            status = "Güncellendi"
        else:
            status = "Güncel"
        entry["status"] = status
        remote_files.append(entry)

    ver_newer = bool(
        remote_version
        and parse_version_tuple(remote_version) > parse_version_tuple(local_version)
    )
    changed_files = [f for f in remote_files if f["status"] in ("Yeni", "Güncellendi")]
    # Sunucu sürümü daha yüksekse değişen dosyalar indirilir; SHA farkı tespit
    # edilemediyse (ör. yerelde derlenmiş ELF) yeni sürümün tüm uygulama dosyaları alınır.
    install_files = []
    if ver_newer:
        install_files = list(changed_files) if changed_files else list(remote_files)
    has_update = ver_newer and bool(install_files)

    return {
        "ok": not (errors and not remote_files and not remote_version),
        "errors": errors,
        "local_version": local_version,
        "remote_version": remote_version or local_version,
        "version_newer": ver_newer,
        "has_update": has_update,
        "manifest_text": manifest_text,
        "files": sorted(remote_files, key=lambda x: (x["status"] == "Güncel", x["name"])),
        "changed_files": changed_files,
        "install_files": install_files,
        "checked_at": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
    }


def _find_local_blob_sha(name: str) -> str:
    candidates = [CACHE_DIR / name.replace("/", "__")]
    dest = destination_for(name, DEFAULT_TARGET_ROOT)
    if str(dest) not in ("", "."):
        candidates.append(dest)
    for p in candidates:
        if p.is_file() and not is_elf_file(p):
            try:
                return git_blob_sha1(p.read_bytes())
            except OSError:
                pass
    return ""


def compile_if_possible(src: Path) -> tuple:
    """İndirilen .sh / .py / .cpp dosyasını araçlar varsa makine koduna (ELF) derler."""
    ext = src.suffix.lower()
    if ext == ".sh":
        if not shutil.which("shc"):
            return False, "shc yok — betik olarak bırakıldı"
        out_bin = src.with_name(src.name + ".bin")
        res = subprocess.run(["shc", "-r", "-f", str(src), "-o", str(out_bin)], capture_output=True)
        for leftover in (src.with_name(src.name + ".x.c"), src.with_name(src.name + ".bin.x.c")):
            leftover.unlink(missing_ok=True)
        if res.returncode == 0 and out_bin.is_file():
            out_bin.replace(src)
            src.chmod(0o755)
            return True, "SH -> ELF derlendi"
        out_bin.unlink(missing_ok=True)
        return False, "shc derlemesi başarısız — betik olarak bırakıldı"

    if ext == ".py":
        # PyQt5 arayüzleri ve __file__ kullanan betikler Cython --embed ile
        # derlenince __file__ tanımsız kalır (NameError). Bu dosyalar .py kalır.
        try:
            _py_text = src.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            _py_text = ""
        if "PyQt5" in _py_text or "__file__" in _py_text:
            return False, "PyQt5/__file__ kullanan betik — Python dosyası olarak bırakıldı"
        if not (shutil.which("cython3") and shutil.which("gcc") and shutil.which("python3-config")):
            return False, "cython3/gcc yok — Python dosyası olarak bırakıldı"
        safe_stem = src.stem.replace("-", "_")
        tmp_py = src.with_name(f"{safe_stem}_melesupd.py")
        tmp_c = tmp_py.with_suffix(".c")
        tmp_bin = tmp_py.with_suffix(".elf")
        try:
            shutil.copy2(src, tmp_py)
            c_res = subprocess.run(["cython3", "-3", "--embed", "-o", str(tmp_c), str(tmp_py)], capture_output=True)
            if c_res.returncode != 0:
                return False, "cython3 derlemesi başarısız — Python dosyası olarak bırakıldı"
            cflags = subprocess.check_output(["python3-config", "--cflags", "--embed"], text=True).split()
            ldflags = subprocess.check_output(["python3-config", "--ldflags", "--embed"], text=True).split()
            g_res = subprocess.run(["gcc", "-O2", "-s", str(tmp_c), *cflags, *ldflags, "-o", str(tmp_bin)], capture_output=True)
            if g_res.returncode == 0 and tmp_bin.is_file():
                tmp_bin.replace(src)
                src.chmod(0o755)
                return True, "PY -> ELF derlendi"
            return False, "gcc derlemesi başarısız — Python dosyası olarak bırakıldı"
        except Exception as exc:
            return False, f"PY derleme atlandı: {exc}"
        finally:
            tmp_py.unlink(missing_ok=True)
            tmp_c.unlink(missing_ok=True)
            tmp_bin.unlink(missing_ok=True)

    if ext == ".cpp":
        if not shutil.which("g++"):
            return False, "g++ yok — kaynak olarak bırakıldı"
        out_bin = src.with_suffix("")
        cmd = ["g++", "-std=c++14", "-O2", "-s", str(src), "-o", str(out_bin)]
        res = subprocess.run(cmd, capture_output=True)
        if res.returncode == 0 and out_bin.is_file():
            out_bin.chmod(0o755)
            return True, f"CPP -> ELF derlendi ({out_bin.name})"
        return False, "g++ derlemesi başarısız (ek Qt/kütüphane gerekebilir)"

    return False, "Derleme gerekmiyor"


def apply_dark_palette(app):
    pal = QPalette()
    pal.setColor(QPalette.Window, QColor("#0d1117"))
    pal.setColor(QPalette.WindowText, QColor("#f3f6fa"))
    pal.setColor(QPalette.Base, QColor("#11161f"))
    pal.setColor(QPalette.AlternateBase, QColor("#161d26"))
    pal.setColor(QPalette.Text, QColor("#f3f6fa"))
    pal.setColor(QPalette.Button, QColor("#1d2633"))
    pal.setColor(QPalette.ButtonText, QColor("#f3f6fa"))
    pal.setColor(QPalette.Highlight, QColor("#38bdf8"))
    pal.setColor(QPalette.HighlightedText, QColor("#07131d"))
    app.setPalette(pal)


class CheckWorker(QThread):
    done = pyqtSignal(dict)

    def __init__(self, repo, branch, subdir, local_version, known_shas):
        super().__init__()
        self.repo = repo
        self.branch = branch
        self.subdir = subdir
        self.local_version = local_version
        self.known_shas = dict(known_shas)

    def run(self):
        result = check_remote_updates(
            self.repo, self.branch, self.subdir, self.local_version, self.known_shas
        )
        self.done.emit(result)


class DownloadWorker(QThread):
    progress = pyqtSignal(int, str)
    done = pyqtSignal(bool, str, dict)

    def __init__(self, files, target_root: Path, compile_elf: bool, new_version: str):
        super().__init__()
        self.files = list(files)
        self.target_root = Path(target_root or "/")
        self.compile_elf = compile_elf
        self.new_version = new_version

    def run(self):
        staging = Path(tempfile.mkdtemp(prefix="meles-guncelleme-"))
        CACHE_DIR.mkdir(parents=True, exist_ok=True)
        logs = []
        updated_shas = {}
        ok_count = 0
        fail_count = 0
        version_written = False
        total = max(len(self.files), 1)
        try:
            for idx, item in enumerate(self.files, 1):
                name = item["name"]
                dest = destination_for(name, self.target_root)
                if not str(dest) or str(dest) == ".":
                    logs.append(f"! {name} — uygulama dosyası olmadığı için atlandı")
                    fail_count += 1
                    continue
                url = item["download_url"]
                pct = int((idx - 1) * 100 / total)
                self.progress.emit(pct, f"İndiriliyor: {name} ({idx}/{len(self.files)})")
                try:
                    _, data, _ = http_get(url, timeout=30)
                    staged = staging / dest.name
                    staged.write_bytes(data)
                    if name.endswith((".sh", ".py")):
                        staged.chmod(0o755)
                    try:
                        (CACHE_DIR / name.replace("/", "__")).write_bytes(data)
                    except OSError:
                        pass
                    msg = f"✓ {name} ({len(data)} bayt) indirildi → {dest}"
                    if self.compile_elf:
                        compiled, cmsg = compile_if_possible(staged)
                        if cmsg:
                            msg += f" — {cmsg}"
                    ok, emsg = install_staged_file(staged, dest)
                    if not ok:
                        fail_count += 1
                        logs.append(f"✗ {name} hedefe yazılamadı: {emsg}")
                        continue
                    updated_shas[name] = item.get("sha") or git_blob_sha1(data)
                    ok_count += 1
                    logs.append(msg)
                except Exception as exc:
                    fail_count += 1
                    logs.append(f"✗ {name} indirilemedi: {exc}")
            if ok_count > 0 or not self.files:
                wrote, verr = write_version_file(self.target_root, self.new_version)
                if wrote:
                    version_written = True
                    logs.append(f"✓ Sürüm dosyası güncellendi: {version_file_for(self.target_root)} → {self.new_version}")
                else:
                    fail_count += 1
                    logs.append(f"✗ Sürüm dosyası güncellenemedi: {verr}")
        finally:
            shutil.rmtree(staging, ignore_errors=True)
        self.progress.emit(100, "İşlem tamamlandı.")
        summary = "\n".join(logs) if logs else "İndirilecek dosya seçilmedi."
        success = (fail_count == 0 and ok_count > 0) or (not self.files and version_written)
        if not self.files:
            success = version_written
        self.done.emit(
            success,
            summary,
            {
                "shas": updated_shas,
                "version": self.new_version if version_written else "",
                "version_written": version_written,
            },
        )


class TestTransferWorker(QThread):
    done = pyqtSignal(bool, str, str)

    def __init__(self, mode, url, token="", payload_bytes=b"", save_path=""):
        super().__init__()
        self.mode = mode
        self.url = url
        self.token = token
        self.payload_bytes = payload_bytes
        self.save_path = save_path

    def run(self):
        if self.mode == "download":
            try:
                status, data, _ = http_get(self.url, timeout=20)
                if self.save_path:
                    Path(self.save_path).write_bytes(data)
                preview = data[:1200].decode("utf-8", errors="replace")
                info = (
                    f"HTTP {status} — {len(data)} bayt alındı\n"
                    f"SHA-256: {sha256_hex(data)}\n"
                    f"URL: {self.url}"
                )
                if self.save_path:
                    info += f"\nKaydedildi: {self.save_path}"
                self.done.emit(True, info, preview)
            except urllib.error.HTTPError as exc:
                self.done.emit(False, f"Sunucu hatası (HTTP {exc.code})", str(exc))
            except Exception as exc:
                self.done.emit(False, f"Alma hatası: {exc}", "")
        else:
            if not self.token:
                self.done.emit(
                    False,
                    "GitHub'a dosya göndermek için Personal Access Token (repo içeriği yazma yetkili) gereklidir.",
                    "Token girilmediği için yükleme isteği gönderilmedi.\n"
                    f"Hedef URL: {self.url}\n"
                    f"Gönderilecek veri boyutu: {len(self.payload_bytes)} bayt\n"
                    f"SHA-256: {sha256_hex(self.payload_bytes)}",
                )
                return
            try:
                headers = {
                    "Authorization": f"Bearer {self.token}",
                    "Accept": "application/vnd.github+json",
                    "User-Agent": "Meles-Guncelleme-Merkezi/1.0",
                    "Content-Type": "application/json",
                }
                existing_sha = None
                try:
                    req_get = urllib.request.Request(self.url, headers=headers)
                    with urllib.request.urlopen(req_get, timeout=15) as resp:
                        existing = json.loads(resp.read().decode("utf-8", errors="replace"))
                        existing_sha = existing.get("sha")
                except urllib.error.HTTPError as exc:
                    if exc.code != 404:
                        raise
                body = {
                    "message": "Meles Güncelleme Merkezi test dosyası yüklemesi",
                    "content": base64.b64encode(self.payload_bytes).decode("ascii"),
                }
                if existing_sha:
                    body["sha"] = existing_sha
                req = urllib.request.Request(
                    self.url,
                    data=json.dumps(body).encode("utf-8"),
                    headers=headers,
                    method="PUT",
                )
                with urllib.request.urlopen(req, timeout=25) as resp:
                    resp_text = resp.read().decode("utf-8", errors="replace")
                    self.done.emit(
                        True,
                        f"HTTP {resp.status} — Test dosyası sunucuya gönderildi ({len(self.payload_bytes)} bayt).",
                        resp_text[:1500],
                    )
            except urllib.error.HTTPError as exc:
                err_body = exc.read().decode("utf-8", errors="replace") if exc.fp else ""
                self.done.emit(False, f"Yükleme hatası (HTTP {exc.code})", err_body[:1500])
            except Exception as exc:
                self.done.emit(False, f"Gönderme hatası: {exc}", "")


class UpdateCenterWindow(QMainWindow):
    def __init__(self):
        super().__init__()
        self.state = load_state()
        self.state["local_version"] = read_local_version(Path(self.state.get("target_root") or "/"))
        self.last_check_result = None
        self.worker = None

        self.setWindowTitle("Meles Güncelleme Merkezi")
        self.resize(980, 740)
        self.setMinimumSize(760, 560)

        root = QWidget()
        root.setObjectName("surface")
        self.setCentralWidget(root)
        main = QVBoxLayout(root)
        main.setContentsMargins(20, 18, 20, 18)
        main.setSpacing(12)

        # Üst başlık
        header = QHBoxLayout()
        title_col = QVBoxLayout()
        title_col.setSpacing(2)
        h_lbl = QLabel("MELES GÜNCELLEME MERKEZİ")
        h_lbl.setObjectName("heading")
        sub_lbl = QLabel("GitHub sunucusundan yalnızca Meles uygulamalarını (.py/.sh) kontrol et, indir ve sisteme işle")
        sub_lbl.setObjectName("muted")
        title_col.addWidget(h_lbl)
        title_col.addWidget(sub_lbl)
        header.addLayout(title_col, 1)

        self.ver_badge = QLabel(f"Sürüm: {self.state.get('local_version', DEFAULT_VERSION)}")
        self.ver_badge.setObjectName("badge")
        header.addWidget(self.ver_badge, 0, Qt.AlignVCenter)
        main.addLayout(header)

        tabs = QTabWidget()
        tabs.addTab(self._build_update_tab(), "Sistem Güncellemeleri")
        tabs.addTab(self._build_test_tab(), "Test Dosya Gönder / Al")
        tabs.addTab(self._build_settings_tab(), "Sunucu Bilgileri")
        main.addWidget(tabs, 1)

        self.setStyleSheet(
            """
            QWidget#surface { background:#0d1117; color:#f3f6fa; }
            QLabel#heading { font-size:21px; font-weight:700; letter-spacing:1.5px; color:#fff; }
            QLabel#muted { color:#9fb2c6; font-size:12px; }
            QLabel#badge {
                background:#162436; color:#7dd3fc; border:1px solid #35506b;
                border-radius:10px; padding:6px 12px; font-weight:700;
            }
            QLabel#infoNote {
                background:#1b2433; color:#fde68a; border:1px solid #6b5a23;
                border-radius:8px; padding:9px 12px; font-size:12px; font-weight:600;
            }
            QFrame#card {
                background:#141b24; border:1px solid #263242; border-radius:12px;
            }
            QLineEdit, QTextEdit, QTableWidget {
                background:#10161e; color:#f3f6fa; border:1px solid #2c3a4b;
                border-radius:8px; padding:6px 8px;
            }
            QHeaderView::section {
                background:#1a2430; color:#cfe8ff; border:none; padding:6px; font-weight:700;
            }
            QPushButton {
                background:#1f2a38; color:#f3f6fa; border:1px solid #384a5e;
                border-radius:8px; padding:8px 14px; font-weight:600;
            }
            QPushButton:hover { background:#2a394c; border-color:#38bdf8; }
            QPushButton#primary {
                background:#38bdf8; color:#07131d; border-color:#38bdf8; font-weight:700;
            }
            QPushButton#primary:hover { background:#7dd3fc; }
            QPushButton:disabled { color:#64748b; background:#161e29; border-color:#233040; }
            QProgressBar {
                background:#10161e; border:1px solid #2c3a4b; border-radius:6px;
                text-align:center; color:#fff;
            }
            QProgressBar::chunk { background:#38bdf8; border-radius:5px; }
            QTabWidget::pane { border:1px solid #263242; border-radius:10px; background:#111821; }
            QTabBar::tab {
                background:#161e29; color:#9fb2c6; padding:9px 16px;
                border:1px solid #263242; border-bottom:none; border-top-left-radius:8px; border-top-right-radius:8px;
            }
            QTabBar::tab:selected { background:#111821; color:#fff; font-weight:700; }
            """
        )

    def _build_update_tab(self):
        w = QWidget()
        lay = QVBoxLayout(w)
        lay.setContentsMargins(14, 14, 14, 14)
        lay.setSpacing(10)

        status_card = QFrame()
        status_card.setObjectName("card")
        sl = QHBoxLayout(status_card)
        sl.setContentsMargins(14, 12, 14, 12)
        self.status_lbl = QLabel("Durum: Henüz kontrol edilmedi. 'Güncellemeleri Kontrol Et' düğmesine basın.")
        self.status_lbl.setWordWrap(True)
        sl.addWidget(self.status_lbl, 1)

        self.check_btn = QPushButton("Güncellemeleri Kontrol Et")
        self.check_btn.setObjectName("primary")
        self.check_btn.clicked.connect(self.start_check)
        sl.addWidget(self.check_btn)
        lay.addWidget(status_card)

        self.info_note = QLabel("ℹ " + INFO_NOTE)
        self.info_note.setObjectName("infoNote")
        self.info_note.setWordWrap(True)
        lay.addWidget(self.info_note)

        self.file_table = QTableWidget(0, 5)
        self.file_table.setHorizontalHeaderLabels(["Dosya", "Hedef Yol", "Durum", "Boyut (bayt)", "Git SHA"])
        self.file_table.horizontalHeader().setSectionResizeMode(0, QHeaderView.ResizeToContents)
        self.file_table.horizontalHeader().setSectionResizeMode(1, QHeaderView.Stretch)
        self.file_table.horizontalHeader().setSectionResizeMode(2, QHeaderView.ResizeToContents)
        self.file_table.horizontalHeader().setSectionResizeMode(3, QHeaderView.ResizeToContents)
        self.file_table.horizontalHeader().setSectionResizeMode(4, QHeaderView.ResizeToContents)
        self.file_table.setEditTriggers(QTableWidget.NoEditTriggers)
        lay.addWidget(self.file_table, 1)

        opt_row = QHBoxLayout()
        self.compile_cb = QCheckBox("İndirilen uygulama dosyalarını makine koduna (ELF) derle/şifrele (araçlar varsa)")
        self.compile_cb.setChecked(True)
        opt_row.addWidget(self.compile_cb, 1)

        self.apt_btn = QPushButton("APT Paket Güncelleme")
        self.apt_btn.clicked.connect(self.open_apt_updater)
        opt_row.addWidget(self.apt_btn)

        self.install_btn = QPushButton("Güncellemeleri İndir ve Yükle")
        self.install_btn.setObjectName("primary")
        self.install_btn.setEnabled(False)
        self.install_btn.clicked.connect(self.start_install)
        opt_row.addWidget(self.install_btn)
        lay.addLayout(opt_row)

        self.progress = QProgressBar()
        self.progress.setValue(0)
        lay.addWidget(self.progress)

        self.log_box = QTextEdit()
        self.log_box.setReadOnly(True)
        self.log_box.setMaximumHeight(130)
        self.log_box.setPlaceholderText("Güncelleme kayıtları burada görünür...")
        lay.addWidget(self.log_box)
        return w

    def _build_test_tab(self):
        w = QWidget()
        lay = QVBoxLayout(w)
        lay.setContentsMargins(14, 14, 14, 14)
        lay.setSpacing(12)

        # Alma (GET)
        dl_card = QFrame()
        dl_card.setObjectName("card")
        dl_lay = QVBoxLayout(dl_card)
        dl_lay.setContentsMargins(14, 12, 14, 12)
        dl_lay.addWidget(QLabel("Sunucudan Test Dosyası Al (İndir)"))
        r1 = QHBoxLayout()
        self.dl_file_edit = QLineEdit(MANIFEST_NAME)
        self.dl_file_edit.setPlaceholderText("Örn: melesguncelleme.sh")
        r1.addWidget(self.dl_file_edit, 1)
        dl_btn = QPushButton("Sunucudan Al")
        dl_btn.setObjectName("primary")
        dl_btn.clicked.connect(self.test_download)
        r1.addWidget(dl_btn)
        dl_save_btn = QPushButton("Al ve Kaydet...")
        dl_save_btn.clicked.connect(lambda: self.test_download(save=True))
        r1.addWidget(dl_save_btn)
        dl_lay.addLayout(r1)
        lay.addWidget(dl_card)

        # Gönderme (PUT)
        up_card = QFrame()
        up_card.setObjectName("card")
        up_lay = QVBoxLayout(up_card)
        up_lay.setContentsMargins(14, 12, 14, 12)
        up_lay.addWidget(QLabel("Sunucuya Test Dosyası Gönder (GitHub API PUT)"))
        r2 = QHBoxLayout()
        self.up_target_edit = QLineEdit("test_dosya.txt")
        self.up_target_edit.setPlaceholderText("Sunucudaki dosya adı (ör: test_dosya.txt)")
        r2.addWidget(self.up_target_edit, 1)
        self.up_token_edit = QLineEdit()
        self.up_token_edit.setEchoMode(QLineEdit.Password)
        self.up_token_edit.setPlaceholderText("GitHub Token (isteğe bağlı, yazma için gerekli)")
        r2.addWidget(self.up_token_edit, 1)
        up_lay.addLayout(r2)

        r3 = QHBoxLayout()
        self.up_content_edit = QLineEdit(f"Meles OS test verisi — {datetime.now().strftime('%Y-%m-%d %H:%M')}")
        r3.addWidget(self.up_content_edit, 1)
        up_btn = QPushButton("Metni Gönder")
        up_btn.clicked.connect(lambda: self.test_upload(from_file=False))
        r3.addWidget(up_btn)
        up_file_btn = QPushButton("Dosya Seç ve Gönder...")
        up_file_btn.clicked.connect(lambda: self.test_upload(from_file=True))
        r3.addWidget(up_file_btn)
        up_lay.addLayout(r3)
        lay.addWidget(up_card)

        self.test_status_lbl = QLabel("Test çıktısı:")
        self.test_status_lbl.setObjectName("muted")
        lay.addWidget(self.test_status_lbl)

        self.test_out = QTextEdit()
        self.test_out.setReadOnly(True)
        lay.addWidget(self.test_out, 1)
        return w

    def _build_settings_tab(self):
        w = QWidget()
        lay = QVBoxLayout(w)
        lay.setContentsMargins(14, 14, 14, 14)
        lay.setSpacing(10)

        card = QFrame()
        card.setObjectName("card")
        cl = QVBoxLayout(card)
        cl.setContentsMargins(16, 14, 16, 14)
        cl.setSpacing(8)

        self.repo_edit = QLineEdit(self.state.get("repo", DEFAULT_REPO))
        self.branch_edit = QLineEdit(self.state.get("branch", DEFAULT_BRANCH))
        self.subdir_edit = QLineEdit(self.state.get("subdir", DEFAULT_SUBDIR))
        self.target_dir_edit = QLineEdit(str(self.state.get("target_root") or DEFAULT_TARGET_ROOT))

        for label, widget in (
            ("GitHub Deposu (sahip/depo):", self.repo_edit),
            ("Dal (branch):", self.branch_edit),
            ("Alt Klasör:", self.subdir_edit),
            ("Hedef Sistem Kök Dizini (gelişmiş, normalde /):", self.target_dir_edit),
        ):
            cl.addWidget(QLabel(label))
            cl.addWidget(widget)

        save_btn = QPushButton("Ayarları Kaydet")
        save_btn.setObjectName("primary")
        save_btn.clicked.connect(self.save_settings)
        cl.addWidget(save_btn, 0, Qt.AlignRight)

        note = QLabel(
            "Güvenlik notu: Herkese açık GitHub deposundaki uygulama dosyaları herkes tarafından "
            "okunabilir. Bu dosyalara asla şifre veya API anahtarı eklemeyin. "
            "Sürüm kontrolü melesguncelleme.sh içindeki MELES_SURUM değeri ile yapılır (ör: 26S03 → 26S04). "
            "Yeni sürüm yalnızca sunucudaki sürüm mevcut sürümden yüksekse indirilir; "
            "yalnızca uygulama dosyaları güncellenir, derleme/çekirdek betikleri ve çekirdek değiştirilmez."
        )
        note.setObjectName("muted")
        note.setWordWrap(True)
        cl.addWidget(note)

        info_note = QLabel("ℹ " + INFO_NOTE)
        info_note.setObjectName("infoNote")
        info_note.setWordWrap(True)
        cl.addWidget(info_note)

        lay.addWidget(card)
        lay.addStretch(1)
        return w

    def save_settings(self):
        self.state["repo"] = self.repo_edit.text().strip() or DEFAULT_REPO
        self.state["branch"] = self.branch_edit.text().strip() or DEFAULT_BRANCH
        self.state["subdir"] = self.subdir_edit.text().strip("/")
        root_text = self.target_dir_edit.text().strip() or "/"
        self.state["target_root"] = root_text
        self.state["local_version"] = read_local_version(Path(root_text))
        self.ver_badge.setText(f"Sürüm: {self.state['local_version']}")
        save_state(self.state)
        self.log_box.append("Sunucu ayarları kaydedildi.")

    def start_check(self):
        self.save_settings()
        self.check_btn.setEnabled(False)
        self.install_btn.setEnabled(False)
        self.status_lbl.setText("Sunucu kontrol ediliyor...")
        self.progress.setRange(0, 0)
        self.worker = CheckWorker(
            self.state["repo"],
            self.state["branch"],
            self.state["subdir"],
            self.state.get("local_version", DEFAULT_VERSION),
            self.state.get("file_shas", {}),
        )
        self.worker.done.connect(self._on_check_done)
        self.worker.start()

    def _on_check_done(self, res: dict):
        self.progress.setRange(0, 100)
        self.progress.setValue(100)
        self.check_btn.setEnabled(True)
        self.last_check_result = res

        self.file_table.setRowCount(0)
        for f in res.get("files", []):
            row = self.file_table.rowCount()
            self.file_table.insertRow(row)
            self.file_table.setItem(row, 0, QTableWidgetItem(f["name"]))
            self.file_table.setItem(row, 1, QTableWidgetItem(f.get("dest", "")))
            st_item = QTableWidgetItem(f["status"])
            if f["status"] == "Yeni":
                st_item.setForeground(QColor("#38bdf8"))
            elif f["status"] == "Güncellendi":
                st_item.setForeground(QColor("#f59e0b"))
            else:
                st_item.setForeground(QColor("#4ade80"))
            self.file_table.setItem(row, 2, st_item)
            self.file_table.setItem(row, 3, QTableWidgetItem(str(f["size"])))
            self.file_table.setItem(row, 4, QTableWidgetItem(f["sha"][:10]))

        for err in res.get("errors", []):
            self.log_box.append(f"[UYARI] {err}")

        if not res.get("ok"):
            self.status_lbl.setText("Sunucuya ulaşılamadı. İnternet bağlantısını ve depo adresini kontrol edin.")
            return

        rv = res.get("remote_version", "")
        lv = res.get("local_version", "")
        install_files = res.get("install_files", [])
        if res.get("has_update"):
            msg = (
                f"Uygulama güncellemesi mevcut! Yerel: {lv} → Sunucu: {rv} "
                f"({len(install_files)} uygulama dosyası güncellenecek)"
            )
            self.status_lbl.setText(msg)
            self.install_btn.setEnabled(bool(install_files))
            self.log_box.append(f"[{res['checked_at']}] {msg}")
            self.log_box.append("Not: " + INFO_NOTE)
            send_notification("Meles OS Güncellemesi Geldi", f"Yeni sürüm: {rv} ({len(install_files)} uygulama dosyası).")
        elif res.get("version_newer"):
            msg = f"Yeni sürüm ({rv}) bulundu ancak indirilecek uygulama dosyası yok."
            self.status_lbl.setText(msg)
            self.install_btn.setEnabled(False)
            self.log_box.append(f"[{res['checked_at']}] {msg}")
        elif res.get("changed_files"):
            msg = (
                f"Bilgisayarınız güncel. (Sürüm: {lv}; sunucudaki sürüm {rv} daha yeni olmadığı için "
                "uygulama güncellemesi yüklenmez.)"
            )
            self.status_lbl.setText(msg)
            self.install_btn.setEnabled(False)
            self.log_box.append(f"[{res['checked_at']}] {msg}")
        else:
            msg = f"Bilgisayarınız güncel. (Sürüm: {lv})"
            self.status_lbl.setText(msg)
            self.install_btn.setEnabled(False)
            self.log_box.append(f"[{res['checked_at']}] {msg}")

    def start_install(self):
        if not self.last_check_result:
            return
        if not self.last_check_result.get("version_newer"):
            QMessageBox.information(
                self,
                "Bilgisayarınız Güncel",
                "Sunucudaki sürüm mevcut sürümden yeni değil.\n\n" + INFO_NOTE,
            )
            return
        targets = self.last_check_result.get("install_files", [])
        if not targets:
            QMessageBox.information(self, "Bilgisayarınız Güncel", "İndirilecek yeni veya değişmiş uygulama dosyası bulunmuyor.")
            return
        target_root = Path(self.target_dir_edit.text().strip() or "/")
        self.install_btn.setEnabled(False)
        self.check_btn.setEnabled(False)
        self.progress.setValue(0)
        self.worker = DownloadWorker(
            targets,
            target_root,
            self.compile_cb.isChecked(),
            self.last_check_result.get("remote_version", self.state.get("local_version", DEFAULT_VERSION)),
        )
        self.worker.progress.connect(lambda p, m: (self.progress.setValue(p), self.status_lbl.setText(m)))
        self.worker.done.connect(self._on_install_done)
        self.worker.start()

    def _on_install_done(self, ok: bool, summary: str, payload: dict):
        self.check_btn.setEnabled(True)
        self.log_box.append(summary)
        if ok:
            self.state.setdefault("file_shas", {}).update(payload.get("shas", {}))
            if payload.get("version"):
                self.state["local_version"] = payload["version"]
                self.ver_badge.setText(f"Sürüm: {payload['version']}")
            save_state(self.state)
            self.status_lbl.setText(f"Uygulama güncellemesi tamamlandı. Sürüm: {self.state['local_version']}")
            self.log_box.append("Not: " + INFO_NOTE)
            send_notification("Meles Güncelleme Tamamlandı", f"Uygulamalar {self.state['local_version']} sürümüne güncellendi.")
            self.install_btn.setEnabled(False)
        else:
            self.status_lbl.setText("Güncelleme sırasında hata oluştu. Kayıtları kontrol edin.")
            self.install_btn.setEnabled(True)

    def test_download(self, save=False):
        fname = self.dl_file_edit.text().strip() or MANIFEST_NAME
        url = raw_url(self.state["repo"], self.state["branch"], self.state["subdir"], fname)
        save_path = ""
        if save:
            save_path, _ = QFileDialog.getSaveFileName(self, "Test Dosyasını Kaydet", str(Path.home() / fname))
            if not save_path:
                return
        self.test_status_lbl.setText(f"İndiriliyor: {url}")
        self.worker = TestTransferWorker("download", url, save_path=save_path)
        self.worker.done.connect(self._on_test_done)
        self.worker.start()

    def test_upload(self, from_file=False):
        remote_name = self.up_target_edit.text().strip() or "test_dosya.txt"
        rel = f"{self.state['subdir'].strip('/')}/{remote_name}" if self.state["subdir"].strip("/") else remote_name
        url = contents_api_url(self.state["repo"], self.state["branch"], rel).split("?")[0]
        if from_file:
            chosen, _ = QFileDialog.getOpenFileName(self, "Gönderilecek Test Dosyasını Seç", str(Path.home()))
            if not chosen:
                return
            payload = Path(chosen).read_bytes()
        else:
            payload = self.up_content_edit.text().encode("utf-8")
        token = self.up_token_edit.text().strip()
        self.test_status_lbl.setText(f"Gönderiliyor: {url}")
        self.worker = TestTransferWorker("upload", url, token=token, payload_bytes=payload)
        self.worker.done.connect(self._on_test_done)
        self.worker.start()

    def _on_test_done(self, ok: bool, info: str, preview: str):
        prefix = "✓ " if ok else "✗ "
        self.test_status_lbl.setText(prefix + info.splitlines()[0])
        self.test_out.setPlainText(f"{info}\n\n--- İçerik / Yanıt ---\n{preview}")

    def open_apt_updater(self):
        apt_bin = "/usr/local/bin/meles-guncelleme-merkezi"
        if os.path.exists(apt_bin):
            subprocess.Popen([apt_bin], start_new_session=True)
        else:
            QMessageBox.information(self, "APT Güncelleyici", f"APT güncelleyici bulunamadı: {apt_bin}")


def cli_check_notify():
    state = load_state()
    local_version = read_local_version(Path(state.get("target_root") or "/"))
    res = check_remote_updates(
        state["repo"], state["branch"], state["subdir"], local_version, state.get("file_shas", {})
    )
    if not res["ok"]:
        print("HATA: " + "; ".join(res["errors"]))
        return 1
    if res["has_update"]:
        msg = f"Yeni sürüm: {res['remote_version']} ({len(res['install_files'])} uygulama dosyası)"
        print("GUNCELLEME_VAR: " + msg)
        send_notification("Meles OS Güncellemesi Geldi", msg, urgency="normal")
        return 0
    print(f"Bilgisayarınız güncel. (Sürüm: {res['local_version']})")
    return 0


def main():
    if "--check-notify" in sys.argv:
        sys.exit(cli_check_notify())
    app = QApplication(sys.argv)
    apply_dark_palette(app)
    win = UpdateCenterWindow()
    win.show()
    sys.exit(app.exec_())


if __name__ == "__main__":
    main()
