-- Minimal frame harness for clicks through the actual window and core.
local frames, methods = {}, {}
local function noop() end
function methods:GetEffectiveScale() return 1.8 end
function methods:GetObjectType() return self.kind end
function methods:SetFont(file,size) self.font,self.size=file,size end
function methods:SetTextColor(r,g,b) self.ink={r,g,b} end
function methods:SetColorTexture(r,g,b) self.color={r,g,b} end
function methods:GetWidth() return 1280 end
function methods:GetHeight() return 720 end
local function frame(kind,_,parent)
    local f = setmetatable({kind=kind,parent=parent or false,scripts={},shown=true,text=""},
        {__index=function(_,k) return methods[k] or noop end})
    frames[#frames+1]=f
    return f
end
CreateFrame=frame
function methods:SetParent(p) self.parent=p end
function methods:IsVisible() return self:IsShown() end
function methods:IsMouseOver() return rawget(self,"over") end
function methods:SetPoint(...) self.anchor={...} end
function methods:SetTexture(id) self.texture=id end
function methods:GetFontString() return self end
function methods:CreateLine() return frame("Line",nil,self) end
function methods:CreateTexture() return frame("Texture",nil,self) end
function methods:CreateFontString() return frame("Label",nil,self) end
function methods:SetScript(event,fn) self.scripts[event]=fn end
function methods:SetText(text) self.text=text if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end
function methods:GetText() return self.text end
function methods:GetFrameLevel() return rawget(self,"level") or 1 end
function methods:SetFrameLevel(v) self.level=v end
function methods:SetFrameStrata(v) self.strata=v end
function methods:Raise() self.raised=true end
function methods:RegisterForClicks(v) self.clickType=v end
function methods:HookScript(k,fn) self.scripts[k]=fn end
function methods:SetChecked(on) self.on=on end
function methods:GetChecked() return self.on end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:SetShown(v) self.shown=v end
function methods:IsShown() return self.shown and (not self.parent or self.parent:IsShown()) end
local function click(name)
    for i=#frames,1,-1 do local f=frames[i]
        if f.kind=="Button" and f.text==name and f:IsShown() then return f.scripts.OnClick(f) end
    end
    error("Missing button "..name)
end
UIParent,UISpecialFrames,SlashCmdList=frame("Frame"),{},{}
function UnitName() return "Billy","Tester" end
local skinned,events,accent={},{},.16
if arg[1]=="daylight" then
    DaylightUI={API={
        major=1,minor=33,
        On=function(event,fn,owner) assert(owner=="Shiftkit" and not events[event]) events[event]=fn end,
        For=function(name)
            assert(name=="Shiftkit")
            return {RegisterSkin=function(key,fn) assert(key==name) events.skin=fn end}
        end,
        Skin=function(f,opts) assert(opts.window) skinned.shell=f end,
        Font=function() return accent==.16 and "DayFont" or "SecondFont" end,
        Accent=function() return accent,.46,.88 end,
        CardColors=function() return {cardEdge={.17,.18,.19},controlHover={.21,.22,.23}} end,
        Colors=function() return {LABEL={.7,.65,.6},TEXT={1,.95,.9}} end,
        Close=function(parent,fn) local b=frame("Button",nil,parent) b:SetScript("OnClick",fn) return b end,
    }}
elseif arg[1]=="skin" then
    EllesmereUI={
        WithSurname=function(first,last,force) assert(force) return first.." "..last end,
        RegisterSkin=function(name,cb)
            assert(name=="Shiftkit")
            local api={GetAccentColor=function() return .1,.8,.6 end, GetFont=function() return "font","" end}
            for _,key in ipairs({"Button","EditBox","Shell","Checkbox","Panel","CloseButton"}) do
                api[key]=function() skinned[key]=true end
            end
            cb(api)
        end
    }
end
local shown
function LibStub() return {NewDataObject=function(_,_,data) return data end,
    Register=function(_,name,obj,db)
        assert(name=="Shiftkit" and obj.icon and db.minimapPos==152 and not db.hide)
        shown=true
    end, Hide=function() shown=false end, Show=function() shown=true end} end
function InCombatLockdown() return false end
function GetCursorInfo() end
function GetActionTexture() return 123 end
local equipped
C_EquipmentSet={
    GetEquipmentSetIDs=function() return {7} end,
    GetEquipmentSetInfo=function() return "Healer",42 end,
    UseEquipmentSet=function(id) equipped=id end,
}
local ns={}
assert(loadfile("Core.lua"))("Shiftkit",ns)
assert(loadfile("Preview.lua"))("Shiftkit",ns)
assert(loadfile("Window.lua"))("Shiftkit",ns)
if events.Login then events.Login() end
frames[2].scripts.OnEvent()
assert(shown)
SlashCmdList.Shiftkit("minimap hide")
assert(not shown)
SlashCmdList.Shiftkit("minimap show")
assert(shown)
local current,spent=4,0
function ns.CaptureBars() return {count=current,skipped=0} end
function ns.ApplyBars(b) current=b.count return true,"Loaded" end
function ns.CaptureTalents() return {total=3,names={"Holy","Protection","Retribution"},nodes={
    {key=1,tab=1,rank=0,x=0,y=0,cap=1,links={}},
    {key=2,tab=2,rank=3,x=0,y=0,cap=3,links={3}},
    {key=3,tab=2,rank=0,x=0,y=1,cap=1,links={}},
    {key=4,tab=3,rank=0,x=0,y=0,cap=1,links={}}}} end
function ns.TalentCost() return 3 end
function ns.ApplyTalents(_,cb) spent=spent+3 cb(true,"Learned") end
SlashCmdList.Shiftkit("")
local name
for _,f in ipairs(frames) do
    if f.kind=="EditBox" then name=f end
    if f.kind=="CheckButton" then f:SetChecked(true) end
end
name:SetText(" Holy ")
if events.StyleChanged then
    assert(skinned.shell and name.font=="DayFont")
    events.skin({Check=function(f) assert(f.kind=="CheckButton") skinned.check=f end})
    assert(skinned.check==ns.talentCheck)
    local count=#frames
    accent=.81
    events.StyleChanged()
    assert(#frames==count and name.font=="SecondFont" and name:GetText()==" Holy ")
end
click("None   >")
click("Healer")
click("Save profile")
local snapshot=ShiftkitDB.profiles[1].bars
snapshot.slots={[1]={kind="spell",id=7,icon=987},[2]=false}
click("Action bars   4")
local slots,empty,filled=0,0,0
for _,b in ipairs(frames) do
    if b.kind=="Button" and type(b.edge)=="table" and b.edge.color[1]==.012 then
        slots=slots+1
        assert(math.abs(b.pic.anchor[2]-1/1.8)<.001)
        if b.pic.texture==987 then filled=filled+1
        elseif b.pic.color[1]==.145 and not rawget(b,"tip") then empty=empty+1 end
    end
end
assert(slots==156 and empty==155 and filled==1)
click("Talents   0 / 3 / 0")
local full,icons=false,0
for _,f in ipairs(frames) do
    if f.text=="Billy Tester" then full=true end
    if f.texture==42 then icons=icons+1 end
end
assert(full and icons>=4)
if EllesmereUI then assert(skinned.Button and skinned.EditBox and skinned.Shell and skinned.Checkbox and skinned.Panel and skinned.CloseButton) end
local p=assert(ShiftkitDB.profiles[1])
local row
for _,f in ipairs(frames) do
    if f.profile==p then row=f break end
end
assert(row.icon.parent~=row and row.icon.parent.parent==row)
assert(row.gearIcon.parent==row.icon.parent and row.mark.parent==row.icon.parent)
assert(row.icon.texture==p.icon and row.gearIcon.texture==42)
assert(p.name=="Holy" and p.gear.id==7 and p.talents.total==3)
assert(not ns.Save(nil,"holy"))
current=12
click("Edit")
name:SetText("Healing")
click("Save profile")
click("Load profile")
click("Cancel")
assert(current==12 and not equipped and spent==0)
click("Load profile")
click("Skip talents")
assert(current==4 and equipped==7 and spent==0)
click("Undo bars")
click("Undo bars")
assert(current==12)
click("Load profile")
click("Stage talents")
assert(spent==3 and current==4)
click("Delete")
click("Delete")
assert(#ShiftkitDB.profiles==0)
print("Window tests passed")
ClassTalentFrame=frame("Frame")
local first=#frames+1
assert(loadfile("Integration.lua"))("Shiftkit",ns)
frames[first].scripts.OnEvent(frames[first])
assert(frames[first+1].parent==ClassTalentFrame and frames[first+1].anchor[5]==-18)
local tab=frames[first+1]
assert(tab.clickType=="LeftButtonUp")
local browser
for _,f in ipairs(frames) do
    if f.kind=="Frame" and f.parent==UIParent and f.scripts.OnDragStart then browser=f end
end
assert(browser and browser:IsShown())
local pane
for _,f in ipairs(frames) do
    if f.kind=="Frame" and f.parent==ClassTalentFrame then pane=f end
end
assert(pane and not pane:IsShown())
local function press() tab.scripts.OnClick(tab,"LeftButton") end
local function inline()
    press()
    assert(not browser:IsShown() and pane:IsShown())
    local body
    for _,f in ipairs(frames) do
        if f.kind=="Frame" and f.parent==pane then body=f end
    end
    assert(body and body.anchor[1]=="CENTER" and body:GetFrameLevel()>pane:GetFrameLevel())
    return body
end
local body=inline()
click("+ New profile")
click("Cancel")
press()
assert(not pane:IsShown() and body.parent==browser)
assert(inline()==body)
ClassTalentFrame.over=true
pane.over=true
pane.scripts.OnEvent()
assert(pane:IsShown())
pane.over=false
pane.scripts.OnEvent()
assert(not pane:IsShown() and body.parent==browser)
inline()
ns.ReviewTalents()
assert(not pane:IsShown() and body.parent==browser)
inline()
ClassTalentFrame.scripts.OnHide()
assert(not pane:IsShown() and body.parent==browser)
inline()
SlashCmdList.Shiftkit("")
assert(browser:IsShown() and body.parent==browser and not pane:IsShown())
local search
for _,f in ipairs(frames) do
    if f.kind=="EditBox" then search=f break end
end
if DaylightUI then
    local border
    for _,t in ipairs(frames) do
        if t.parent==search and t.kind=="Texture" then border=t break end
    end
    assert(border and border.color[1]==.17)
    search.scripts.OnEnter()
    assert(border.color[1]==.81)
    search.scripts.OnLeave()
    assert(border.color[1]==.17)
elseif not EllesmereUI then
    local strips={}
    for _,t in ipairs(frames) do
        if t.parent==search and t.kind=="Texture" then strips[#strips+1]=t end
    end
    assert(#strips==6)
    search.scripts.OnEnter()
    assert(strips[1].color[1]==.42)
    search.scripts.OnLeave()
    assert(strips[1].color[1]==.26)
end
print("Talent shortcut test passed")
