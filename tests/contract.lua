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

-- The window: switches, the reminder until reload, and confirmation before a password goes.
local db = KikitaWoWAdvancedLoginDB
db.rememberPassword, db.autoLogin = false, false
assert(D.Load()); A.OpenSettings(); A.Refresh()
local L = function(key) return WINDOW_NS.L(key) end
local function find(text)
    for _, f in ipairs(allFrames) do
        if f.kind == "Button" and f.scripts.OnClick
            and ((f.label and f.label.text == text) or f.text == text) then return f end
    end
    error("no button: " .. text)
end
local fill, submit, forget = find(L("switch.fill")), find(L("switch.submit")), find(L("button.forget"))
local function click(f) f.scripts.OnClick(f, "LeftButton") end
local function shows(key)
    local want = L(key)
    for _, f in ipairs(allFrames) do
        local node, visible = f, f.text == want
        while visible and node do visible = node.shown; node = node.parent end
        if visible then return true end
    end
    return false
end
-- Which confirmation is open: the kit builds its own window, the native skin a game popup.
local function accept()
    if popup then local p = popup; popup = nil; p.OnAccept(); return true end
    for _, f in ipairs(allFrames) do
        if f.accept and f.spec and f.shown then click(f.accept); return true end
    end
    return false
end
local function cancel()
    if popup then popup = nil; return end
    for _, f in ipairs(allFrames) do if f.accept and f.spec and f.shown then f:Hide() end end
end

assert(not D.Pending() and shows("hint.off"))
click(submit)
assert(db.rememberPassword and db.autoLogin and fill:GetChecked() and shows("pending.settings"))
-- Switched on in this session only: the app can't hold a password yet, so nothing to confirm.
click(fill)
assert(not db.rememberPassword and not db.autoLogin and not accept() and shows("pending.forgot"))
-- After a reload the reminder is gone and turning the switch off asks first.
click(fill); assert(D.Load()); A.Refresh()
assert(shows("hint.on") and not D.Pending())
local before = db.forgetRevision
click(fill)
assert(db.rememberPassword and fill:GetChecked())
cancel()
assert(db.rememberPassword and db.forgetRevision == before)
click(fill); assert(accept())
assert(not db.rememberPassword and not fill:GetChecked() and db.forgetRevision == before + 1)
-- The button asks too.
legacy = ""
click(forget); assert(db.forgetRevision == before + 1)
assert(accept() and db.forgetRevision == before + 2)
-- Reload in combat keeps the reminder and says why.
combat = true; reloaded = nil
click(find(L("button.reload")))
assert(not reloaded)
combat = false
-- Damaged settings: nothing is written and the controls are off.
KikitaWoWAdvancedLoginDB = { settingsVersion=99 }
A.Refresh()
assert(not fill:GetChecked() and KikitaWoWAdvancedLoginDB.settingsVersion == 99)
KikitaWoWAdvancedLoginDB = db
A.Refresh()
