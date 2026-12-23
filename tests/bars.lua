-- Run from the project root with lua5.1 tests/bars.lua
local ns = {}
local bars = {
    [1] = { "spell", 100 }, [2] = { "macro", 700, "Heal" },
    [3] = { "item", 33 }, [4] = { "custom", 44 },
    [5] = { "equipmentset", "Raid" }, [120] = { "summonpet", "pet-guid" },
    [145] = { "summonmount", 77 }, [180] = { "spell", 900 },
}
local cursor, combat, failPlace, moves = nil, false, nil, 0
local names = { [1] = "Heal" }
function InCombatLockdown() return combat end
function GetMacroInfo(i) return names[i] end
function GetCursorInfo() if cursor then return cursor[1] end end
function ClearCursor() cursor = nil end
function GetActionInfo(slot)
    assert(slot <= 120 or slot >= 145)
    local action = bars[slot]
    if action then return action[1], action[2] end
end
function GetActionText(slot) return bars[slot][3] end
function PickupMacro(i) cursor = { "macro", i, names[i] } end
function PickupAction(slot) cursor, bars[slot] = bars[slot], nil end
function PlaceAction(slot)
    if slot == failPlace then error("simulated failure") end
    bars[slot], cursor = cursor, bars[slot]
    moves = moves + 1
end
C_Spell = { PickupSpell = function(id)
    if id == 777 then cursor = { "summonmount", 77 }
    elseif id ~= 900 then cursor = { "spell", id } end
end }
C_Item = { PickupItem = function(id) cursor = { "item", id } end }
C_EquipmentSet = {
    GetEquipmentSetID = function(name) if name == "Raid" then return 0 end end,
    PickupEquipmentSet = function(id) if id == 0 then cursor = { "equipmentset", "Raid" } end end,
}
C_MountJournal = { GetMountInfoByID = function(id) return "Mount", id + 700 end }
C_PetJournal = { PickupPet = function(id) cursor = { "summonpet", id } end }

assert(loadfile("Bars.lua"))("Test", ns)
local save = assert(ns.CaptureBars())
assert(save.count == 7 and save.skipped == 1 and save.slots[6] == false)
assert(save.slots[121] == nil and save.slots[144] == nil)
assert(ns.ApplyBars(save) and moves == 0)
bars = { [4] = { "spell", 55 }, [6] = { "item", 200 }, [180] = { "spell", 12 } }
names[1], names[121] = "Empty", "Heal"
cursor = { "item", 88 }
assert(not ns.ApplyBars(save) and cursor[2] == 88 and not ns.CaptureBars())
cursor, combat = nil, true
assert(not ns.ApplyBars(save) and not ns.CaptureBars() and moves == 0)
combat = false
local ok, msg = ns.ApplyBars(save)
assert(ok and msg:match("2 unavailable") and not cursor)
assert(bars[1][2] == 100 and bars[2][2] == 121 and bars[3][2] == 33)
assert(bars[4][2] == 55 and bars[5][2] == "Raid" and bars[6] == nil)
assert(bars[120][2] == "pet-guid" and bars[145][2] == 77 and bars[180][2] == 12)
names[2] = "Heal" -- ambiguous macro
bars[1], bars[2], bars[3], failPlace = nil, nil, nil, 1
assert(ns.ApplyBars(save) and not cursor)
assert(not bars[1] and not bars[2] and bars[3][2] == 33)
assert(not ns.ApplyBars({slots = {}}) and bars[3][2] == 33)
print("Action bar tests passed")
