local F=ModSettingsFolders
local oldCreate=MainOptions.create
local oldBuilder=MainOptions.addModOptionsPanel
-- Native MainScreen uses mainOptions:create() for both menu and in-game instances.
-- Simulate its form-construction boundary with the real native Mods form builder.
local created=0
MainOptions.create=function(self)
    created=created+1;self:addModOptionsPanel();return 'native result'
end
F.install()
local main=newOptions(1280)
assert(main:create()=='native result' and main.msfController,'main-menu navigation missing')
local pending=PZAPI.ModOptions.Data[1]:getOption('tick')
local pauseCalls=0
-- Replacement after main-menu boot, before OnGameStart creates the pause menu.
MainOptions.addModOptionsPanel=function(self) pauseCalls=pauseCalls+1;return MSF_StockBuilder(self) end
local pause=newOptions(1280)
assert(pause:create()=='native result' and pause.msfController,'in-game replacement bypassed navigation')
assert(pauseCalls==1 and created==2,'native form built more than once')
local controller=pause.msfController
local element=pending.element
local before=pending.value
element:setSelected(1,not before)
controller:select({kind='section',id='beta'})
controller:select({kind='section',id='alpha'})
assert(pending.element==element and element:isSelected(1)==not before and pending.value==before,'pending edit lost or applied')
pause.gameOptions:apply();assert(pending.value==not before,'in-game native apply broken')
local active=MainOptions.addModOptionsPanel
F.install();assert(MainOptions.addModOptionsPanel==active,'idempotent install stacked hooks')
local another=newOptions(800);another:create();assert(another.msfController and another.msfController.compact)
assert(pauseCalls==2,'second pause instance built more than once')
F.UI.detach(main);F.UI.detach(pause);F.UI.detach(another)
MainOptions.create=oldCreate;MainOptions.addModOptionsPanel=oldBuilder
print('PASS screen lifecycle: main menu, late builder replacement before pause-menu create, one form build, repeated/compact instances, pending values and native Apply')
