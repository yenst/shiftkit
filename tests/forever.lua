local ns={Message=print}
assert(loadfile("Preview.lua"))("Shiftkit",ns)
local nodes,keys={},{}
local pending,points,staged={},51,false
local ranks={{},{5,3,2,1,2,3,1,3,5,1,5,3,1},{5,2,3,3,2,1}}
for tab=1,3 do
    for i=1,18 do
        local id=tab*100+i
        keys[#keys+1]=id
        nodes[id]={groupIDs={tab},entryIDs={id},posX=i%4,posY=math.floor(i/4),
            currentRank=ranks[tab][i] or 0,maxRanks=5,canPurchaseRank=true}
    end
end
function InCombatLockdown() return false end
C_ClassTalents={GetActiveConfigID=function() return 7 end}
C_Traits={
    GetConfigInfo=function(id) assert(id==7) return {treeIDs={12}} end,
    GetGroupDisplayInfoByTreeID=function() return {
        {groupID=2,orderIndex=1,displayName="Protection"},
        {groupID=3,orderIndex=2,displayName="Retribution"},
        {groupID=1,orderIndex=0,displayName="Holy"}} end,
    GetTreeNodes=function() return keys end,
    GetNodeInfo=function(_,id) return nodes[id] end,
    GetEntryInfo=function(_,id) return {definitionID=id} end,
    GetDefinitionInfo=function(id) return {overrideIcon=id} end,
    GetTreeCurrencyInfo=function() return {{quantity=points}} end,
    ConfigHasStagedChanges=function() return staged end,
    PurchaseRank=function(_,id) staged=true pending[id]=(pending[id] or 0)+1 return true end,
    RollbackConfig=function() staged=false pending={} end,
}
local tick
C_Timer={After=function(_,f) tick=f end}
assert(loadfile("Talents.lua"))("Shiftkit",ns)
local build=assert(ns.CaptureTalents())
assert(ns.Split(build)=="0 / 35 / 16" and build.total==51 and #build.nodes==54)
assert(ns.TalentCost(build)==0)
for _,n in pairs(nodes) do n.currentRank=0 end
assert(ns.TalentCost(build)==51)
nodes[101].currentRank=1
assert(not ns.TalentCost(build))
nodes[101].currentRank=0
local result
local function done(ok) result=ok end
ns.ApplyTalents(build,done)
assert(staged and not ns.CaptureTalents())
tick()
assert(result==nil)
C_Traits.RollbackConfig()
tick()
assert(result==false)
ns.ApplyTalents(build,done)
for id,n in pairs(pending) do nodes[id].currentRank=n end
staged=false
tick()
assert(result)
print("Forever tests passed")
