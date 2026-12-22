"""Build install/littlescholar.koplugin.zip with only what the Kindle needs."""
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "install/littlescholar.koplugin.zip"
OUT.parent.mkdir(exist_ok=True)
files = [ROOT / name for name in ("main.lua", "_meta.lua", "LICENSE", "THIRD_PARTY_NOTICES.md")]
for folder in ("lib", "data", "art"):
    files += sorted(p for p in (ROOT / folder).rglob("*") if p.is_file())
with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
    for f in files:
        z.write(f, "littlescholar.koplugin/" + f.relative_to(ROOT).as_posix())
print(f"{OUT}: {len(files)} files, {OUT.stat().st_size / 1e6:.1f} MB")
