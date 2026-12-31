-- Only preferences live in SavedVariables. Credentials belong to the desktop host.
local D = {}
KikitaAdvancedLoginData = D

local function validate(data)
    if type(data) ~= "table" or type(data.rememberPassword) ~= "boolean"
        or type(data.autoLogin) ~= "boolean" or (data.autoLogin and not data.rememberPassword) then
        return nil, "Некорректные настройки Advanced Login."
    end
    for key in pairs(data) do
        if key ~= "rememberPassword" and key ~= "autoLogin" then
            return nil, "Неизвестное поле настроек Advanced Login."
        end
    end
    return { rememberPassword=data.rememberPassword, autoLogin=data.autoLogin }
end

function D.Initialize()
    local db = KikitaWoWAdvancedLoginDB
    if db == nil then
        db = { settingsVersion=1, rememberPassword=false, autoLogin=false, revision=0, forgetRevision=0 }
        KikitaWoWAdvancedLoginDB = db
    end
    if type(db) ~= "table" or db.settingsVersion ~= 1
        or type(db.rememberPassword) ~= "boolean" or type(db.autoLogin) ~= "boolean"
        or (db.autoLogin and not db.rememberPassword)
        or (db.revision ~= nil and (type(db.revision) ~= "number" or db.revision < 0
            or db.revision > 9007199254740990 or db.revision % 1 ~= 0))
        or (db.forgetRevision ~= nil and (type(db.forgetRevision) ~= "number" or db.forgetRevision < 0
            or db.forgetRevision > (db.revision or 0) or db.forgetRevision % 1 ~= 0)) then
        return nil, "Неизвестная или повреждённая версия настроек. Исходные данные сохранены."
    end
    return db
end

function D.Export()
    local db, err = D.Initialize()
    if not db then error(err) end
    return { rememberPassword=db.rememberPassword, autoLogin=db.autoLogin }
end

function D.Set(remember, auto)
    if type(remember) ~= "boolean" or type(auto) ~= "boolean" then return nil, "Некорректные настройки." end
    local db, err = D.Initialize()
    if not db then return nil, err end
    if auto then remember = true end
    if db.rememberPassword ~= remember or db.autoLogin ~= auto then
        if (db.revision or 0) >= 9007199254740990 then return nil, "Исчерпана ревизия настроек." end
        if db.rememberPassword and not remember then db.forgetRevision = (db.forgetRevision or 0) + 1 end
        db.rememberPassword, db.autoLogin = remember, auto
        db.revision = (db.revision or 0) + 1
    end
    return true
end

function D.Forget()
    local db, err = D.Initialize()
    if not db then return nil, err end
    if db.rememberPassword then return D.Set(false, false) end
    if (db.revision or 0) >= 9007199254740990 then return nil, "Исчерпана ревизия настроек." end
    db.revision = (db.revision or 0) + 1
    db.forgetRevision = (db.forgetRevision or 0) + 1
    return true
end

-- Remove only the identifiable record written by the old experimental addon.
-- Never decode it, migrate it to the host, or include it in an export.
function D.ClearLegacy()
    if type(GetCVar) ~= "function" or type(SetCVar) ~= "function" then return true end
    local ok, value = pcall(GetCVar, "KikitaAdvancedLoginData")
    if not ok then return nil, "Не удалось проверить старую запись." end
    if value == nil or value == "" then return true end
    if type(value) ~= "string" or #value > 8192 or #value < 19 or (#value - 5) % 2 ~= 0
        or not value:match("^KAL1_3[01][0-9A-F]+$") then
        return nil, "Старая запись неизвестного формата оставлена без изменений."
    end
    local written = pcall(SetCVar, "KikitaAdvancedLoginData", "")
    local checked, current = pcall(GetCVar, "KikitaAdvancedLoginData")
    if not written or not checked or current ~= "" then return nil, "Очистка старой записи не подтверждена." end
    return true
end

function D.PrepareImport(data, schema)
    if schema ~= 1 then return nil, "Неподдерживаемая схема Advanced Login." end
    local nextData, err = validate(data)
    if not nextData then return nil, err end
    if KikitaWoWAdvancedLoginDB == nil then return nil, "Настройки ещё не загружены." end
    local db, problem = D.Initialize()
    if not db then return nil, problem end
    -- An import cannot grant fresh consent for storing a password or submitting it.
    if (nextData.rememberPassword and not db.rememberPassword)
        or (nextData.autoLogin and not db.autoLogin) then
        return nil, "Сначала включите нужные разрешения в окне Advanced Login."
    end
    local oldRemember, oldAuto, oldRevision, oldForget = db.rememberPassword, db.autoLogin, db.revision, db.forgetRevision
    local revision = oldRevision or 0
    local applied, appliedRevision = false, nil
    return {
        summary="Настройки Advanced Login. Пароль и профиль остаются на этом ПК.",
        requiresReload=true,
        apply=function()
            local current, failure = D.Initialize()
            if not current then return nil, failure end
            if current ~= db or current.rememberPassword ~= oldRemember or current.autoLogin ~= oldAuto
                or (current.revision or 0) ~= revision then
                return nil, "Настройки изменились. Повторите импорт."
            end
            local ok, why = D.Set(nextData.rememberPassword, nextData.autoLogin)
            if ok then applied=true; appliedRevision=current.revision or 0 end
            return ok, why
        end,
        rollback=function()
            if not applied then return true end
            local current, failure = D.Initialize()
            if not current then return nil, failure end
            if current ~= db or (current.revision or 0) ~= appliedRevision
                or current.rememberPassword ~= nextData.rememberPassword or current.autoLogin ~= nextData.autoLogin then
                return nil, "Настройки изменились. Откат отменён."
            end
            current.rememberPassword, current.autoLogin, current.revision, current.forgetRevision = oldRemember, oldAuto, oldRevision, oldForget
            applied=false
            return true
        end,
    }
end
