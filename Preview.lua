local _,ns=...
local function axis(nodes,tab,key)
    local values={}
    for _,n in ipairs(nodes) do if n.tab==tab then values[#values+1]=n[key] end end
    table.sort(values)
    local delta={}
    for i=2,#values do
        local d=values[i]-values[i-1]
        if d>0 then delta[#delta+1]=d end
    end
    table.sort(delta)
    local step=delta[math.ceil(#delta/2)] or 1
    local max=key=="x" and 3 or 6
    return function(v)
        if v>values[1]+(max+.5)*step and v/10>=values[1] then v=v/10 end
        return math.min(max,math.max(0,math.floor((v-values[1])/step+.5)))
    end
end

function ns.Split(build)
    if not build then return "Bars only" end
    local total={0,0,0}
    for _,n in ipairs(build.nodes) do total[n.tab]=total[n.tab]+n.rank end
    return table.concat(total," / "),total
end

function ns.Preview(parent,widget,fill,label,texture,button)
    local body=widget("Frame",parent,14,126,600,316)
    local trees,slots={},{}
    local function tile(owner,size,inset)
        local b=widget("Button",owner,0,0,size,size)
        if inset then
            b.edge=fill(b,.012,.012,.012)
        else
            b.edge=fill(b,.26,.26,.26)
            inset=2
        end
        b.pic=texture(b,inset,inset,size-2*inset)
        b.pic:SetTexCoord(.07,.93,.07,.93)
        b:SetScript("OnEnter",function(self)
            if not self.tip then return end
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            if self.spell then GameTooltip:SetSpellByID(self.spell) else GameTooltip:SetText(self.tip) end
            if self.spell then GameTooltip:AddLine(self.tip,.4,1,.85) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
        return b
    end
    local function drawTree(t,build,tab,total)
        local x,y=axis(build.nodes,tab,"x"),axis(build.nodes,tab,"y")
        local used,links,positions=0,0,{}
        t.title:SetText(build.names[tab].."   |cffffd264"..total.."|r")
        for _,n in ipairs(build.nodes) do
            if n.tab==tab then
                used=used+1
                local b=t[used]
                if not b then
                    b=tile(t.frame,32)
                    b.badge=widget("Frame",b,18,18,16,15)
                    fill(b.badge,0,0,0,.94)
                    b.rank=label(b.badge,0,1,16,"",nil,"GameFontHighlightSmall")
                    b.rank:SetJustifyH("CENTER")
                    t[used]=b
                end
                local px,py=16+x(n.x)*43,36+y(n.y)*40
                positions[n.key]={x=px+16,y=py+16,node=n}
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT",px,-py)
                b.pic:SetTexture(n.icon or 134400)
                b.pic:SetDesaturated(n.rank==0)
                b.pic:SetAlpha(n.rank==0 and .42 or 1)
                local c=n.rank==0 and {.24,.24,.24} or n.rank==n.cap and {1,.79,.22} or {.32,1,.44}
                b.edge:SetColorTexture(unpack(c))
                b.rank:SetText(n.rank)
                b.rank:SetTextColor(unpack(c))
                b.badge:SetShown(n.rank>0)
                b.spell,b.tip=n.spell,"Saved rank "..n.rank.." / "..n.cap
                b:Show()
            end
        end
        for i=used+1,#t do t[i]:Hide() end
        for _,a in pairs(positions) do
            for _,key in ipairs(a.node.links) do
                local z=positions[key]
                if z then
                    links=links+1
                    local line=t.lines[links] or t.frame:CreateLine(nil,"ARTWORK")
                    t.lines[links]=line
                    line:SetThickness(2)
                    line:SetColorTexture(.91,.72,.35,z.node.rank>0 and .94 or .3)
                    line:SetStartPoint("TOPLEFT",a.x,-a.y)
                    line:SetEndPoint("TOPLEFT",z.x,-z.y)
                    line:Show()
                end
            end
        end
        for i=links+1,#t.lines do t.lines[i]:Hide() end
    end
    local bars=widget("Frame",body,0,0,600,316)
    local pages={1,6,5,3,4,13,14,15,2,10,7,8,9}
    -- Each adjacent slot contributes one physical pixel to the dark divider.
    local scale=bars:GetEffectiveScale() or 1
    local border=math.min(1,1/scale)
    for i,page in ipairs(pages) do
        local x,y=math.floor((i-1)/7)*300,math.fmod(i-1,7)*44
        label(bars,x+1,y+14,34,"P"..page,{.7,.7,.7},"GameFontHighlightSmall")
        for k=1,12 do
            local b=tile(bars,22,border)
            b:SetPoint("TOPLEFT",x+29+(k-1)*22,-y-10)
            slots[(page-1)*12+k]=b
        end
    end
    local function drawBars(p)
        for id,b in pairs(slots) do
            local a=p.bars.slots and p.bars.slots[id]
            b.spell=nil
            b.tip="Slot "..id
            if not a then
                b.pic:SetColorTexture(.145,.145,.145,1)
                b.tip=nil
            else
                local icon=a.icon
                if a.kind=="spell" then
                    b.spell=a.id
                    icon=icon or C_Spell.GetSpellTexture(a.id)
                elseif a.kind=="macro" then icon=icon or select(2,GetMacroInfo(a.id))
                elseif a.kind=="item" then icon=icon or C_Item.GetItemIconByID(a.id) end
                b.pic:SetTexture(icon or 134400)
                b.tip=b.tip.."  "..a.kind.." "..a.id
            end
        end
    end
    local current,talents,actions
    local function show(isTree)
        bars:SetShown(not isTree)
        actions.indicator:SetShown(not isTree)
        talents.indicator:SetShown(isTree)
        for i,t in ipairs(trees) do t.frame:SetShown(isTree) end
        if not isTree then drawBars(current) end
    end
    talents=button(parent,14,84,150,"Talents",function() show(true) end)
    actions=button(parent,170,84,150,"Action bars",function() show(false) end)
    local function underline(b)
        local line=ns.Artwork(b):CreateTexture(nil,"OVERLAY")
        line:SetPoint("BOTTOMLEFT")
        line:SetPoint("BOTTOMRIGHT")
        line:SetHeight(2)
        line:SetColorTexture(.34,.88,.78)
        return line
    end
    actions.indicator=underline(actions)
    talents.indicator=underline(talents)
    for i=1,3 do
        local f=widget("Frame",body,(i-1)*202,0,196,316)
        fill(f,.052,.054,.054)
        local title=label(f,3,10,190,"")
        title:SetJustifyH("CENTER")
        trees[i]={frame=f,title=title,lines={}}
    end
    return function(p)
        current=p
        local build=p.talents
        local enabled=build and build.names~=nil
        talents:SetShown(not not enabled)
        actions:SetText("Action bars   "..p.bars.count)
        actions:ClearAllPoints()
        actions:SetPoint("TOPLEFT",enabled and 170 or 14,-84)
        if enabled then
            local split,totals=ns.Split(build)
            talents:SetText("Talents   "..split)
            for i,t in ipairs(trees) do drawTree(t,build,i,totals[i]) end
        end
        show(not not enabled)
    end
end
