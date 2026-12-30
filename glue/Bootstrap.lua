-- Entry point for a host that already loads custom pre-login Lua.
-- No frames, checkboxes, client-file modification, or protection changes.
local modules=KikitaAdvancedLoginModules
if not modules or not modules.Core or not modules.Storage or not modules.Login then return end
if KikitaAdvancedLoginRuntime then return end
local storage=modules.Storage.New(_G)
local login=modules.Login.New(_G)
local controller=modules.Core.New(storage,login)
local ok,reason=controller:Load()
if not ok then KikitaAdvancedLoginStatus={available=false,reason=reason};return end
ok,reason=login:Install(controller)
if not ok then KikitaAdvancedLoginStatus={available=false,reason=reason};return end
KikitaAdvancedLoginStatus={available=true}
KikitaAdvancedLoginRuntime={
    controller=controller,
    Disable=function() controller:Cancel();login:Uninstall() end,
    Forget=function() return controller:Forget() end,
    Uninstall=function()
        local cleared,errorText=controller:Forget()
        login:Uninstall()
        KikitaAdvancedLoginRuntime=nil
        KikitaAdvancedLoginStatus={available=false}
        return cleared,errorText
    end,
}
