local addon, ns = ...
local window,skin,font,flags,content
local day=type(DaylightUI)=="table" and DaylightUI.API
if not (type(day)=="table" and day.major==1 and type(day.Skin)=="function" and
    type(day.Font)=="function" and type(day.Accent)=="function") then day=nil end
ns.daylight=day
local function character()
    local first,last=(UnitNameUnmodified or UnitName)("player")
    if not day and EllesmereUI and EllesmereUI.WithSurname then
        return EllesmereUI.WithSurname(first,last,true)
    end
    local suffix=last and " "..last
    if last and last~="" and first:sub(-#suffix)~=suffix then return first..suffix end
    return first
end
local teal = { .34, .88, .78 }
local muted = { .65, .71, .78 }
local normal = { 1, 1, 1 }
local surfaces,fonts,inks,lines,controls={},{},{},{},{}
local function paintText(region,size)
    if font then
        region:SetFont(font,size,flags or "")
        if not flags or flags=="" then region:SetShadowOffset(1,-1) end
    end
end
local function syncDaylight()
    font=day.Font()
    teal[1],teal[2],teal[3]=day.Accent()
    local c=day.Colors and day.Colors() or {}
    if c.LABEL then muted[1],muted[2],muted[3]=unpack(c.LABEL) end
    if c.TEXT then normal[1],normal[2],normal[3]=unpack(c.TEXT) end
    surfaces=day.CardColors and day.CardColors() or {}
    -- Repaint existing regions in place, keeping the open editor and picker.
    for region,size in pairs(fonts) do paintText(region,size) end
    for region,color in pairs(inks) do region:SetTextColor(unpack(color)) end
    for _,line in ipairs(lines) do line:SetColorTexture(unpack(teal)) end
    for _,paint in ipairs(controls) do paint() end
end
if day then
    if type(day.On)=="function" then
        day.On("Login",syncDaylight,addon)
        day.On("StyleChanged",syncDaylight,addon)
    end
    local plugin=day.For and day.For(addon)
    if plugin and plugin.RegisterSkin then
        plugin.RegisterSkin(addon,function(kit)
            ns.daylightCheck=kit.Check
            if ns.talentCheck then kit.Check(ns.talentCheck) end
        end)
    end
elseif EllesmereUI and EllesmereUI.RegisterSkin then
    EllesmereUI.RegisterSkin(addon,function(api)
        skin=api
        if api.GetFont then font,flags=api.GetFont() end
        if api.GetAccentColor then teal={api.GetAccentColor()} end
    end)
end

local function styleText(region,size)
    if day then fonts[region]=size end
    paintText(region,size)
end
local function tint(region,color)
    if day then inks[region]=color end
    region:SetTextColor(unpack(color))
end
function ns.AccentLine(line)
    if day then lines[#lines+1]=line end
    line:SetColorTexture(unpack(teal))
end
function ns.StyleTab(region)
    if day then styleText(region,11) end
end

local function gearIcon(t,gear)
    t:SetShown(not not gear)
    if gear then
        local icon=gear.icon
        if C_EquipmentSet and C_EquipmentSet.GetEquipmentSetInfo then
            local name,live=C_EquipmentSet.GetEquipmentSetInfo(gear.id)
            if name==gear.name and live then icon=live end
        end
        t:SetTexture(icon or 134400)
    end
end

local function widget(kind, parent, x,y,w,h, template, name)
    local f = CreateFrame(kind, name, parent, template)
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    f:SetSize(w,h)
    return f
end

local function fill(f,r,g,b,a)
    local bg = f:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(r,g,b,a or 1)
    return bg
end

-- Standalone chrome. Overlapping opaque strips form clipped corners and
-- follow the widget when the picker or profile list changes its size.
local function surface(frame, shade, interactive)
    if day then
        -- Use two textures even for the 120 recycled icon picker cells.
        local rim=fill(frame,0,0,0)
        local panel=frame:CreateTexture(nil,"BACKGROUND",nil,1)
        panel:SetPoint("TOPLEFT",1,-1)
        panel:SetPoint("BOTTOMRIGHT",-1,1)
        local hover=false
        local role=not interactive and "card" or frame:GetObjectType()=="EditBox" and "stage" or "control"
        local fallback={shade,shade,shade,1}
        local function paint()
            rim:SetColorTexture(unpack(hover and teal or surfaces.cardEdge or fallback))
            panel:SetColorTexture(unpack(hover and surfaces.controlHover or surfaces[role] or fallback))
        end
        controls[#controls+1]=paint
        if interactive then
            frame:HookScript("OnEnter",function() hover=true paint() end)
            frame:HookScript("OnLeave",function() hover=false paint() end)
        end
        paint()
        return
    end
    local height=GetPhysicalScreenSize and select(2,GetPhysicalScreenSize())
    local px=(height and height>0 and 768/height or 1)/frame:GetEffectiveScale()
    local function layer(inset,level,value)
        local strips={}
        local function strip(dx,dy)
            local t=frame:CreateTexture(nil,"BACKGROUND",nil,level)
            local x,y=(inset+dx)*px,(inset+dy)*px
            t:SetPoint("TOPLEFT",frame,"TOPLEFT",x,-y)
            t:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",-x,y)
            t:SetColorTexture(value,value,value,1)
            strips[#strips+1]=t
        end
        local radius=3-inset
        strip(0,radius)
        strip(1,1)
        strip(radius,0)
        return strips
    end
    local rim=layer(0,-6,interactive and .26 or .21)
    local center=layer(1,-5,shade)
    if interactive then
        local function paint(edge,bg)
            for _,t in ipairs(rim) do t:SetColorTexture(edge,edge,edge,1) end
            for _,t in ipairs(center) do t:SetColorTexture(bg,bg,bg,1) end
        end
        frame:HookScript("OnEnter",function() paint(.42,shade+.055) end)
        frame:HookScript("OnLeave",function() paint(.26,shade) end)
    end
end

local function label(f,x,y,w,text,color,template)
    local l = f:CreateFontString(nil,"OVERLAY",template or "GameFontHighlight")
    styleText(l,template and template:find("Large") and 16 or template=="GameFontHighlightSmall" and 10 or 12)
    l:SetPoint("TOPLEFT",x,-y)
    l:SetWidth(w)
    l:SetJustifyH("LEFT")
    if color or day then tint(l,color or normal) end
    l:SetText(text)
    return l
end

local function texture(f,x,y,size,icon)
    local t = f:CreateTexture(nil,"ARTWORK")
    t:SetPoint("TOPLEFT",x,-y)
    t:SetSize(size,size)
    t:SetTexture(icon)
    return t
end

-- Ellesmere can strip textures on a button during a later skin refresh.
-- Keep Shiftkit artwork on a mouse-transparent child above that surface.
function ns.Artwork(owner)
    local layer=CreateFrame("Frame",nil,owner)
    layer:SetAllPoints(owner)
    layer:SetFrameLevel(owner:GetFrameLevel()+3)
    layer:EnableMouse(false)
    return layer
end

local function button(f,x,y,w,text,fn,primary)
    if day and text=="X" and day.Close then
        local close=day.Close(f,fn,w)
        close:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
        return close
    end
    local b = widget("Button",f,x,y,w,30)
    if skin and text=="X" and skin.CloseButton then
        skin.CloseButton(b)
        b:SetScript("OnClick",fn)
        return b
    elseif skin and skin.Button then
        skin.Button(b,{"glyph","gearIcon","mark","icon","image","indicator"})
    else
        surface(b,.105,true)
    end
    b:SetNormalFontObject(GameFontHighlight)
    local media={["<"]="left",[">"]="right",["X"]="close"}
    if media[text] then
        b.glyph=texture(ns.Artwork(b),(w-14)/2,8,14,"Interface\\AddOns\\Shiftkit\\Media\\"..media[text])
    else
        b:SetText(text)
        if day or skin or primary or text=="Delete" then
            local caption=b:GetFontString()
            if caption then
                styleText(caption,12)
                if primary then tint(caption,teal)
                elseif text=="Delete" then tint(caption,{1,.52,.45})
                elseif day then tint(caption,normal) end
            end
        end
    end
    b:SetScript("OnClick",fn)
    return b
end

local function input(f,x,y,w)
    local e = widget("EditBox",f,x,y,w,30)
    if skin and skin.EditBox then skin.EditBox(e) else surface(e,.035,true) end
    e:SetFontObject(ChatFontNormal)
    styleText(e,12)
    e:SetTextInsets(9,9,0,0)
    e:SetMaxLetters(32)
    e:SetAutoFocus(false)
    e:SetScript("OnEscapePressed",e.ClearFocus)
    e:SetScript("OnEnterPressed",e.ClearFocus)
    return e
end

-- Reuse a single page of buttons even for the full macro icon catalog.
local function pager(f,x,y,w,size,render)
    local items,page = {},1
    local counter = label(f,x+45,y+8,w-90,"",muted)
    counter:SetJustifyH("CENTER")
    local prev,nextPage
    local function turn(delta)
        local pages = math.max(1,math.ceil(#items/size))
        page = math.max(1,math.min(pages,page+delta))
        counter:SetShown(pages>1)
        prev:SetShown(pages>1)
        nextPage:SetShown(pages>1)
        counter:SetText(page .. " / " .. pages)
        for i=1,size do render(i,items[(page-1)*size+i]) end
    end
    prev=button(f,x,y,40,"<",function() turn(-1) end)
    nextPage=button(f,x+w-40,y,40,">",function() turn(1) end)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(_,d) turn(-d) end)
    return function(list,index)
        items,page = list,math.ceil((index or 1)/size)
        turn(0)
    end
end

local function build()
    if day then syncDaylight() end
    local f = CreateFrame("Frame","ShiftkitWindow",UIParent)
    window = f
    f:SetSize(910,572)
    f:SetPoint("CENTER")
    if UIParent.GetWidth and type(UIParent:GetWidth())=="number" then
        f:SetScale(math.min(1,(UIParent:GetWidth()-20)/910,(UIParent:GetHeight()-20)/572))
    end
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",f.StartMoving)
    f:SetScript("OnDragStop",f.StopMovingOrSizing)
    table.insert(UISpecialFrames,"ShiftkitWindow")
    if day then day.Skin(f,{window=true})
    elseif skin and skin.Shell then skin.Shell(f,{noTopBar=true}) else surface(f,.06,false) end
    local header=widget("Frame",f,2,2,906,34)
    fill(header,0,0,0,.42)
    texture(header,9,3,28,ns.icon)
    label(header,44,9,140,addon,teal,"GameFontNormalLarge")
    local player=label(header,476,10,380,character(),muted)
    player:SetJustifyH("RIGHT")
    player:SetWordWrap(false)
    local close=button(header,874,2,28,"X",function() f:Hide() end)
    close:SetSize(28,28)

    content=widget("Frame",f,0,36,910,536)
    local list = widget("Frame",content,12,8,248,516)
    local details = widget("Frame",content,270,8,628,516)
    local edit = widget("Frame",content,270,8,628,516)
    for _,panel in ipairs({list,details,edit}) do
        if skin and skin.Panel then skin.Panel(panel,{}) else surface(panel,.092,false) end
    end
    local search = input(list,10,10,228)
    local hint = label(search,10,8,200,"Search profiles",muted)
    hint:SetDrawLayer("OVERLAY")
    local empty = label(list,18,78,212,"No matching profiles.",muted)
    local selected, refresh, startEdit, editor
    local rows = {}
    for i=1,6 do
        local row = button(list,10,50+(i-1)*65,228,"",function(self)
            selected=self.profile
            refresh()
        end)
        row:SetHeight(62)
        local art=ns.Artwork(row)
        row.mark = art:CreateTexture(nil,"ARTWORK")
        row.mark:SetSize(3,62)
        row.mark:SetPoint("LEFT")
        ns.AccentLine(row.mark)
        row.icon = texture(art,10,9,44)
        row.title = label(art,64,9,158,"")
        row.title:SetWordWrap(false)
        row.info = label(art,64,27,158,"",muted,"GameFontHighlightSmall")
        row.gearIcon=texture(art,64,42,14)
        row.gear=label(art,82,43,138,"",teal,"GameFontHighlightSmall")
        row.gear:SetWordWrap(false)
        rows[i]=row
    end
    local showList = pager(list,10,440,228,6,function(i,p)
        local r=rows[i]
        r.profile=p
        r:SetShown(p~=nil)
        if p then
            r.mark:SetShown(selected==p)
            r.title:SetText(p.name)
            r.icon:SetTexture(p.icon or ns.icon)
            r.info:SetText(p.bars.count.." actions   "..(p.talents and ns.Split(p.talents) or ""))
            gearIcon(r.gearIcon,p.gear)
            r.gear:SetText(p.gear and p.gear.name or "")
            tint(r.title,selected==p and teal or normal)
        end
    end)
    local undo = button(details,502,84,112,"Undo bars",function()
        ns.Confirm("Restore the bars from before your last load? Gear and talents stay as they are.","Undo bars",ns.Undo)
    end)
    local summary = widget("Frame",details,0,0,628,506)
    local portrait=texture(summary,14,14,54)
    local title=label(summary,82,18,510,"",teal,"GameFontNormalLarge")
    title:SetWordWrap(false)
    local setIcon=texture(summary,82,43,20)
    local count=label(summary,108,46,498,"",muted)
    count:SetWordWrap(false)
    local previewBuild=ns.Preview(summary,widget,fill,label,texture,button)
    label(summary,14,451,604,"Loading restores empty slots too. Undo applies to bars only.",muted,"GameFontHighlightSmall")
    button(summary,442,476,172,"Load profile",function() ns.Load(selected) end,true)
    button(summary,14,476,88,"Edit",function() startEdit(selected) end)
    button(summary,110,476,150,"Update snapshot",function()
        local p=selected
        ns.Confirm("Replace " .. p.name .. " with your current bars" ..
            (p.talents and " and talents" or "") .. "?","Update",function()
            local saved,err=ns.Save(p,p.name,p.icon,p.gear,p.talents,true)
            if not saved then return ns.Message(err) end
            selected=saved
            refresh()
            ns.Message("Updated " .. p.name)
        end)
    end)
    button(summary,268,476,88,"Delete",function()
        local p=selected
        ns.Confirm("Delete " .. p.name .. " from Shiftkit?","Delete",function()
            for i,v in ipairs(ns.db.profiles) do
                if v==p then table.remove(ns.db.profiles,i) break end
            end
            selected=nil
            refresh()
        end)
    end)
    local welcome=label(details,142,212,340,"Save your current bars as a new profile, or select a profile on the left.",muted)
    button(list,10,476,228,"+ New profile",function() startEdit(nil) end,true)

    refresh=function()
        editor:Hide()
        details:Show()
        undo:SetShown(ns.db.undo~=nil)
        local filter=search:GetText():lower()
        hint:SetShown(filter=="")
        local matches={}
        for _,p in ipairs(ns.db.profiles) do
            if p.name:lower():find(filter,1,true) then matches[#matches+1]=p end
        end
        table.sort(matches,function(a,b) return a.name:lower()<b.name:lower() end)
        local index
        for i,p in ipairs(matches) do if selected==p then index=i end end
        selected=matches[index or 1]
        showList(matches,index)
        empty:SetText(filter=="" and "No saved profiles yet." or "No matching profiles.")
        empty:SetShown(#matches==0)
        summary:SetShown(selected~=nil)
        welcome:SetShown(not selected)
        if not selected then return end
        portrait:SetTexture(selected.icon)
        title:SetText(selected.name)
        local bars=selected.bars
        gearIcon(setIcon,selected.gear)
        count:ClearAllPoints()
        count:SetPoint("TOPLEFT",selected.gear and 108 or 82,-46)
        count:SetText((selected.gear and selected.gear.name or "Keep current gear")..
            "     /     "..(selected.talents and selected.talents.total.." talent points" or "Keep current talents")..
            (bars.skipped>0 and ("     /     "..bars.skipped.." skipped") or ""))
        previewBuild(selected)
    end
    ns.Refresh=refresh
    search:SetScript("OnTextChanged",refresh)

    editor=edit
    edit=widget("Frame",editor,125,48,378,394)
    local heading=label(edit,20,20,330,"",teal,"GameFontNormalLarge")
    local name=input(edit,90,64,266)
    local old,icon,gear,icons
    local iconButton=button(edit,20,50,56,"")
    iconButton:SetHeight(56)
    local preview=texture(ns.Artwork(iconButton),3,3,50)
    iconButton.icon=preview
    label(edit,20,119,330,"Click the icon to choose a different one.",muted)
    label(edit,20,160,330,"EQUIPMENT SET",muted,"GameFontHighlightSmall")
    local gearButton=button(edit,20,180,336,"")
    gearButton.gearIcon=texture(ns.Artwork(gearButton),7,4,22)
    local talents=widget("CheckButton",edit,15,222,30,30,"UICheckButtonTemplate")
    if day then
        ns.talentCheck=talents
        if ns.daylightCheck then ns.daylightCheck(talents) end
    elseif skin and skin.Checkbox then skin.Checkbox(talents) end
    label(edit,50,231,300,"Include talent build")
    local note=label(edit,20,262,338,"",muted)
    local warning=label(edit,20,304,340,"",{1,.55,.42})
    button(edit,20,342,104,"Cancel",function() refresh() end)
    button(edit,134,342,222,"Save profile",function()
        local saved,err=ns.Save(old,name:GetText(),icon,gear,talents:GetChecked(),false)
        if not saved then return warning:SetText(err) end
        selected=saved
        search:SetText("")
        refresh()
    end,true)
    local function drawGear()
        gearIcon(gearButton.gearIcon,gear)
        gearButton:SetText((gear and gear.name or "None") .. "   >")
    end
    startEdit=function(p)
        search:ClearFocus()
        old,icon,gear=p,p and p.icon or ns.icon,p and p.gear
        heading:SetText(p and "Edit profile" or "Save current bars")
        name:SetText(p and p.name or "")
        preview:SetTexture(icon)
        drawGear()
        talents:SetChecked(p and p.talents~=nil or false)
        note:SetText(p and "Keeps saved bars. Newly enabled talents use your current build." or
            "Captures your current bars and, if checked, your current talent ranks.")
        warning:SetText("")
        details:Hide()
        editor:Show()
        name:SetFocus()
    end

    local function overlay()
        local panel=widget("Frame",content,0,0,910,536)
        panel:SetFrameLevel(content:GetFrameLevel()+15)
        panel:EnableMouse(true)
        panel:EnableMouseWheel(true)
        if day then surface(panel,.06,false) else fill(panel,.06,.062,.062,1) end
        panel:Hide()
        return panel
    end
    local shade=overlay()
    local picker=widget("Frame",shade,125,38,660,460)
    local pickerTitle=label(picker,24,20,400,"",teal,"GameFontNormalLarge")
    button(picker,535,12,100,"Back",function() shade:Hide() end)
    local cells,choices={},{}
    local function grid(parent,size,cols,width,height,choose)
        local buttons={}
        for i=1,size do
            local b=button(parent,24+(i-1)%cols*width,58+math.floor((i-1)/cols)*height,width-4,"",
                function(self) choose(self.value) shade:Hide() end)
            b:SetHeight(height-4)
            buttons[i]=b
        end
        return buttons
    end
    local iconPanel=widget("Frame",picker,0,0,660,460)
    local gearPanel=widget("Frame",picker,0,0,660,460)
    cells=grid(iconPanel,15*8,15,41,43,function(value)
        icon=value
        preview:SetTexture(value)
    end)
    for _,cell in ipairs(cells) do cell.image=texture(ns.Artwork(cell),2,3,33) end
    local showIcons=pager(iconPanel,24,410,612,#cells,function(i,value)
        local cell=cells[i]
        cell:SetShown(value~=nil)
        cell.value=value
        if value then cell.image:SetTexture(value) end
    end)
    choices=grid(gearPanel,16,2,306,43,function(value)
        gear=value or nil
        drawGear()
    end)
    for _,b in ipairs(choices) do b.gearIcon=texture(ns.Artwork(b),8,6,27) end
    local showGear=pager(gearPanel,24,410,612,#choices,function(i,value)
        local b=choices[i]
        b:SetShown(value~=nil)
        b.value=value
        gearIcon(b.gearIcon,value)
        b:SetText(value and value.name or "None")
    end)
    iconButton:SetScript("OnClick",function()
        if not icons then
            icons={ns.icon,134400}
            local seen={}
            local function add(id)
                if id and not seen[id] then icons[#icons+1]=id seen[id]=true end
            end
            for slot=1,180 do
                local ok,id=pcall(GetActionTexture,slot)
                if ok and not (issecretvalue and issecretvalue(id)) then add(id) end
            end
            for _,api in ipairs({"GetLooseMacroIcons","GetLooseMacroItemIcons","GetMacroIcons","GetMacroItemIcons"}) do
                local batch={}
                if _G[api] then _G[api](batch) end
                for _,id in ipairs(batch) do add(id) end
            end
        end
        pickerTitle:SetText("Choose an icon")
        gearPanel:Hide()
        iconPanel:Show()
        showIcons(icons)
        shade:Show()
    end)
    gearButton:SetScript("OnClick",function()
        local sets=ns.GearSets()
        pickerTitle:SetText(#sets==0 and "No equipment sets saved in WoW" or "Link an equipment set")
        table.insert(sets,1,false)
        iconPanel:Hide()
        gearPanel:Show()
        showGear(sets)
        shade:Show()
    end)

    local veil=overlay()
    local confirm=widget("Frame",veil,125,38,660,460)
    local question=label(confirm,90,146,480,"",nil,"GameFontHighlightLarge")
    question:SetJustifyH("CENTER")
    local yes=button(confirm,98,264,148,"",nil,true)
    local skip=button(confirm,256,264,148,"")
    button(confirm,414,264,148,"Cancel",function() veil:Hide() end)
    function ns.Confirm(text,action,accept,alternative,other)
        question:SetText(text)
        yes:SetText(action)
        yes:SetScript("OnClick",function() veil:Hide() accept() end)
        skip:SetShown(other~=nil)
        if other then
            skip:SetText(alternative)
            skip:SetScript("OnClick",function() veil:Hide() other() end)
        end
        veil:Show()
    end
    content:SetScript("OnHide",function()
        shade:Hide()
        veil:Hide()
        search:ClearFocus()
        name:ClearFocus()
    end)
    refresh()
    if #ns.db.profiles==0 then startEdit(nil) end
end

-- One browser and one selection. Only the standalone shell has a title
-- bar, a close button and drag handlers.
function ns.DockProfiles(pane)
    if not window then build() end
    content:ClearAllPoints()
    content:SetParent(pane)
    content:SetPoint("CENTER",pane,"CENTER")
    content:SetFrameLevel(pane:GetFrameLevel()+1)
    window:Hide()
    local function fit()
        local w,h=pane:GetWidth(),pane:GetHeight()
        if w>0 and h>0 then content:SetScale(math.min(w/910,h/536)) end
    end
    pane:SetScript("OnSizeChanged",fit)
    fit()
end

function ns.UndockProfiles()
    content:ClearAllPoints()
    content:SetParent(window)
    content:SetScale(1)
    content:SetFrameLevel(window:GetFrameLevel()+1)
    content:SetPoint("TOPLEFT",window,"TOPLEFT",0,-36)
end

function ns.Toggle()
    if ns.CloseInline then ns.CloseInline() end
    if not window then build()
    elseif window:IsShown() then window:Hide()
    else window:Show() ns.Refresh() end
end
