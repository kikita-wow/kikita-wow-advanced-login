-- Called by an already available, permitted pre-login Lua host after native UI initialization.
-- This entry point creates no frames and does not install a client loader.
function KikitaAdvancedLoginStart()
    if KikitaAdvancedLoginRuntime then
        if KikitaAdvancedLoginStatus and KikitaAdvancedLoginStatus.available then return true end
        return nil, "Сначала завершите очистку предыдущего экземпляра."
    end
    local modules = KikitaAdvancedLoginModules
    if not modules or not modules.Core or not modules.Storage or not modules.Login then
        KikitaAdvancedLoginStatus = { available = false, reason = "Модули ещё не загружены." }
        return nil, KikitaAdvancedLoginStatus.reason
    end
    local storage = modules.Storage.New(_G)
    local login = modules.Login.New(_G)
    local controller = modules.Core.New(storage, login)
    local ok, reason = controller:Load()
    if ok then ok, reason = login:Install(controller) end
    if not ok then
        KikitaAdvancedLoginStatus = { available = false, reason = reason }
        return nil, reason
    end
    KikitaAdvancedLoginStatus = { available = true, persistenceVerified = false }
    local runtime = { controller = controller }
    runtime.Forget = function()
        if KikitaAdvancedLoginRuntime ~= runtime then return nil, "Экземпляр уже завершён." end
        return controller:Forget()
    end
    runtime.Uninstall = function()
        if KikitaAdvancedLoginRuntime ~= runtime then return nil, "Экземпляр уже завершён." end
        local cleared, failure = controller:Forget()
        login:Uninstall()
        if not cleared then
            -- Keep the API available for an explicit cleanup retry.
            KikitaAdvancedLoginStatus = { available = false, reason = failure }
            return nil, failure
        end
        KikitaAdvancedLoginRuntime = nil
        KikitaAdvancedLoginStatus = { available = false }
        return true
    end
    runtime.Disable = runtime.Uninstall
    KikitaAdvancedLoginRuntime = runtime
    return true
end

KikitaAdvancedLoginStart()
