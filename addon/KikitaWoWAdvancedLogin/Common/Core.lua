local Core = {}
Core.__index = Core

function Core.New(storage, login)
    return setmetatable({ storage = storage, login = login, rememberPassword = false,
        autoLogin = false, attempted = {}, pending = false, automatic = false }, Core)
end

function Core:Load()
    self.rememberPassword, self.autoLogin = false, false
    if self.blocked then return nil, "Очистка CVar не подтверждена. Повторите удаление." end
    local record, err = self.storage:Read()
    if err then return nil, err end
    if record then
        self.rememberPassword = true
        self.autoLogin = record.autoLogin == true
    end
    return true
end

-- consentConfirmed must come from the explicit warning confirmation UI.
function Core:Configure(remember, auto, consentConfirmed)
    if type(remember) ~= "boolean" or type(auto) ~= "boolean" then
        return nil, "Некорректные настройки."
    end
    if auto then remember = true end
    if not remember then
        return self:Forget()
    end
    if self.blocked then return nil, "Сначала повторите удаление CVar." end
    if not self.rememberPassword and consentConfirmed ~= true then
        return nil, "Подтвердите предупреждение об открытом хранении."
    end
    local record, err = self.storage:Read()
    if err then return nil, err end
    record = record or { account = "", realm = "", password = "" }
    record.autoLogin = auto
    local ok, failure = self.storage:Write(record)
    if not ok then return nil, failure end
    self.rememberPassword, self.autoLogin = true, auto
    return true
end

function Core:Forget()
    self:Cancel()
    self:ClearInjected()
    self.rememberPassword, self.autoLogin = false, false
    local ok = self.storage:Clear()
    self.blocked = not ok
    if not ok then return nil, "Не удалось подтвердить очистку CVar. Повторите удаление." end
    return true
end

function Core:Cancel()
    self.pending = false
end

function Core:ClearInjected()
    if self.injected and self.login:GetPassword() == self.injected then
        self.login:SetPassword("")
    end
    self.injected = nil
end

function Core:OnHide()
    self:Cancel()
    self:ClearInjected()
end

function Core:AccountChanged()
    self:Cancel()
    self:ClearInjected()
end

function Core:AccountCommitted()
    self:Cancel()
    self.elapsed = 0
    self.allowAuto = false
    self.pending = self.rememberPassword
end

function Core:OnShow()
    self:Cancel()
    local ok, err = self:Load()
    if not ok then return nil, err end
    self.elapsed = 0
    self.allowAuto = true
    self.pending = self.rememberPassword
end

function Core:Tick(elapsed)
    if not self.pending then return end
    self.elapsed = self.elapsed + (tonumber(elapsed) or 0)
    if self.elapsed > 5 then self:Cancel(); return end
    local account, realm = self.login:Identity()
    if not account or not realm then return end
    self:Cancel()
    local record, err = self.storage:Read()
    if err or not record or record.account ~= account or record.realm ~= realm
        or record.password == "" then return end
    if not self.login:PasswordEmpty() then return end
    self.login:SetPassword(record.password)
    self.injected = record.password
    if not self.allowAuto or not self.autoLogin or not record.autoLogin then return end
    local key = #realm .. ":" .. realm .. account
    if self.attempted[key] then return end
    self.attempted[key] = true
    self.automatic = true
    local ok = pcall(function() self.login:Submit() end)
    self.automatic = false
    if not ok then return nil, "Штатный вход не выполнен." end
end

-- Called immediately before the user's native login action clears the field.
function Core:BeforeManualLogin()
    if self.automatic then return true end
    self:Cancel()
    if not self.rememberPassword then return true end
    self:Cancel()
    local account, realm = self.login:Identity()
    local password = self.login:GetPassword()
    if not account or not realm or type(password) ~= "string" or password == "" then return true end
    return self.storage:Write({ account = account, realm = realm, password = password,
        autoLogin = self.autoLogin })
end

-- Only flags are transferable. Consent and secrets never travel with exports.
function Core:ExportSettings()
    return { rememberPassword = self.rememberPassword, autoLogin = self.autoLogin }
end

function Core:PrepareImport(data, schema)
    if schema ~= 1 or type(data) ~= "table" or type(data.rememberPassword) ~= "boolean"
        or type(data.autoLogin) ~= "boolean" or (data.autoLogin and not data.rememberPassword) then
        return nil, "Некорректная схема настроек."
    end
    if data.rememberPassword and not self.rememberPassword then
        return nil, "Сначала подтвердите открытое хранение в окне Advanced Login."
    end
    local old, err = self.storage:Read()
    if err then return nil, err end
    local remember, auto = self.rememberPassword, self.autoLogin
    local nextRemember, nextAuto = data.rememberPassword, data.autoLogin
    local function sameRecord(a, b)
        if not a or not b then return a == b end
        return a.account == b.account and a.realm == b.realm and a.password == b.password
            and a.autoLogin == b.autoLogin
    end
    return {
        summary = "Изменить настройки Advanced Login",
        apply = function()
            local current, failure = self.storage:Read()
            if failure then return nil, failure end
            if self.rememberPassword ~= remember or self.autoLogin ~= auto or not sameRecord(old, current) then
                return nil, "Настройки изменились. Повторите импорт."
            end
            return self:Configure(nextRemember, nextAuto, false)
        end,
        rollback = function()
            local ok, failure
            if old then ok, failure = self.storage:Write(old) else ok, failure = self.storage:Clear() end
            if not ok then return nil, failure end
            self.blocked = false
            self.rememberPassword, self.autoLogin = remember, auto
            return true
        end,
    }
end

KikitaAdvancedLoginModules = KikitaAdvancedLoginModules or {}
KikitaAdvancedLoginModules.Core = Core
return Core
