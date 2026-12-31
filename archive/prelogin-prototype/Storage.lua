local Storage = {}
Storage.__index = Storage
local KEY, PREFIX = "KikitaAdvancedLoginData", "KAL1_"

local function encode(s)
    return (s:gsub(".", function(c) return string.format("%02X", string.byte(c)) end))
end
local function decode(s)
    if #s % 2 ~= 0 or s:find("[^0-9A-F]") then return nil end
    return (s:gsub("..", function(c) return string.char(tonumber(c, 16)) end))
end
local function field(s) return #s .. ":" .. s end
local function unpackRecord(value)
    if value:sub(1, #PREFIX) ~= PREFIX or #value > 8192 then return nil end
    local raw = decode(value:sub(#PREFIX + 1))
    if not raw or (raw:sub(1, 1) ~= "0" and raw:sub(1, 1) ~= "1") then return nil end
    local pos = 2
    local function nextField()
        local a, b, length = raw:find("^(%d+):", pos)
        if not a then return nil end
        length = tonumber(length)
        if length > 1024 or b + length > #raw then return nil end
        pos = b + length + 1
        return raw:sub(b + 1, b + length)
    end
    local account, realm, password = nextField(), nextField(), nextField()
    if not account or not realm or not password or pos ~= #raw + 1 then return nil end
    if password ~= "" and (account == "" or realm == "") then return nil end
    return { autoLogin = raw:sub(1, 1) == "1", account = account, realm = realm, password = password }
end

function Storage.New(api)
    return setmetatable({ api = api, ready = false }, Storage)
end

function Storage:Init()
    if self.ready then return true end
    local a = self.api
    if type(a.GetCVar) ~= "function" or type(a.SetCVar) ~= "function" then return nil, "CVar API недоступен." end
    local ok, value = pcall(a.GetCVar, KEY)
    if not ok then return nil, "Не удалось проверить CVar." end
    if value == nil then
        if type(a.RegisterCVar) ~= "function" then return nil, "Регистрация собственного CVar недоступна." end
        if not pcall(a.RegisterCVar, KEY, "") then return nil, "Не удалось зарегистрировать CVar." end
        ok, value = pcall(a.GetCVar, KEY)
    end
    if not ok or type(value) ~= "string" then return nil, "Собственный CVar недоступен." end
    if value ~= "" and not unpackRecord(value) then return nil, "Неизвестное содержимое CVar. Запись отменена." end
    self.ready = true
    return true
end

function Storage:Read()
    local ok, err = self:Init()
    if not ok then return nil, err end
    local success, value = pcall(self.api.GetCVar, KEY)
    if not success or type(value) ~= "string" then return nil, "Не удалось прочитать CVar." end
    if value == "" then return nil end
    local record = unpackRecord(value)
    if not record then return nil, "Неизвестное содержимое CVar." end
    return record
end

function Storage:Put(value)
    local ok, err = self:Init()
    if not ok then return nil, err end
    -- Recheck ownership before overwriting a possibly changed value.
    local _, readError = self:Read()
    if readError then return nil, readError end
    local readOk, previous = pcall(self.api.GetCVar, KEY)
    if not readOk or type(previous) ~= "string" then return nil, "Не удалось прочитать CVar." end
    local writeOk = pcall(self.api.SetCVar, KEY, value)
    local success, actual = pcall(self.api.GetCVar, KEY)
    if not writeOk or not success or actual ~= value then
        -- Restore only a recognizable partial write. Never replace an unrelated value.
        if success and type(actual) == "string" and actual ~= previous
            and value:sub(1, #actual) == actual then
            pcall(self.api.SetCVar, KEY, previous)
        end
        return nil, "Запись CVar не подтверждена."
    end
    return true
end

function Storage:Write(record)
    if type(record) ~= "table" or type(record.autoLogin) ~= "boolean" then return nil, "Некорректная запись." end
    local a, r, p = record.account, record.realm, record.password
    if type(a) ~= "string" or type(r) ~= "string" or type(p) ~= "string"
        or #a > 256 or #r > 256 or #p > 1024 or (p ~= "" and (a == "" or r == "")) then
        return nil, "Некорректная запись."
    end
    return self:Put(PREFIX .. encode((record.autoLogin and "1" or "0") .. field(a) .. field(r) .. field(p)))
end

function Storage:Clear() return self:Put("") end
KikitaAdvancedLoginModules = KikitaAdvancedLoginModules or {}
KikitaAdvancedLoginModules.Storage = Storage
return Storage
