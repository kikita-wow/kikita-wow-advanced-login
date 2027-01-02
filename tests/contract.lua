local D, A = KikitaAdvancedLoginData, KikitaWoWAdvancedLogin
assert(KikitaUI and KikitaUI.apiVersion == 1)
assert(KikitaAddonsRegistry["advanced-login"].open == A.OpenSettings)
assert(SlashCmdList.KIKITAADVANCEDLOGIN == A.OpenSettings)
assert(not D.Export().rememberPassword and not D.Export().autoLogin)
local initial = KikitaWoWAdvancedLoginDB
local original = initial.revision
assert(not D.PrepareImport({rememberPassword=true,autoLogin=false},1))
assert(not D.PrepareImport({rememberPassword=false,autoLogin=true},1))
assert(not D.PrepareImport({rememberPassword=false,autoLogin=false},2))
assert(not D.PrepareImport({rememberPassword=false,autoLogin=false,password="synthetic"},1))
assert(D.Set(false,true))
assert(D.Export().rememberPassword and D.Export().autoLogin)
assert(D.Set(true,false))
assert(not D.PrepareImport({rememberPassword=true,autoLogin=true},1))
local plan = assert(D.PrepareImport({rememberPassword=false,autoLogin=false},1))
local before = initial.revision
assert(plan.apply())
assert(not D.Export().rememberPassword)
assert(plan.rollback())
assert(initial.revision == before and D.Export().rememberPassword)
local stale = assert(D.PrepareImport({rememberPassword=false,autoLogin=false},1))
assert(D.Set(true,true))
assert(not stale.apply())
assert(D.Set(false,false))
assert(not D.Export().autoLogin)
local revoked = initial.forgetRevision
assert(revoked > 0)
assert(D.Forget() and initial.forgetRevision == revoked+1)
assert(D.Set(true,false) and initial.forgetRevision == revoked+1)
assert(D.Set(false,false))
local exported = assert(KikitaSettingsIO.Export("advanced-login"))
assert(not exported:find("password",1,true) and not exported:find("account",1,true))
assert(D.Set(true,true))
local batch = assert(KikitaSettingsIO.Prepare(exported,"advanced-login"))
assert(KikitaSettingsIO.Commit(batch))
assert(not D.Export().rememberPassword and not D.Export().autoLogin)
assert(not KikitaSettingsIO.Prepare('{"format":"kikita-settings","formatVersion":99,"addons":{}}',"advanced-login"))
local originalDB = KikitaWoWAdvancedLoginDB
KikitaWoWAdvancedLoginDB = {settingsVersion=99,rememberPassword=true,autoLogin=true}
assert(not D.Initialize())
assert(KikitaWoWAdvancedLoginDB.settingsVersion == 99)
KikitaWoWAdvancedLoginDB = originalDB
local saved = KikitaWoWAdvancedLoginDB
KikitaWoWAdvancedLoginDB = nil
assert(not D.PrepareImport({rememberPassword=false,autoLogin=false},1))
assert(KikitaWoWAdvancedLoginDB == nil)
KikitaWoWAdvancedLoginDB = saved
local legacy = "KAL1_30303A303A303A"
-- The kit reads the screen size; the addon may read only its old variable.
function GetCVar(key) if key=="gxResolution" then return end assert(key=="KikitaAdvancedLoginData"); return legacy end
function SetCVar(key,value) assert(key=="KikitaAdvancedLoginData"); legacy=value end
assert(D.Export().password == nil and D.Export().account == nil)
assert(D.ClearLegacy() and legacy=="")
legacy="unrelated"
assert(not D.ClearLegacy() and legacy=="unrelated")
legacy="KAL1_F"
assert(not D.ClearLegacy() and legacy=="KAL1_F")
A.OpenSettings()
local count=frameCount
A.OpenSettings()
assert(frameCount==count)
assert(KikitaUI.RegisterView and KikitaUI.Reload)
assert(KikitaUI.Reload() and reloaded)
