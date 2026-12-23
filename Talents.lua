local _,ns=...
local T=C_Traits
local function active()
    local s=C_SpecializationInfo
    return C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_ClassTalents.GetActiveConfigID()
        or s and s.GetCombatConfigIDForSpecGroup and s.GetCombatConfigIDForSpecGroup(s.GetActiveSpecGroup())
end

local function read()
    local id=active()
    local cfg=id and T.GetConfigInfo(id)
    local tree=cfg and cfg.treeIDs and cfg.treeIDs[1]
    if not tree then return nil,"Active talent configuration is loading." end
    if T.ConfigHasStagedChanges and T.ConfigHasStagedChanges(id) then
        return nil,"Apply or discard pending talent changes first."
    end
    local groups=T.GetGroupDisplayInfoByTreeID(tree)
    table.sort(groups,function(a,b) return a.orderIndex<b.orderIndex end)
    local build={tree=tree,total=0,nodes={},names={}}
    local tabs={}
    for i,g in ipairs(groups) do
        tabs[g.groupID]=i
        build.names[i]=g.displayName
    end
    local counts={0,0,0}
    for _,key in ipairs(T.GetTreeNodes(tree)) do
        local n=T.GetNodeInfo(id,key)
        if not n then return nil,"Talent data is still loading." end
        local tab
        for _,g in ipairs(n.groupIDs or {}) do
            tab=tabs[g]
            if tab then break end
        end
        local entry=n.activeEntry and n.activeEntry.entryID or n.entryIDs and n.entryIDs[1]
        local rank=n.currentRank or n.ranksPurchased or n.activeRank or 0
        if tab and entry and n.isVisible~=false then
            local e=T.GetEntryInfo(id,entry)
            local d=e and T.GetDefinitionInfo(e.definitionID)
            if not d then return nil,"Talent definitions are still loading." end
            local icon=d.overrideIcon
            if not icon or icon==0 then icon=d.spellID and C_Spell.GetSpellTexture(d.spellID) end
            local links={}
            for _,edge in ipairs(n.visibleEdges or {}) do links[#links+1]=edge.targetNode end
            build.nodes[#build.nodes+1]={key=key,entry=entry,tab=tab,x=n.posX,y=n.posY,
                rank=rank,cap=n.maxRanks,spell=d.spellID,icon=icon,links=links}
            counts[tab]=(counts[tab] or 0)+1
            build.total=build.total+rank
        elseif rank>0 and tab then return nil,"A learned talent could not be read." end
    end
    if counts[1]*counts[2]*counts[3]==0 then return nil,"Waiting for all three talent trees." end
    return build,id
end

local function safe(fn,...)
    local ok,a,b,c=pcall(fn,...)
    if ok then return a,b,c end
    ns.Message(tostring(a))
    return nil,"Talent API error. See chat for details."
end

function ns.CaptureTalents()
    local build,err=safe(read)
    if not build then return nil,err end
    if build.total==0 then return nil,"Spend points before including talents." end
    return build
end

local function plan(saved)
    local live,id=read()
    if not live then return nil,id end
    local changed="Talent layout changed. Save a fresh build."
    if live.tree~=saved.tree then return nil,changed end
    local byID,queue={},{}
    for _,n in ipairs(live.nodes) do byID[n.key]=n end
    local cost=0
    for _,n in ipairs(saved.nodes) do
        local now=byID[n.key]
        if not now or now.entry~=n.entry or n.rank>now.cap or n.rank<0 then return nil,changed end
        byID[n.key]=nil
        if now.rank>n.rank then return nil,"Unlearn conflicting talents first." end
        if now.rank<n.rank then
            cost=cost+n.rank-now.rank
            queue[#queue+1]={key=n.key,left=n.rank-now.rank}
        end
    end
    if next(byID) or cost+live.total~=saved.total then return nil,changed end
    if cost>0 then
        local currency=T.GetTreeCurrencyInfo(id,live.tree,false)[1]
        if not currency or currency.quantity<cost then return nil,"Need "..cost.." free talent points." end
    end
    return cost,id,queue
end

function ns.TalentCost(saved)
    return safe(plan,saved)
end

-- Stage only. Blizzard owns the final confirmation. Never roll back edits
-- made before this request or automatically commit a partially staged build.
function ns.ApplyTalents(saved,done)
    local cost,id,queue=safe(plan,saved)
    if not cost then return done(false,id) end
    if cost==0 then return done(true,"Talents match.") end
    local function stage()
        while cost>0 do
            local before=cost
            for _,q in ipairs(queue) do
                if InCombatLockdown() or active()~=id then return false end
                if q.left>0 and T.GetNodeInfo(id,q.key).canPurchaseRank and T.PurchaseRank(id,q.key) then
                    cost=cost-1
                    q.left=q.left-1
                end
            end
            if before==cost then return false end
        end
        return true
    end
    local ok,complete=pcall(stage)
    if not ok or not complete then
        if active()==id and not InCombatLockdown() and T.RollbackConfig then pcall(T.RollbackConfig,id) end
        return done(false,"Staging stopped. Check pending talents before continuing.")
    end
    ns.Message("Review Talents and click Apply Changes. Bars load after confirmation.")
    if ns.ReviewTalents then ns.ReviewTalents() end
    local polls=0
    local function verify()
        polls=polls+1
        if active()~=id or polls>120 or InCombatLockdown() then
            return done(false,"Load stopped. Check talents and reload the profile.")
        end
        if T.ConfigHasStagedChanges and T.ConfigHasStagedChanges(id) then
            return C_Timer.After(.5,verify)
        end
        local remaining=ns.TalentCost(saved)
        if remaining==0 then return done(true,"Talent build confirmed.") end
        done(false,"Talents differ from the profile. Bars unchanged.")
    end
    C_Timer.After(.5,verify)
end
