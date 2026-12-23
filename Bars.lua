local _, ns = ...

-- Forever has ten regular/stance pages and three additional bars. Avoid
-- temporary vehicle/override pages 11 and 12 even if they contain actions.
local slots = {}
for page = 1, 15 do
    if page <= 10 or page >= 13 then
        for button = 1, 12 do
            slots[#slots + 1] = (page - 1) * 12 + button
        end
    end
end

local function blocked()
    if InCombatLockdown() then return "Leave combat before changing profiles." end
    if GetCursorInfo() then return "Clear your cursor first." end
end

local function spell(id)
    (C_Spell and C_Spell.PickupSpell or PickupSpell)(id)
end

local pickup = {
    spell = spell,
    companion = spell,
    item = function(id)
        (C_Item and C_Item.PickupItem or PickupItem)(id)
    end,
    macro = function(name, macros)
        local index = macros[name]
        if index and GetMacroInfo(index) == name then PickupMacro(index) end
    end,
    equipmentset = function(id)
        if type(id) == "string" then id = C_EquipmentSet.GetEquipmentSetID(id) end
        if id then C_EquipmentSet.PickupEquipmentSet(id) end
    end,
    summonpet = function(id) C_PetJournal.PickupPet(id) end,
    summonmount = function(id)
        if id == 268435455 then -- Random favorite mount
            C_MountJournal.Pickup(0)
        else
            local _, spellID = C_MountJournal.GetMountInfoByID(id)
            if spellID then spell(spellID) end
        end
    end,
}

-- Macro indexes shift on edits, and GetActionInfo can report a macro's
-- displayed spell ID. Only bind by name when it uniquely identifies a macro.
local function macroIndex()
    local names = {}
    local limits = Constants and Constants.MacroConsts or {}
    local account = MAX_ACCOUNT_MACROS or limits.MAX_ACCOUNT_MACROS or 120
    local character = MAX_CHARACTER_MACROS or limits.MAX_CHARACTER_MACROS or 30
    for i = 1, account + character do
        local name = GetMacroInfo(i)
        if name then
            if names[name] == nil then names[name] = i else names[name] = false end
        end
    end
    return names
end

-- false means deliberately empty. A missing entry is never a request to
-- clear a button (unreadable slot, unsupported action or incomplete save).
local function read(slot, macros)
    local kind, id = GetActionInfo(slot)
    if issecretvalue and (issecretvalue(kind) or issecretvalue(id)) then return end
    if not kind then
        local hasAction = C_ActionBar and C_ActionBar.HasAction or HasAction
        if hasAction then
            local occupied = hasAction(slot)
            if (issecretvalue and issecretvalue(occupied)) or occupied then return end
        end
        return false
    end
    if not pickup[kind] then return end
    if kind == "macro" then
        id = GetActionText(slot)
        if (issecretvalue and issecretvalue(id)) or not macros[id] then return end
    end
    if type(id) == "number" or (type(id) == "string" and id ~= "") then
        return { kind = kind, id = id }
    end
end

function ns.CaptureBars()
    local reason = blocked()
    if reason then return nil, reason end
    local snapshot = { slots = {}, count = 0, skipped = 0 }
    local macros = macroIndex()
    for _, slot in ipairs(slots) do
        local ok, action = pcall(read, slot, macros)
        if not ok or action == nil then
            snapshot.skipped = snapshot.skipped + 1
        else
            snapshot.slots[slot] = action
            if action and GetActionTexture then
                local readable, icon = pcall(GetActionTexture,slot)
                if readable and not (issecretvalue and issecretvalue(icon)) then action.icon=icon end
            end
            if action then snapshot.count = snapshot.count + 1 end
        end
    end
    if snapshot.skipped == #slots then return nil, "Action bars are unavailable." end
    return snapshot
end

local function matches(a, b)
    return a == b or (a and b and a.kind == b.kind and a.id == b.id)
end

local function restore(slot, want, macros)
    if want == nil then return false end
    local current = read(slot, macros)
    if current == nil then return false end
    if matches(current, want) then return true end
    if want == false then
        PickupAction(slot)
    else
        -- Never empty the slot to make room. PlaceAction swaps only after
        -- a successful pickup, so missing spells leave the old action intact.
        pickup[want.kind](want.id, macros)
        if not GetCursorInfo() then return false end
        PlaceAction(slot)
    end
    ClearCursor()
    return matches(read(slot, macros), want)
end

function ns.ApplyBars(snapshot)
    if type(snapshot) ~= "table" or type(snapshot.slots) ~= "table" then
        return false, "Missing action bar data."
    end
    local reason = blocked()
    if reason then return false, reason end
    local macros, skipped = macroIndex(), 0
    for _, slot in ipairs(slots) do
        reason = blocked()
        if reason then return false, "Restore interrupted. " .. reason end
        local ok, restored = pcall(restore, slot, snapshot.slots[slot], macros)
        if not ok and GetCursorInfo() then ClearCursor() end
        if not ok or not restored then skipped = skipped + 1 end
    end
    if skipped == #slots then return false, "No action slots could be restored." end
    if skipped > 0 then
        return true, ("Bars applied. %d unavailable or unsupported slots skipped."):format(skipped)
    end
    return true, "Bars applied."
end
