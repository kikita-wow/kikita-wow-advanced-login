local UI, D = KikitaUI, KikitaAdvancedLoginData
local folder, ns = ...
local L = ns.L
local A = { settingsVersion=1 }
KikitaWoWAdvancedLogin = A

local window, fill, submit, forget, export, import, hint, notice, action
local problem -- {variant, text}: kept until the next successful change

local function reload()
    local ok, err = UI.Reload()
    if not ok then problem = { "danger", err }; A.Refresh() end
end

-- The one message under the switches: a failure, then what waits for a reload, then help.
local function message(db, err)
    if not db then return "danger", err end
    if problem then return problem[1], problem[2], D.Pending() end
    local pending, forgot = D.Pending()
    if pending then return "warn", L(forgot and "pending.forgot" or "pending.settings"), true end
    return nil, L(db.rememberPassword and "hint.on" or "hint.off")
end

function A.Refresh()
    if not window then return end
    local db, err = D.Initialize()
    fill:SetChecked(db and db.rememberPassword or false)
    submit:SetChecked(db and db.autoLogin or false)
    for _, widget in ipairs({ fill, submit, forget, export, import }) do widget:SetEnabled(db ~= nil) end
    local variant, text, offerReload = message(db, err)
    hint:Hide(); notice:Hide(); action:Hide()
    if not variant then hint:SetText(text); hint:Show(); return end
    local box = offerReload and action or notice
    box:Show()
    box:Set(text, variant)
end

local function done(ok, why)
    problem = nil
    if not ok then problem = { "danger", why } end
    A.Refresh()
    return ok
end

local function forgetPassword()
    if not done(D.Forget()) then return end
    local cleared, why = D.ClearLegacy()
    if not cleared then problem = { "warn", L("legacy.reload", why) }; A.Refresh() end
end

local function confirm(accept)
    UI.Confirm({ title=L("confirm.title"), text=L("confirm.text"), acceptLabel=L("confirm.accept"), onAccept=accept })
end

local function setFill(value)
    local db = D.Initialize()
    if not db then A.Refresh(); return end
    if value then done(D.Set(true, db.autoLogin)); return end
    -- The app can only hold a password it was allowed to keep at the last reload.
    if not D.MayBeSaved() then done(D.Set(false, false)); return end
    A.Refresh() -- stays on until confirmed
    confirm(function() done(D.Set(false, false)) end)
end

local function setSubmit(value)
    local db = D.Initialize()
    if not db then A.Refresh(); return end
    done(D.Set(value or db.rememberPassword, value))
end

local function option(y, label, help, onChange)
    local switch = UI.Switch(window, label, false, onChange)
    switch:SetPoint("TOPLEFT", 16, y)
    local text = UI.Label(window, help, 12, "textMuted", "GameFontHighlightSmall")
    text:SetPoint("TOPLEFT", 60, y - 26); text:SetWidth(324); text:SetJustifyH("LEFT")
    return switch
end

local function build()
    local version = GetAddOnMetadata(folder, "Version")
    window = UI.Dialog("KikitaWoWAdvancedLoginWindow", L("window.title"), 400, 340,
        "Kikita WoW Advanced Login" .. (version and " — " .. version or ""))
    fill = option(-80, L("switch.fill"), L("switch.fillHelp"), setFill)
    submit = option(-134, L("switch.submit"), L("switch.submitHelp"), setSubmit)

    hint = UI.Label(window, "", 12, "textMuted", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", 16, -194); hint:SetWidth(368); hint:SetJustifyH("LEFT")
    notice = UI.Alert(window, 368, "", "warn")
    notice:SetPoint("TOPLEFT", 16, -190)
    action = UI.Alert(window, 368, "", "warn", { action={ label=L("button.reload"), onClick=reload } })
    action.action:SetWidth(112) -- the kit gives 90: too narrow for the Russian label
    action:SetPoint("TOPLEFT", 16, -190)

    local line = UI.Divider(window)
    line:SetPoint("BOTTOMLEFT", 16, 62); line:SetPoint("BOTTOMRIGHT", -16, 62)
    export = UI.Button(window, { label=L("button.export"), width=84, onClick=function()
        KikitaSettingsIO.OpenTransfer(false, "advanced-login")
    end })
    export:SetPoint("BOTTOMLEFT", 16, 16)
    import = UI.Button(window, { label=L("button.import"), width=84, onClick=function()
        KikitaSettingsIO.OpenTransfer(true, "advanced-login")
    end })
    import:SetPoint("LEFT", export, "RIGHT", 8, 0)
    forget = UI.Button(window, { label=L("button.forget"), width=136, variant="danger", onClick=function()
        confirm(forgetPassword)
    end })
    forget:SetPoint("BOTTOMRIGHT", -16, 16)
end

function A.OpenSettings()
    if not window then build() end
    if window:IsShown() then UI.FocusDialog(window); return end
    A.Refresh()
    window:Show()
    UI.FocusDialog(window)
end

function A.ExportSettings() return D.Export() end
function A.PrepareImport(data, schema)
    local plan, err = D.PrepareImport(data, schema)
    if not plan then return nil, err end
    local apply, rollback = plan.apply, plan.rollback
    plan.apply = function() local ok, why = apply(); if ok then problem = nil; A.Refresh() end; return ok, why end
    plan.rollback = function() local ok, why = rollback(); if ok then A.Refresh() end; return ok, why end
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
    if name == folder then D.Load(); events:UnregisterEvent("ADDON_LOADED") end
end)
KikitaAddonsRegistry = KikitaAddonsRegistry or {}
KikitaAddonsRegistry["advanced-login"] = {
    addon=folder, title="Kikita WoW Advanced Login",
    description=L("addon.description"),
    settingsVersion=1, open=A.OpenSettings, exportSettings=A.ExportSettings, prepareImport=A.PrepareImport,
}
SLASH_KIKITAADVANCEDLOGIN1 = "/kial"
SlashCmdList.KIKITAADVANCEDLOGIN = A.OpenSettings
