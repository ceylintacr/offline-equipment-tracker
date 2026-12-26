"""Motoru derler, scenarios/ altındaki her senaryoyu çalıştırıp expected.jsonl ile karşılaştırır.

python tools/run_scenarios.py [senaryo adı ...]
"""
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

KOK = Path(__file__).resolve().parent.parent
SENARYOLAR = KOK / "scenarios"


def derle(motor: Path, exe: Path) -> bool:
    dart = shutil.which("dart") or sys.exit("dart bulunamadı")
    r = subprocess.run([dart, "compile", "exe", str(motor / "bin" / "run.dart"), "-o", str(exe)],
                       cwd=motor, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    return r.returncode == 0


def oku(metin: str) -> list:
    return [json.loads(s) for s in metin.splitlines() if s.strip()]


def hatalar(exe: Path, klasor: Path) -> list:
    """Beklenenden farklı satırlar: (satır no, beklenen, üretilen). Fazladan alan serbesttir."""
    beklenen = oku((klasor / "expected.jsonl").read_text(encoding="utf-8"))
    try:
        cikti = subprocess.run([str(exe), str(klasor / "start.json"), str(klasor / "commands.jsonl")],
                               stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=60).stdout
        uretilen = oku(cikti.decode("utf-8"))
    except (subprocess.TimeoutExpired, ValueError):
        uretilen = []
    farkli = []
    for i in range(max(len(beklenen), len(uretilen))):
        b = beklenen[i] if i < len(beklenen) else None
        u = uretilen[i] if i < len(uretilen) else None
        if b is None or u is None or any(a not in u or u[a] != d for a, d in b.items()):
            farkli.append((i + 1, b, u))
    return farkli


def klasorler(adlar=()) -> list:
    return [k for k in sorted(SENARYOLAR.iterdir()) if k.is_dir() and (not adlar or k.name in adlar)]


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8")
    kotu = 0
    with tempfile.TemporaryDirectory() as gecici:
        exe = Path(gecici) / "engine.exe"
        if not derle(KOK / "engine", exe):
            sys.exit("Motor derlenemedi.")
        for klasor in klasorler(sys.argv[1:]):
            farkli = hatalar(exe, klasor)
            kotu += bool(farkli)
            print(f"{'FAIL' if farkli else 'ok':5}{klasor.name}")
            for no, b, u in farkli:
                print(f"     line {no}\n       expected {b}\n       got      {u}")
    return 1 if kotu else 0


if __name__ == "__main__":
    sys.exit(main())
