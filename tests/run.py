"""Exercise the packaged addon in Lua 5.1, in real TOC order."""
import argparse
import io
import zipfile
from pathlib import Path
from lupa import lua51

repo = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument("--ui", type=Path, help="Optional KikitaWoWUI source directory")
args = parser.parse_args()
folder = "KikitaWoWAdvancedLogin"
with zipfile.ZipFile(repo / "dist/kikita-wow-advanced-login.zip") as archive:
    names = archive.namelist()
    assert all(n.startswith(folder + "/") and "\\" not in n and ".." not in n.split("/") for n in names)
    toc = archive.read(folder + "/" + folder + ".toc").decode("utf-8-sig")
    paths = [p.strip() for p in toc.splitlines() if p.strip() and not p.startswith("#")]
    assert all("/" not in p for p in paths)
    assert "Lib\\UI.lua" in paths and paths[0] == "Lib\\UI.lua"
    for separate in (False, True) if args.ui else (False,):
        lua = lua51.LuaRuntime(unpack_returned_tuples=True)
        lua.execute((repo / "tests/mock.lua").read_text(encoding="utf-8"))
        lua.execute("function IsAddOnLoaded(name) return name=='KikitaWoWAdvancedLogin' or (" +
                    ("true" if separate else "false") + " and name=='KikitaWoWUI') end")
        if separate:
            ui_toc = (args.ui / "KikitaWoWUI.toc").read_text(encoding="utf-8-sig")
            for p in ui_toc.splitlines():
                if p.strip() and not p.startswith("#"):
                    lua.execute((args.ui / p.replace("\\", "/")).read_text(encoding="utf-8-sig"))
            assert lua.eval("KikitaUI ~= nil")
        else:
            assert lua.eval("KikitaUI == nil")
        for p in paths:
            lua.execute(archive.read(folder + "/" + p.replace("\\", "/")).decode("utf-8-sig"))
        lua.execute("FireEvent('ADDON_LOADED','KikitaWoWAdvancedLogin')")
        lua.execute((repo / "tests/contract.lua").read_text(encoding="utf-8"))
        print("PASS", "separate UI" if separate else "native fallback")
