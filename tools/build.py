"""Build settings addon and separate pre-login sources without changing WoW."""
from pathlib import Path
import shutil
import zipfile

repo=Path(__file__).resolve().parents[1]
shared=repo.parent/".github/shared"
addon=repo/"addon/KikitaWoWAdvancedLogin"
for name in ("UI.lua","Json.lua","SettingsIO.lua","TransferUI.lua"):
    (addon/"Lib").mkdir(exist_ok=True)
    shutil.copyfile(shared/name,addon/"Lib"/name)
shutil.copyfile(repo.parent/"kikita-wow-ui/KikitaWoWUI/Media/Kikita-logo.tga",addon/"Lib/Kikita-logo.tga")
(addon/"Common").mkdir(exist_ok=True)
for name in ("Core.lua","Storage.lua"):
    shutil.copyfile(repo/name,addon/"Common"/name)
dist=repo/"dist"
dist.mkdir(exist_ok=True)
with zipfile.ZipFile(dist/"kikita-wow-advanced-login-settings.zip","w",compression=zipfile.ZIP_DEFLATED) as z:
    for file in sorted(addon.rglob("*")):
        if file.is_file(): z.write(file,"KikitaWoWAdvancedLogin/"+file.relative_to(addon).as_posix())
    z.write(repo/"LICENSE","KikitaWoWAdvancedLogin/LICENSE")
with zipfile.ZipFile(dist/"kikita-wow-advanced-login-prelogin-sources.zip","w",compression=zipfile.ZIP_DEFLATED) as z:
    for name in ("Core.lua","Storage.lua","Login.lua"):
        z.write(repo/name,"KikitaWoWAdvancedLoginGlue/"+name)
    z.write(repo/"glue/Bootstrap.lua","KikitaWoWAdvancedLoginGlue/Bootstrap.lua")
    z.write(repo/"LICENSE","KikitaWoWAdvancedLoginGlue/LICENSE")
    z.writestr("KikitaWoWAdvancedLoginGlue/README.txt",
               "Source module only. Order: Core.lua, Storage.lua, Login.lua, Bootstrap.lua.\n"
               "Requires an existing permitted pre-login Lua host. No client loader or client patches are included.\n"
               "Installing the settings addon alone does not enable automatic login.\n"
               "Passwords use reversible local CVar encoding after explicit user consent, not encryption.\n")
print("Built settings addon and separate pre-login sources; no client files changed")
