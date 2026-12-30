local UI=KikitaUI
local modules=KikitaAdvancedLoginModules
local storage=modules.Storage.New(_G)
local controller=modules.Core.New(storage,nil)
local A={settingsVersion=1}
KikitaWoWAdvancedLogin=A
local window,remember,automatic,status,apply,consent,consentText
local draft,initial,pending,editable

local function refresh()
    if not window or not draft then return end
    remember:SetChecked(draft.rememberPassword)
    automatic:SetChecked(draft.autoLogin)
    if draft.rememberPassword~=initial.rememberPassword or draft.autoLogin~=initial.autoLogin then apply:Enable() else apply:Disable() end
end
local function reload()
    local ok,reason=controller:Load()
    if not ok then return nil,reason end
    initial=controller:ExportSettings()
    draft={rememberPassword=initial.rememberPassword,autoLogin=initial.autoLogin}
    refresh()
    return true
end
local function save(values,confirmed)
    local ok,reason=controller:Load()
    if ok then
        local current=controller:ExportSettings()
        if current.rememberPassword~=initial.rememberPassword or current.autoLogin~=initial.autoLogin then
            ok,reason=nil,"Настройки изменились. Откройте окно заново."
        else ok,reason=controller:Configure(values.rememberPassword,values.autoLogin,confirmed) end
    end
    if not ok then status:SetText(reason or "Не удалось сохранить настройки.");return end
    reload()
    status:SetText(values.rememberPassword and "Настройки сохранены. Пароль запомнится при следующем ручном входе, если загружен компонент экрана входа." or "Запоминание выключено. Текущая запись пароля очищена.")
end
local function requestSave()
    local values={rememberPassword=draft.rememberPassword,autoLogin=draft.autoLogin}
    if values.rememberPassword and not initial.rememberPassword then
        if not consent then
            consent=UI.Dialog("KikitaWoWAdvancedLoginConsent","Сохранение пароля",490,260)
            consent:SetFrameStrata("FULLSCREEN_DIALOG")
            consentText=UI.Label(consent,"",12,nil,"GameFontHighlightSmall")
            consentText:SetPoint("TOPLEFT",24,-64)
            consentText:SetWidth(440)
            consentText:SetHeight(110)
            local yes=UI.Button(consent,{label="Разрешить сохранение",width=215,onClick=function()
                local selected=pending
                consent:Hide()
                if selected and draft then save(selected,true) end
            end})
            yes:SetPoint("BOTTOMLEFT",24,24)
            local no=UI.Button(consent,{label="Отмена",width=150,onClick=function() consent:Hide() end})
            no:SetPoint("BOTTOMRIGHT",-24,24)
            consent:HookScript("OnHide",function() pending=nil end)
        end
        pending=values
        consentText:SetText("Пароль будет храниться в локальной настройке клиента открытым текстом. Его смогут прочитать программы и модификации с доступом к этим данным.\n\nПароль не включается в экспорт. Автоматический вход "..(values.autoLogin and "включится." or "останется выключенным."))
        consent:Show();consent:Raise()
    else save(values,false) end
end
function A.OpenSettings()
    if not window then
        window=UI.Dialog("KikitaWoWAdvancedLoginWindow","Kikita WoW Advanced Login",510,410)
        remember=UI.Check(window,"Запоминать пароль",false,function(value)
            if not editable then refresh();return end
            draft.rememberPassword=value
            if not value then draft.autoLogin=false end
            if consent then consent:Hide() end
            refresh()
        end)
        remember:SetPoint("TOPLEFT",24,-76)
        automatic=UI.Check(window,"Автоматический вход",false,function(value)
            if not editable then refresh();return end
            draft.autoLogin=value
            if value then draft.rememberPassword=true end
            if consent then consent:Hide() end
            refresh()
        end)
        automatic:SetPoint("TOPLEFT",24,-112)
        local hint=UI.Label(window,"На странице входа новые элементы не появляются. Нативная галочка запоминания имени аккаунта остаётся независимой.",12,nil,"GameFontHighlightSmall")
        hint:SetPoint("TOPLEFT",24,-156);hint:SetWidth(460);hint:SetHeight(48)
        local forget=UI.Button(window,{label="Удалить сохранённый пароль",width=290,onClick=function()
            local cleared,reason=controller:Forget()
            if not cleared then status:SetText(reason or "Очистка не подтверждена.");return end
            local loaded,problem=reload()
            editable=loaded and true or false
            remember:SetAlpha(editable and 1 or .5);automatic:SetAlpha(editable and 1 or .5)
            status:SetText(loaded and "Текущая запись пароля очищена. Автовход выключен." or problem)
        end})
        forget:SetPoint("TOPLEFT",24,-210)
        status=UI.Label(window,"",12,nil,"GameFontHighlightSmall")
        status:SetPoint("TOPLEFT",24,-256);status:SetWidth(460);status:SetHeight(64)
        local export=UI.Button(window,{label="Экспорт",width=125,onClick=function() KikitaSettingsIO.OpenTransfer(false,"advanced-login") end})
        export:SetPoint("BOTTOMLEFT",24,24)
        local import=UI.Button(window,{label="Импорт",width=125,onClick=function() KikitaSettingsIO.OpenTransfer(true,"advanced-login") end})
        import:SetPoint("LEFT",export,"RIGHT",8,0)
        apply=UI.Button(window,{label="Применить",width=150,variant="primary",onClick=requestSave})
        apply:SetPoint("BOTTOMRIGHT",-24,24)
        window:HookScript("OnHide",function()
            if consent then consent:Hide() end
            draft=nil
        end)
    end
    if window:IsShown() then window:Raise();return end
    local ok,reason=reload()
    editable=ok and true or false
    if not ok then
        initial={rememberPassword=false,autoLogin=false}
        draft={rememberPassword=false,autoLogin=false}
        refresh()
        apply:Disable()
        remember:SetAlpha(.5);automatic:SetAlpha(.5)
        status:SetText(reason or "Хранилище клиента недоступно.")
    else
        remember:SetAlpha(1);automatic:SetAlpha(1)
        status:SetText("Работа компонента экрана входа в этом клиенте пока не подтверждена. Пароли не передаются через экспорт и импорт.")
    end
    window:Show();window:Raise()
end
function A.ExportSettings()
    local ok,reason=controller:Load()
    if not ok then error(reason or "Хранилище недоступно.") end
    return controller:ExportSettings()
end
-- Game-side cleanup. A separate pre-login host must stop its own runtime.
function A.Uninstall()
    local cleared, reason = controller:Forget()
    if cleared and window and window:IsShown() then reload() end
    return cleared, reason
end
function A.PrepareImport(data,schema)
    local ok,reason=controller:Load()
    if not ok then return nil,reason end
    local plan,failure=controller:PrepareImport(data,schema)
    if not plan then return nil,failure end
    local function changed()
        if window and window:IsShown() then reload() end
    end
    local run,rollback=plan.apply,plan.rollback
    plan.apply=function() local applied,err=run();if applied then changed() end;return applied,err end
    plan.rollback=function() local restored,err=rollback();if restored then changed() end;return restored,err end
    return plan
end
KikitaAddonsRegistry=KikitaAddonsRegistry or {}
KikitaAddonsRegistry["advanced-login"]={addon="KikitaWoWAdvancedLogin",title="Kikita WoW Advanced Login",description="Настройки запоминания пароля и автоматического входа",settingsVersion=1,open=A.OpenSettings,exportSettings=A.ExportSettings,prepareImport=A.PrepareImport}
SLASH_KIKITAADVANCEDLOGIN1="/kial"
SlashCmdList.KIKITAADVANCEDLOGIN=A.OpenSettings
