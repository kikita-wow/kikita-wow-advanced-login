local Login = {}
Login.__index = Login

function Login.New(api, context, notify)
    return setmetatable({ api = api, context = context, notify = notify, hooks = {} }, Login)
end

function Login:Identity()
    local accountEdit = self.api.AccountLoginAccountEdit
    if not accountEdit or type(accountEdit.GetText) ~= "function" then return nil end
    local account = accountEdit:GetText()
    if type(account) ~= "string" or account == "" or #account > 256 or account:find("[%c]") then return nil end
    local realm
    if self.context then
        local ok, value = pcall(self.context)
        if ok then realm = value end
    elseif type(self.api.GetCVar) == "function" then
        local ok, value = pcall(self.api.GetCVar, "realmList")
        if ok and type(value) == "string" and value ~= "" and #value <= 256 then realm = value end
    end
    -- An unknown server must never share a credential with another server.
    if type(realm) ~= "string" or #realm > 256 or not realm:find("%S")
        or realm:find("[%c]") or realm == "local-client" then return nil end
    return account, realm
end

function Login:GetPassword() return self.api.AccountLoginPasswordEdit:GetText() end
function Login:PasswordEmpty() return (self:GetPassword() or "") == "" end
function Login:SetPassword(value) self.api.AccountLoginPasswordEdit:SetText(value) end
function Login:Submit() return self.api.AccountLogin_Login() end

local function hookScript(self, frame, event, after)
    local token = self.token
    local original = frame:GetScript(event)
    local wrapper = function(...)
        if original then original(...) end
        if self.token == token then after(...) end
    end
    frame:SetScript(event, wrapper)
    self.hooks[#self.hooks + 1] = function()
        if frame:GetScript(event) == wrapper then frame:SetScript(event, original) end
    end
end

function Login:Install(controller)
    if self.controller then return nil, "Адаптер уже подключён." end
    local api = self.api
    local frame, account, password = api.AccountLogin, api.AccountLoginAccountEdit, api.AccountLoginPasswordEdit
    if not frame or not account or not password or type(api.AccountLogin_Login) ~= "function"
        or type(frame.GetScript) ~= "function" or type(frame.SetScript) ~= "function"
        or type(frame.IsShown) ~= "function" or type(account.GetText) ~= "function"
        or type(account.GetScript) ~= "function" or type(account.SetScript) ~= "function"
        or type(password.GetText) ~= "function" or type(password.SetText) ~= "function" then
        return nil, "Штатные элементы входа недоступны."
    end
    self.controller = controller
    local token = {}
    self.token = token
    local original = api.AccountLogin_Login
    local wrapper = function(...)
        if self.token == token then
            local ok, err = controller:BeforeManualLogin()
            if not ok and self.notify then self.notify(err or "Сохранение не выполнено.") end
            if not ok and controller.automatic then return end
        end
        return original(...)
    end
    api.AccountLogin_Login = wrapper
    self.hooks[#self.hooks + 1] = function()
        if api.AccountLogin_Login == wrapper then api.AccountLogin_Login = original end
    end
    hookScript(self, frame, "OnShow", function() controller:OnShow() end)
    hookScript(self, frame, "OnHide", function() controller:OnHide() end)
    hookScript(self, frame, "OnUpdate", function(_, elapsed) controller:Tick(elapsed) end)
    hookScript(self, account, "OnTextChanged", function()
        if frame:IsShown() then controller:AccountChanged() end
    end)
    hookScript(self, account, "OnEditFocusLost", function()
        if frame:IsShown() then controller:AccountCommitted() end
    end)
    if frame:IsShown() then controller:OnShow() end
    return true
end

function Login:Uninstall()
    self.token = nil
    if self.controller then self.controller:OnHide() end
    for i = #self.hooks, 1, -1 do self.hooks[i]() end
    self.hooks, self.controller = {}, nil
end

KikitaAdvancedLoginModules = KikitaAdvancedLoginModules or {}
KikitaAdvancedLoginModules.Login = Login
return Login
