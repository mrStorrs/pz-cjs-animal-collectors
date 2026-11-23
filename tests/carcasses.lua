local root = arg[1] or "42.22/media/lua"
local Carcasses = dofile(root .. "/shared/CjsAnimalCollectorsCarcasses.lua")
local zones = {}
ModData = {
    get = function() return zones end,
    getOrCreate = function() return zones end,
}
local zone = {getId = function() return 44.25 end}
local square = {
    getX = function() return 1 end,
    getY = function() return 1 end,
    getZ = function() return 0 end,
}
local stock = {}
local key = "piglet:landrace"
local creations, stored = 0, 0
local freezer = {
    getItems = function() return {size = function() return 30 + stored end} end,
    getAvailableWeightCapacity = function() return 100 end,
    hasRoomFor = function() return true end,
    AddItem = function(_, corpse) stored = stored + 1 return corpse end,
}
local machine = {
    getSquare = function() return square end,
    getContainer = function() return freezer end,
}
function getCell() return {} end
IsoAnimal = {new = function(_, _, _, _, animalType, breed)
    assert(animalType == "piglet" and breed == "landrace")
    creations = creations + 1
    return {getData = function() return {} end, setHealth = function(_, value) assert(value == 0) end}
end}
IsoDeadBody = {new = function(_, _, placeInWorld)
    assert(placeInWorld == false)
    return {getItem = function() return {} end}
end}
assert(not Carcasses.policy(zone, machine))
Carcasses.setEnabled(zone, machine, true)
local policy = Carcasses.policy(zone, machine)
assert(policy.enabled)
policy.births[key] = 2
Carcasses.accrue(policy, stock, 0.5)
assert(stock[key] == 1)
Carcasses.accrue(policy, stock, 0.5)
assert(stock[key] == 1)
policy.births[key] = 3
Carcasses.setEnabled(zone, machine, false)
assert(not policy.enabled)
Carcasses.accrue(policy, stock, 0.7)
assert(math.abs(stock[key] - 3.1) < 1e-9)
assert(Carcasses.store({}, machine, stock) == 2)
assert(creations == 2 and Carcasses.store({}, machine, stock) == 0)
assert(math.abs(stock[key] - 1.1) < 1e-9)
Carcasses.remove(machine, {zone = zone:getId()})
assert(not Carcasses.policy(zone, machine))
print("Carcass toggling, stored births, one-time credit, skill scaling and freezer capacity passed")
