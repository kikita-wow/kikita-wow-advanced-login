local Core = dofile("Core.lua")
local Storage = dofile("Storage.lua")
local Login = dofile("Login.lua")

local function equal(a, b) assert(a == b, "Проверка равенства не пройдена") end
local function frame(text)
    local f = { text = text or "", scripts = {}, shown = false }
    function f:GetText() return self.text end
    function f:SetText(value) self.text = value end
    function f:GetScript(event) return self.scripts[event] end
    function f:SetScript(event, fn) self.scripts[event] = fn end
    function f:IsShown() return self.shown end
    function f:Run(event, ...) if self.scripts[event] then self.scripts[event](self, ...) end end
    return f
end

local values = { realmList = "test.realm", nativeRememberAccount = "1" }
local calls = 0
local api = {
    GetCVar = function(key) return values[key] end,
    RegisterCVar = function(key, default) if values[key] == nil then values[key] = default end end,
    SetCVar = function(key, value) values[key] = value end,
    AccountLogin = frame(), AccountLoginAccountEdit = frame("test-user"),
    AccountLoginPasswordEdit = frame(),
}
api.AccountLogin_Login = function()
    calls = calls + 1
    api.AccountLoginPasswordEdit:SetText("")
end
local nativeLogin = api.AccountLogin_Login
local nativeShow = function() api.AccountLoginPasswordEdit:SetText("") end
api.AccountLogin:SetScript("OnShow", nativeShow)

local storage = Storage.New(api)
local login = Login.New(api)
local core = Core.New(storage, login)
assert(core:Load())
assert(login:Install(core))
equal(core.rememberPassword, false)
assert(not core:Configure(false, true, false))
assert(core:Configure(false, true, true))
equal(core.rememberPassword, true)
equal(core.autoLogin, true)

-- A manual native login saves only the synthetic test value.
api.AccountLoginPasswordEdit:SetText("synthetic:test-123")
api.AccountLogin_Login()
equal(calls, 1)
local record = assert(storage:Read())
equal(record.password, "synthetic:test-123")
equal(values.nativeRememberAccount, "1")
local exported = core:ExportSettings()
equal(exported.password, nil)
equal(exported.account, nil)
equal(exported.realm, nil)

api.AccountLogin.shown = true
api.AccountLogin:Run("OnShow")
api.AccountLogin:Run("OnUpdate", 0.1)
equal(calls, 2)
api.AccountLogin:Run("OnShow")
api.AccountLogin:Run("OnUpdate", 0.1)
equal(calls, 2) -- Failed/repeated display must not retry automatically.

api.AccountLoginPasswordEdit:SetText("")
api.AccountLoginAccountEdit:SetText("other-user")
api.AccountLoginAccountEdit:Run("OnTextChanged")
api.AccountLogin:Run("OnUpdate", 0.1)
equal(api.AccountLoginPasswordEdit:GetText(), "")
api.AccountLoginAccountEdit:SetText("test-user")
api.AccountLoginAccountEdit:Run("OnTextChanged")
api.AccountLoginAccountEdit:Run("OnEditFocusLost")
api.AccountLogin:Run("OnUpdate", 0.1)
equal(api.AccountLoginPasswordEdit:GetText(), "synthetic:test-123")
equal(calls, 2) -- Editing an account never submits.
api.AccountLoginAccountEdit:SetText("other-user")
api.AccountLoginAccountEdit:Run("OnTextChanged")
equal(api.AccountLoginPasswordEdit:GetText(), "")

local plan = assert(core:PrepareImport({ rememberPassword = false, autoLogin = false }, 1))
assert(plan.apply())
equal(values.KikitaAdvancedLoginData, "")
assert(plan.rollback())
equal(assert(storage:Read()).password, "synthetic:test-123")
assert(core:Forget())
equal(values.KikitaAdvancedLoginData, "")
assert(not core:PrepareImport({ rememberPassword = true, autoLogin = true }, 1))
assert(not core:PrepareImport({ rememberPassword = false, autoLogin = true }, 1))
assert(not core:PrepareImport({}, 9))
login:Uninstall()
equal(api.AccountLogin_Login, nativeLogin)
equal(api.AccountLogin:GetScript("OnShow"), nativeShow)
equal(api.AccountLogin:GetScript("OnUpdate"), nil)
equal(values.nativeRememberAccount, "1")

-- Missing API, failed writes and foreign values must not be overwritten.
local unavailable = Storage.New({})
local _, unsupported = unavailable:Read()
assert(unsupported)
local foreign = { KikitaAdvancedLoginData = "other-addon-data" }
local foreignStorage = Storage.New({ GetCVar = function(k) return foreign[k] end,
    RegisterCVar = function() end, SetCVar = function(k, v) foreign[k] = v end })
assert(not foreignStorage:Clear())
equal(foreign.KikitaAdvancedLoginData, "other-addon-data")
local failing = Storage.New({ GetCVar = function() return "" end,
    RegisterCVar = function() end, SetCVar = function() error("failure") end })
local failCore = Core.New(failing, login)
assert(not failCore:Configure(true, false, true))
equal(failCore.rememberPassword, false)

-- Game UI uses the same controller without login frames.
local game = Core.New(storage, nil)
assert(game:Load())
assert(game:Configure(true, false, true))
local stale = assert(game:PrepareImport({ rememberPassword = false, autoLogin = false }, 1))
assert(game:Configure(true, true, false))
assert(not stale.apply())
assert(game:Forget())
assert(core:Load())
equal(core.rememberPassword, false)

-- A failed clear remains visible and prevents reactivation until a successful retry.
local broken = { Read = function() return nil end, Clear = function() return nil, "failure" end }
local blocked = Core.New(broken, nil)
assert(not blocked:Forget())
assert(not blocked:Load())
assert(not blocked:Configure(true, false, true))
broken.Clear = function() return true end
assert(blocked:Forget())
assert(blocked:Load())

-- A later wrapper must not keep this controller active after uninstall/reinstall.
local second = Login.New(api)
assert(second:Install(core))
local ours = api.AccountLogin:GetScript("OnShow")
api.AccountLogin:SetScript("OnShow", function(...) ours(...) end)
second:Uninstall()
assert(second:Install(core))
core.OnShow = function(self) self.showCount = (self.showCount or 0) + 1 end
local count = core.showCount or 0
api.AccountLogin:Run("OnShow")
equal(core.showCount, count + 1)
second:Uninstall()

-- A different server must never receive an injected password.
local guardedLogin = Login.New(api)
local guarded = Core.New(storage, guardedLogin)
values.realmList = "test.realm"
api.AccountLoginAccountEdit:SetText("test-user")
api.AccountLoginPasswordEdit:SetText("")
assert(storage:Write({ account="test-user", realm="test.realm", password="synthetic", autoLogin=false }))
assert(guardedLogin:Install(guarded))
guarded:OnShow()
guarded:Tick(0.1)
equal(api.AccountLoginPasswordEdit:GetText(), "synthetic")
values.realmList = "other.realm"
guarded:Tick(0.1)
equal(api.AccountLoginPasswordEdit:GetText(), "")
values.realmList = nil
equal(guardedLogin:Identity(), nil)
guarded:OnShow()
guarded:Tick(0.1)
equal(api.AccountLoginPasswordEdit:GetText(), "")
values.realmList = "local-client"
equal(guardedLogin:Identity(), nil)

-- Revocation in another Lua context must not be undone by a stale controller.
values.realmList = "test.realm"
assert(guarded:Load())
values.KikitaAdvancedLoginData = ""
api.AccountLoginPasswordEdit:SetText("manual-synthetic")
api.AccountLogin_Login()
equal(values.KikitaAdvancedLoginData, "")
equal(guarded.rememberPassword, false)

-- A changed auto-login preference must not be restored from a stale controller.
assert(storage:Write({ account="test-user", realm="test.realm", password="synthetic", autoLogin=true }))
assert(guarded:Load())
assert(storage:Write({ account="test-user", realm="test.realm", password="synthetic", autoLogin=false }))
api.AccountLoginPasswordEdit:SetText("manual-synthetic")
api.AccountLogin_Login()
equal(assert(storage:Read()).autoLogin, false)
equal(guarded.autoLogin, false)

-- Revalidate identity immediately before an automatic native submission.
assert(storage:Write({ account="test-user", realm="test.realm", password="synthetic", autoLogin=true }))
api.AccountLoginPasswordEdit:SetText("")
function guardedLogin:Submit()
    values.realmList = "other.realm"
    return api.AccountLogin_Login()
end
local beforeCalls = calls
guarded:OnShow()
guarded:Tick(0.1)
equal(calls, beforeCalls)
equal(api.AccountLoginPasswordEdit:GetText(), "")
guardedLogin:Uninstall()

-- A stale controller or rejected import cannot restore revoked consent.
local gameController = Core.New(storage, nil)
local otherContext = Core.New(storage, nil)
assert(gameController:Load())
local stalePlan = assert(gameController:PrepareImport({ rememberPassword=true, autoLogin=false }, 1))
assert(otherContext:Forget())
assert(not gameController:Configure(true, false, false))
assert(not gameController:PrepareImport({ rememberPassword=true, autoLogin=false }, 1))
assert(not stalePlan.apply())
assert(stalePlan.rollback())
equal(storage:Read(), nil)

assert(gameController:Configure(true, false, true))
local appliedPlan = assert(gameController:PrepareImport({ rememberPassword=true, autoLogin=true }, 1))
assert(appliedPlan.apply())
assert(otherContext:Forget())
assert(not appliedPlan.rollback())
equal(storage:Read(), nil)
print("Lua 5.1 contract tests passed")
