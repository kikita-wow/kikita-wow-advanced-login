local UI, D = KikitaUI, KikitaAdvancedLoginData
local A = { settingsVersion=1 }
KikitaWoWAdvancedLogin = A
local window, remember, automatic, status
local updating = false

local function refresh(message)
    if not window then return end
    local db, err = D.Initialize()
    updating = true
    remember:SetChecked(db and db.rememberPassword or false)
    automatic:SetChecked(db and db.autoLogin or false)
    updating = false
    status:SetText(message or err or "Настройки передаются программе после перезагрузки интерфейса.")
end

local function change(keep, auto, clear)
    if updating then return end
    local ok, err
    if clear then ok, err = D.Forget() else ok, err = D.Set(keep, auto) end
    if not ok then refresh(err); return end
    if clear then
        local cleared, why = D.ClearLegacy()
        if not cleared then refresh(why .. " Перезагрузите интерфейс для передачи отключения программе."); return end
    end
    refresh("Настройки изменены. Перезагрузите UI, чтобы программа получила их.")
end

function A.OpenSettings()
    if not window then
        window = UI.Dialog("KikitaWoWAdvancedLoginWindow", "Kikita WoW Advanced Login", 520, 360)
        local hint = UI.Label(window, "Пароль хранится в диспетчере учётных данных Windows. Для настройки откройте Advanced Login в настольной программе Kikita.", 12, "textMuted")
        hint:SetPoint("TOPLEFT", 24, -68); hint:SetWidth(470); hint:SetHeight(52)
        remember = UI.Check(window, "Запоминать пароль для выбранного профиля", false, function(value)
            local db = D.Initialize()
            if db then change(value, value and db.autoLogin or false, not value) else refresh() end
        end)
        remember:SetPoint("TOPLEFT", 24, -128)
        automatic = UI.Check(window, "Автоматический вход (включает запоминание)", false, function(value)
            local db = D.Initialize()
            if db then change(value or db.rememberPassword, value, false) else refresh() end
        end)
        automatic:SetPoint("TOPLEFT", 24, -164)
        local forget = UI.Button(window, {label="Забыть пароль", width=160, onClick=function()
            change(false, false, true)
        end})
        forget:SetPoint("TOPLEFT", 24, -204)
        status = UI.Label(window, "", 12, "textMuted")
        status:SetPoint("TOPLEFT", 24, -250); status:SetWidth(470); status:SetHeight(54)
        local export = UI.Button(window, {label="Экспорт", width=92, onClick=function()
            KikitaSettingsIO.OpenTransfer(false, "advanced-login")
        end})
        export:SetPoint("BOTTOMLEFT", 24, 20)
        local import = UI.Button(window, {label="Импорт", width=92, onClick=function()
            KikitaSettingsIO.OpenTransfer(true, "advanced-login")
        end})
        import:SetPoint("LEFT", export, "RIGHT", 6, 0)
        local reload = UI.Button(window, {label="Перезагрузить UI", width=165, variant="primary", onClick=function()
            local ok, err = UI.Reload()
            if not ok then refresh(err) end
        end})
        reload:SetPoint("BOTTOMRIGHT", -24, 20)
    end
    if window:IsShown() then UI.FocusDialog(window); return end
    refresh()
    window:Show()
    UI.FocusDialog(window)
end

function A.ExportSettings() return D.Export() end
function A.PrepareImport(data, schema)
    local plan, err = D.PrepareImport(data, schema)
    if not plan then return nil, err end
    local apply, rollback = plan.apply, plan.rollback
    plan.apply = function() local ok, why=apply(); if ok then refresh() end; return ok, why end
    plan.rollback = function() local ok, why=rollback(); if ok then refresh() end; return ok, why end
    return plan
end

UI.RegisterView("advanced-login", function() return D.Initialize() end, function()
    if not window or not window:IsShown() then return nil end
    return UI.CaptureDialog(window)
end, function(state)
    A.OpenSettings()
    if state then UI.RestoreDialog(window, state) end
end)

local events = UI.Frame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, _, name)
    if name == "KikitaWoWAdvancedLogin" then D.Initialize(); events:UnregisterEvent("ADDON_LOADED") end
end)
KikitaAddonsRegistry = KikitaAddonsRegistry or {}
KikitaAddonsRegistry["advanced-login"] = {
    addon="KikitaWoWAdvancedLogin", title="Kikita WoW Advanced Login",
    description="Настройки запоминания пароля и автоматического входа",
    settingsVersion=1, open=A.OpenSettings, exportSettings=A.ExportSettings, prepareImport=A.PrepareImport,
}
SLASH_KIKITAADVANCEDLOGIN1 = "/kial"
SlashCmdList.KIKITAADVANCEDLOGIN = A.OpenSettings
