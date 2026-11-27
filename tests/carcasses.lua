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
local contents = 30
local freeWeight = 100
local fits = true
local freezer = {
    getItems = function() return {size = function() return contents + stored end} end,
    getAvailableWeightCapacity = function() return freeWeight end,
    hasRoomFor = function() return fits end,
    AddItem = function(_, corpse)
        stored = stored + 1
        if not fits then freeWeight = 0 end
        return corpse
    end,
}
local machine = {
    getSquare = function() return square end,
    getContainer = function() return freezer end,
}
function getCell() return {} end
CjsAnimalCollectorsBridge = {
    adultCarcass = function(_, _, _, _, animalType, breed)
        assert(animalType == "piglet" and breed == "landrace")
        creations = creations + 1
        return {}
    end,
    migrateBirths = function(policy, animalType, breed, count)
        if animalType ~= "piglet" or breed ~= "landrace" then return false end
        policy.growing[300] = {[key] = count}
        return true
    end,
}
assert(not Carcasses.policy(zone, machine))
Carcasses.setEnabled(zone, machine, true)
local policy = Carcasses.policy(zone, machine)
assert(policy.enabled)
policy.growing = {[100] = {[key] = 2}, [200] = {[key] = 3}}
Carcasses.accrue(policy, stock, 0.5, 99.99)
assert(stock[key] == nil)
Carcasses.accrue(policy, stock, 0.5, 100)
assert(stock[key] == 1)
Carcasses.accrue(policy, stock, 0.5, 199)
assert(stock[key] == 1)
Carcasses.setEnabled(zone, machine, false)
assert(not policy.enabled)
Carcasses.accrue(policy, stock, 0.7, 200)
assert(math.abs(stock[key] - 3.1) < 1e-9)
assert(Carcasses.store({}, machine, stock) == 2)
assert(creations == 2 and Carcasses.store({}, machine, stock) == 0)
assert(math.abs(stock[key] - 1.1) < 1e-9)
policy.births = {[key] = 2, ["missing:breed"] = 3}
Carcasses.accrue(policy, stock, 0.5, 250)
assert(policy.births[key] == nil and policy.births["missing:breed"] == 3)
assert(math.abs(stock[key] - 1.1) < 1e-9)
Carcasses.accrue(policy, stock, 0.5, 300)
assert(math.abs(stock[key] - 2.1) < 1e-9)
fits = false
contents = 1
stored = 0
assert(Carcasses.store({}, machine, stock) == 0)
contents = 0
assert(Carcasses.store({}, machine, stock) == 1)
assert(math.abs(stock[key] - 1.1) < 1e-9)
local blockedKey = "cowcalf:angus"
stock[blockedKey] = "old value"
policy.growing[400] = {[key] = 2, [blockedKey] = 2}
Carcasses.accrue(policy, stock, 0.5, 400)
Carcasses.accrue(policy, stock, 0.5, 400)
assert(math.abs(stock[key] - 2.1) < 1e-9)
assert(policy.growing[400][blockedKey] == 2 and stock[blockedKey] == "old value")
Carcasses.remove(machine, {zone = zone:getId()})
assert(not Carcasses.policy(zone, machine))
print("Carcass maturity, legacy migration, skill scaling and freezer capacity passed")
