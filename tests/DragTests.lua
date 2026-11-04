local F=ModSettingsFolders;local M,D=F.Model,F.Drag
local oldState,oldGood=F.Store.state,F.Store.good
F.Store.state=M.new()
local owner=newOptions(1280);owner:addModOptionsPanel();local c=owner.msfController;local box=c.tree
local first=assert(M.create(c.state,'First'));local second=assert(M.create(c.state,'Second'))
local third=assert(M.create(c.state,'Third'));M.move(c.state,'alpha',first)
M.find(c.state,second).collapsed=true;c:refresh()
local function index(kind,id)
    for n,item in ipairs(box.items) do if item.item.kind==kind and item.item.id==id then return n end end
    error('test row missing')
end
local function pointer(n,offset)
    testMouseX=box:getAbsoluteX()+20
    testMouseY=box:getAbsoluteY()+(n-1)*box.itemheight+box:getYScroll()+(offset or 5)
end
local function start(kind,id)
    pointer(index(kind,id));testMouseDown=true;box:onMouseDown(20,5)
end
local function drop(kind,id,offset)
    pointer(index(kind,id),offset);box:onMouseMove(0,20);testMouseDown=false;box:onMouseUp(20,20)
end
local stored=files[F.Store.file]
start('section','alpha');assert(c.drag and not c.drag.active and box.captured)
assert(files[F.Store.file]==stored,'mouse down persisted data')
drop('folder',second)
assert(c.state.members.alpha==second and not box.captured and not c.drag,'section drop failed')
assert(M.find(c.state,second).collapsed,'drop expanded destination folder')
M.find(c.state,second).collapsed=false;c:refresh()
start('section','alpha');drop('folder','unfiled')
assert(not c.state.members.alpha,'unfiled drop failed')
start('folder',first);drop('folder',third,box.itemheight-2)
assert(c.state.folders[3].id==first,'folder reorder failed')
start('folder',first);drop('folder',second,1)
assert(c.state.folders[1].id==first,'folder reorder before target failed')
local snapshot=M.encode(c.state)
start('section','alpha');testMouseX=box:getAbsoluteX()-30;box:onMouseMoveOutside(-50,0);testMouseDown=false;box:onMouseUpOutside(-30,0)
assert(M.encode(c.state)==snapshot and not box.captured,'outside drop changed data')
start('section','alpha');drop('all',nil)
assert(M.encode(c.state)==snapshot,'invalid target changed data')
start('folder',second);testMouseDown=false;box:onMouseUp(20,5)
assert(M.find(c.state,second).collapsed,'short click no longer toggles folder')
start('section','alpha');testMouseDown=false;box:onMouseUp(20,5)
assert(c.selected=='alpha','short click no longer selects section')
-- Edge autoscroll with enough rows to reach folders outside the initial viewport.
for n=1,35 do assert(M.create(c.state,'Long '..n)) end
c:refresh();box:setHeight(150)
start('folder',first)
testMouseY=box:getAbsoluteY()+149;testTime=100;box:onMouseMove(0,50)
local y=box:getYScroll();testTime=200;D.update(c)
assert(box:getYScroll()<y,'drag did not autoscroll at bottom')
testMouseY=box:getAbsoluteY()+1;testTime=300;D.update(c)
assert(box:getYScroll()>y-40,'drag did not autoscroll upwards')
local before=M.encode(c.state);testMouseDown=false;D.update(c)
assert(not c.drag and not box.captured and before==M.encode(c.state),'lost release did not cancel')
box:setYScroll(0);start('folder',first);c.host:setVisible(false);D.update(c)
assert(not c.drag and not box.captured,'hidden navigator retained capture')
c.host:setVisible(true);F.UI.detach(owner)
F.Store.state=oldState;F.Store.good=oldGood
testMouseX=nil;testMouseY=nil;testMouseDown=false;testTime=nil
print('PASS drag and drop: deferred clicks, section moves/unfiled, collapsed targets, folder order, outside/invalid cancel, autoscroll, lost release and hidden-page capture cleanup')
