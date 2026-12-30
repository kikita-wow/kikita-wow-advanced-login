"""Exercise both Lua contexts with shared fake CVars and artificial credentials."""
from pathlib import Path
from lupa import lua51

repo=Path(__file__).resolve().parents[1]
addon=repo/"addon/KikitaWoWAdvancedLogin"
ui=repo.parent/"kikita-wow-ui"
cvars={b"realmList":b"test.invalid"}
write_fault=False

def write_cvar(key,value):
    if not write_fault:
        cvars[key]=value

def runtime():
    lua=lua51.LuaRuntime(encoding=None)
    lua.globals()[b"readCVar"]=lambda key:cvars.get(key)
    lua.globals()[b"writeCVar"]=write_cvar
    lua.globals()[b"registerCVar"]=lambda key,value:cvars.setdefault(key,value)
    lua.execute(b'''
    function GetCVar(key) return readCVar(key) end
    function SetCVar(key,value) writeCVar(key,value) end
    function RegisterCVar(key,value) registerCVar(key,value) end
    ''')
    return lua

def login_runtime():
    lua=runtime()
    lua.execute(b'''
    submits=0;nameWrites=0
    local function frame(text)
        local f={scripts={},text=text or '',shown=true}
        function f:GetText() return self.text end
        function f:SetText(value)
            self.text=value
            if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self,false) end
        end
        function f:GetScript(event) return self.scripts[event] end
        function f:SetScript(event,handler) self.scripts[event]=handler end
        function f:IsShown() return self.shown end
        return f
    end
    AccountLogin=frame()
    AccountLoginAccountEdit=frame('SyntheticAccount')
    AccountLoginPasswordEdit=frame()
    function AccountLogin_Login()
        submits=submits+1
        AccountLoginPasswordEdit:SetText('')
    end
    function SetSavedAccountName() nameWrites=nameWrites+1 end
    function show()
        AccountLogin.scripts.OnShow(AccountLogin)
        AccountLogin.scripts.OnUpdate(AccountLogin,.1)
    end
    ''')
    for name in ("Core.lua","Storage.lua","Login.lua"):
        lua.execute((repo/name).read_bytes())
    lua.execute((repo/"glue/Bootstrap.lua").read_bytes())
    return lua

game=runtime()
game.execute((ui/"tests/mock.lua").read_bytes())
game.execute(b'''
allFrames={}
function IsAddOnLoaded(name) return name=='KikitaWoWAdvancedLogin' end
local create=CreateFrame
function CreateFrame(kind,...)
    local frame=create(kind,...)
    frame.kind=kind
    allFrames[#allFrames+1]=frame
    return frame
end
function findButton(text)
    for _,frame in ipairs(allFrames) do
        if frame.kind=='Button' and frame:GetText()==text then return frame end
    end
    error('button unavailable')
end
function click(text)
    local button=findButton(text)
    assert(button)
    button.scripts.OnClick(button,'LeftButton')
end
function check(index,value)
    local found=0
    for _,frame in ipairs(allFrames) do
        if frame.kind=='CheckButton' then
            found=found+1
            if found==index then
                frame:SetChecked(value)
                frame.scripts.OnClick(frame)
                return
            end
        end
    end
    error('checkbox unavailable')
end
''')
for name in ("Lib/UI.lua","Lib/Json.lua","Lib/SettingsIO.lua","Lib/TransferUI.lua","Common/Core.lua","Common/Storage.lua","Settings.lua"):
    game.execute((addon/name).read_bytes())

before_login=login_runtime()
before_login.execute(b"show();assert(submits==0);assert(AccountLoginPasswordEdit:GetText()=='')")
game.execute("KikitaWoWAdvancedLogin.OpenSettings();check(1,true);click('Применить')".encode())
assert cvars[b"KikitaAdvancedLoginData"]==b"", "enabling requires consent"
game.execute("click('Разрешить сохранение')".encode())
assert cvars[b"KikitaAdvancedLoginData"]!=b""
before_login.execute(b"show();AccountLoginPasswordEdit:SetText('ARTIFICIAL-SECRET');AccountLogin_Login();assert(submits==1)")

restarted=login_runtime()
restarted.execute(b"show();assert(AccountLoginPasswordEdit:GetText()=='ARTIFICIAL-SECRET');assert(submits==0);assert(nameWrites==0)")
game.execute("check(2,true);click('Применить')".encode())
manual=login_runtime()
manual.execute(b"AccountLoginPasswordEdit:SetText('ARTIFICIAL-SECRET');AccountLogin_Login();AccountLogin.scripts.OnUpdate(AccountLogin,.1);assert(submits==1)")
auto=login_runtime()
auto.execute(b"show();assert(submits==1);show();assert(submits==1);assert(nameWrites==0)")
game.execute(b"local data=assert(KikitaSettingsIO.Export('advanced-login'));assert(not data:find('ARTIFICIAL',1,true));assert(not data:find('SyntheticAccount',1,true))")
write_fault=True
game.execute("check(1,false);click('Применить')".encode())
assert cvars[b"KikitaAdvancedLoginData"]!=b"", "failed deletion must be reported, not treated as successful"
write_fault=False
game.execute("click('Удалить сохранённый пароль')".encode())
assert cvars[b"KikitaAdvancedLoginData"]==b""
auto.execute(b"AccountLoginPasswordEdit:SetText('');show();assert(AccountLoginPasswordEdit:GetText()=='');assert(submits==1)")
game.execute(b"local count=frameCount;KikitaWoWAdvancedLogin.OpenSettings();assert(count==frameCount)")

# A pre-login VM may retain an old controller after the game VM revokes consent.
game.execute("check(1,true);click('Применить');click('Разрешить сохранение')".encode())
stale = login_runtime()
stale.execute(b"show();AccountLoginPasswordEdit:SetText('ARTIFICIAL-OLD');AccountLogin_Login()")
assert cvars[b"KikitaAdvancedLoginData"] != b""
game.execute("click('Удалить сохранённый пароль')".encode())
assert cvars[b"KikitaAdvancedLoginData"] == b""
stale.execute(b"AccountLoginPasswordEdit:SetText('ARTIFICIAL-NEW');AccountLogin_Login();assert(submits==2)")
assert cvars[b"KikitaAdvancedLoginData"] == b"", "stale VM must not restore revoked consent"
print("PASS: settings UI, explicit consent, separate Lua contexts, fill, one auto-attempt, deletion, native account independence, secret-free export")
