local addon, ns = ...
ns.icon = "Interface\\AddOns\\" .. addon .. "\\Media\\icon"

function ns.Message(text)
    print("|cff56dfc6" .. addon .. "|r  " .. text)
end

function ns.GearSets()
    local sets = {}
    if C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs then
        for _, id in ipairs(C_EquipmentSet.GetEquipmentSetIDs() or {}) do
            local name, icon = C_EquipmentSet.GetEquipmentSetInfo(id)
            if name then sets[#sets+1] = {id=id, name=name, icon=icon} end
        end
    end
    table.sort(sets, function(a,b) return a.name < b.name end)
    return sets
end

local function equip(gear)
    for _, set in ipairs(ns.GearSets()) do
        if gear.id == set.id and gear.name == set.name then
            local ok, result = pcall(C_EquipmentSet.UseEquipmentSet, gear.id)
            if not ok or result == false then ns.Message("Could not equip " .. gear.name) end
            return
        end
    end
    ns.Message("Relink the missing equipment set " .. gear.name)
end

function ns.Save(old, name, icon, gear, talents, capture)
    name = name:match("^%s*(.-)%s*$")
    if name == "" or name:find("|",1,true) then return nil, "Enter a name without vertical bars." end
    local index
    for i, p in ipairs(ns.db.profiles) do
        if p == old then index = i
        elseif p.name:lower() == name:lower() then return nil, "That name is taken." end
    end
    local bars, build, err
    if capture or not old then
        bars, err = ns.CaptureBars()
        if not bars then return nil, err end
    else
        bars = old.bars
    end
    if talents then
        if old and old.talents and not capture then
            build = old.talents
        else
            build, err = ns.CaptureTalents()
            if not build then return nil, err end
        end
    end
    local p = {name=name, icon=icon, gear=gear, bars=bars, talents=build}
    ns.db.profiles[index or #ns.db.profiles+1] = p
    return p
end

local function restore(p, original)
    if InCombatLockdown() or GetCursorInfo() then
        return ns.Message("Leave combat and clear the cursor first.")
    end
    local backup, err = ns.CaptureBars()
    if not backup then return ns.Message(err) end
    ns.db.undo = original or backup
    local ok, message = ns.ApplyBars(p.bars)
    ns.Message(message)
    if ok and p.gear then equip(p.gear) end
    ns.Refresh()
end

function ns.Undo()
    if ns.busy or not ns.db.undo then return end
    local ok, message = ns.ApplyBars(ns.db.undo)
    if ok then ns.db.undo = nil end
    ns.Message(message)
    ns.Refresh()
end

function ns.Load(p)
    if ns.busy then return end
    if InCombatLockdown() or GetCursorInfo() then return ns.Message("Leave combat and clear the cursor first.") end
    if not p.talents then return restore(p) end
    local cost, reason = ns.TalentCost(p.talents)
    if cost == 0 then return restore(p) end
    local skip = function() restore(p) end
    if not cost then
        return ns.Confirm(reason .. "\nLoad " .. p.name .. " without talents?", "Skip talents", skip)
    end
    ns.Confirm("Stage " .. cost .. " talent points on " .. p.name ..
        "? Review and apply in Talents within 60 seconds to load bars and gear.", "Stage talents", function()
        if ns.busy or InCombatLockdown() or GetCursorInfo() then return ns.Message("Cannot learn talents right now.") end
        if ns.TalentCost(p.talents) ~= cost then return ns.Message("Talents changed. Load again.") end
        local original, err = ns.CaptureBars()
        if not original then return ns.Message(err) end
        ns.busy = true
        ns.Message("Staging talents for " .. p.name .. "…")
        ns.ApplyTalents(p.talents, function(ok, message)
            ns.busy = false
            ns.Message(message)
            if ok then restore(p, original) end
        end)
    end, "Skip talents", skip)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
    local key = addon .. "DB"
    _G[key] = _G[key] or {profiles={}, minimap={}}
    ns.db = _G[key]
    local minimap=ns.db.minimap or {}
    ns.db.minimap=minimap
    -- Avoid stacking with every launcher using LibDBIcon's 225 degree default.
    minimap.minimapPos=minimap.minimapPos or 152
    if minimap.hide==nil then minimap.hide=false end
    local broker = LibStub("LibDataBroker-1.1")
    local launcher = broker:NewDataObject(addon, {
        type="launcher", label=addon, text=addon, icon=ns.icon,
        OnClick=function() ns.Toggle() end,
        OnTooltipShow=function(t)
            t:AddLine(addon, .34,.88,.78)
            t:AddLine("Click to browse action bar profiles",1,1,1)
        end
    })
    local map = LibStub("LibDBIcon-1.0")
    map:Register(addon, launcher, minimap)
    _G["SLASH_" .. addon .. "1"] = "/" .. addon:lower()
    SlashCmdList[addon] = function(msg)
        if msg=="minimap" or msg=="minimap show" or msg=="minimap hide" then
            minimap.hide=msg=="minimap hide" or (msg=="minimap" and not minimap.hide)
            if minimap.hide then map:Hide(addon) else map:Show(addon) end
            local hint=ns.daylight and " Check the Daylight minimap drawer if grouped."
                or EllesmereUI and " Check the Ellesmere minimap menu if grouped." or ""
            ns.Message(minimap.hide and "Minimap icon hidden." or "Minimap icon enabled."..hint)
        else
            ns.Toggle()
        end
    end
end)
