"""Build the game addon. The desktop host owns credentials and pre-login runtime."""
import argparse
import hashlib
import shutil
import zipfile
from pathlib import Path

repo = Path(__file__).resolve().parents[1]
addon = repo / "addon/KikitaWoWAdvancedLogin"
parser = argparse.ArgumentParser()
parser.add_argument("--sync", action="store_true", help="Refresh shared files from sibling repositories")
args = parser.parse_args()
if args.sync:
    shared = repo.parent / ".github/shared"
    for name in ("Locale.lua", "Locale-enUS.lua", "Locale-ruRU.lua", "UI.lua", "Json.lua", "SettingsIO.lua", "TransferUI.lua"):
        (addon / "Lib").mkdir(exist_ok=True)
        shutil.copyfile(shared / name, addon / "Lib" / name)
    shutil.copyfile(repo.parent / "kikita-wow-ui/KikitaWoWUI/Media/Kikita-logo.tga", addon / "Lib/Kikita-logo.tga")

toc = (addon / "KikitaWoWAdvancedLogin.toc").read_text(encoding="utf-8-sig")
for line in toc.splitlines():
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    if "/" in line or not (addon / line.replace("\\", "/")).is_file():
        raise ValueError(f"Недопустимый путь TOC: {line}")
if "## Interface: 30300" not in toc.splitlines():
    raise ValueError("Неверный Interface")

dist = repo / "dist"
dist.mkdir(exist_ok=True)
output = dist / "kikita-wow-advanced-login.zip"
files = [p for p in addon.rglob("*") if p.is_file()]
with zipfile.ZipFile(output, "w", compression=zipfile.ZIP_DEFLATED) as archive:
    def add(name, data):
        entry = zipfile.ZipInfo("KikitaWoWAdvancedLogin/" + name)
        entry.compress_type = zipfile.ZIP_DEFLATED
        entry.external_attr = 0o100644 << 16
        archive.writestr(entry, data)
    for file in sorted(files):
        add(file.relative_to(addon).as_posix(), file.read_bytes())
    add("LICENSE", (repo / "LICENSE").read_bytes())
digest = hashlib.sha256(output.read_bytes()).hexdigest()
(dist / "SHA256SUMS.txt").write_text(f"{digest}  {output.name}\n", encoding="utf-8")
print(output)
