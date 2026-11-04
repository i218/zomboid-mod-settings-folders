local D={};ModSettingsFolders.Drag=D
local M=ModSettingsFolders.Model
function D.cancel(controller)
    controller.drag=nil
    if controller.tree then controller.tree:setCapture(false) end
end
local function hit(controller)
    local box=controller.tree
    local x=getMouseX()-box:getAbsoluteX();local y=getMouseY()-box:getAbsoluteY()
    local width=box:getWidth()-(box.vscroll and box.vscroll:getWidth() or 0)
    if x<0 or x>=width or y<0 or y>=box:getHeight() then return end
    local index=box:rowAt(x,y-box:getYScroll())
    local item=box.items[index]
    if item then return item.item,index,y-box:getYScroll() end
end
function D.update(controller)
    local drag=controller.drag;if not drag then return end
    local box=controller.tree
    if not controller.owner:getIsVisible() or not controller.host:getIsVisible() or not box.parent:getIsVisible() or not isMouseButtonDown(0) then D.cancel(controller);return end
    local dx,dy=getMouseX()-drag.x,getMouseY()-drag.y
    if not drag.active and drag.allowed and dx*dx+dy*dy>=36 then drag.active=true end
    if not drag.active then return end
    local now=getTimestampMs();local elapsed=math.min(100,math.max(0,now-drag.time));drag.time=now
    local x=getMouseX()-box:getAbsoluteX();local y=getMouseY()-box:getAbsoluteY()
    if x>=0 and x<box:getWidth() and y>=0 and y<box:getHeight() then
        local direction=y<24 and 1 or y>box:getHeight()-24 and -1 or 0
        if direction~=0 then
            local content=0;for _,item in ipairs(box.items) do content=content+(item.height or box.itemheight) end
            local limit=math.max(0,content-box:getHeight())
            box.smoothScrollTargetY=nil;box.smoothScrollY=nil
            box:setYScroll(math.max(-limit,math.min(0,box:getYScroll()+direction*elapsed*.4)))
        end
    end
    drag.target=nil
    local row,index,contentY=hit(controller)
    if not row or row.kind=="all" then return end
    local target=row.kind=="folder" and row.id or controller.state.members[row.id] or "unfiled"
    if drag.row.kind=="folder" and target==drag.row.id then return end
    drag.target=target;drag.targetIndex=index
    local top=0;for n=1,index-1 do top=top+(box.items[n].height or box.itemheight) end
    drag.after=row.kind=="section" or contentY>=top+(box.items[index].height or box.itemheight)/2
end
function D.finish(controller)
    local drag=controller.drag;if not drag then return end
    local row,index,contentY=hit(controller)
    drag.target=nil
    if drag.active and row and row.kind~="all" then
        drag.target=row.kind=="folder" and row.id or controller.state.members[row.id] or "unfiled"
        local top=0;for n=1,index-1 do top=top+(controller.tree.items[n].height or controller.tree.itemheight) end
        drag.after=row.kind=="section" or contentY>=top+(controller.tree.items[index].height or controller.tree.itemheight)/2
    end
    D.cancel(controller)
    if not drag.active then
        if row and row.kind==drag.row.kind and row.id==drag.row.id then controller:select(row) end
    elseif drag.target and row then
        if drag.row.kind=="section" then
            local target=drag.target~="unfiled" and drag.target or nil
            if controller.state.members[drag.row.id]~=target then controller:move(drag.row.id,target) end
        elseif M.reorderAt(controller.state,drag.row.id,drag.target,drag.after) then controller:save() end
    end
end
function D.attach(controller)
    local box=controller.tree
    local down,move,moveOutside,up,upOutside=box.onMouseDown,box.onMouseMove,box.onMouseMoveOutside,box.onMouseUp,box.onMouseUpOutside
    box.onMouseDown=function(list,x,y)
        if list.isMouseOverScrollBar and list:isMouseOverScrollBar() then if down then return down(list,x,y) end;return end
        local row,index=hit(controller);if not row then return end
        if controller.contextMenu then controller.contextMenu:dispose();controller.contextMenu=nil end
        list.selected=index
        controller.drag={row=row,x=getMouseX(),y=getMouseY(),time=getTimestampMs(),allowed=row.kind=="section" or row.kind=="folder" and row.id~="unfiled"}
        list:setCapture(true);return true
    end
    box.onMouseMove=function(list,dx,dy)
        if move then move(list,dx,dy) end
        D.update(controller);return controller.drag~=nil
    end
    box.onMouseMoveOutside=function(list,dx,dy)
        if moveOutside then moveOutside(list,dx,dy) end
        D.update(controller)
    end
    box.onMouseUp=function(list,x,y)
        if controller.drag then D.finish(controller);return true end
        if up then return up(list,x,y) end
    end
    box.onMouseUpOutside=function(list,x,y)
        if controller.drag then D.cancel(controller) end
        if upOutside then return upOutside(list,x,y) end
    end
    local render=box.prerender
    box.prerender=function(list)
        D.update(controller)
        if render then render(list) end
    end
    local draw=box.doDrawItem
    box.doDrawItem=function(list,y,item,alt)
        local result=draw(list,y,item,alt)
        local drag=controller.drag
        if drag and drag.active and drag.target and item.item.kind=="folder" and item.item.id==drag.target then
            local h=item.height or list.itemheight
            if drag.row.kind=="section" then list:drawRect(0,y,list:getWidth(),h,.25,1,.75,.2)
            else list:drawRect(0,y+(drag.after and drag.target~="unfiled" and h-2 or 0),list:getWidth(),2,1,1,.75,.2) end
        end
        return result
    end
end
return D
