local root = arg[1] or "42.22/media/lua"
local loadModule = require
package.path = root .. "/shared/?.lua;" .. package.path
local Collectors = loadModule "CjsAnimalCollectors"
package, next = nil, nil

local hour, month, day = 100, 1, 1
local calendar = {}
function calendar:get(field)
    if field == 1 then return 1994 end
    if field == 2 then return month - 1 end
    if field == 5 then return day end
    return 0
end
function getGameTime()
    return {
        getWorldAgeHours = function() return hour end,
        getCalender = function() return calendar end,
    }
end

local function list(items)
    items = items or {}
    return {
        size = function() return #items end,
        get = function(_, i) return items[i + 1] end,
        isEmpty = function() return #items == 0 end,
        addAll = function(_, values)
            for _, value in ipairs(values) do items[#items + 1] = value end
        end,
        iterator = function()
            local index = 0
            return {
                hasNext = function() return index < #items end,
                next = function()
                    index = index + 1
                    return items[index]
                end,
            }
        end,
    }
end

ArrayList = {new = list}
local zone = {id = 569, animals = {}, hutches = {}}
function zone:getId() return self.id end
function zone:getAnimalsInZone() return list(self.animals) end
function zone:getHutchs() return list(self.hutches) end
local squares = {}
function getCell()
    return {getGridSquare = function(_, x) return squares[x] end}
end
DesignationZoneAnimal = {getZone = function(x) return squares[x].zone end}
local registry = {}
ModData = {getOrCreate = function() return registry end}
function getText(key) return key end
function instanceItem(itemType) return itemType end

AnimalDefinitions = {animals = {
    hen = {eggType = "Base.Egg"},
    turkeyhen = {eggType = "Base.TurkeyEgg", minClutchSize = 9, maxClutchSize = 16, layEggPeriodStart = 5},
}}
local function animal(kind)
    local result = {kind = kind, modData = {}, zone = zone, activeMilk = true, hoursSinceMilking = 0}
    local data = {
        canHaveMilk = function() return result.activeMilk end,
        getMilkInc = function() return 0.4 end,
        getWoolInc = function() return 0.25 end,
        haveLayingEggPeriod = function() return kind == "turkeyhen" end,
        getLastTimeMilkedInHour = function() return result.hoursSinceMilking / 24 end,
    }
    local breed = {
        getMilkType = function() return "CowMilk" end,
        getWoolType = function() return "Base.WoolRaw" end,
    }
    function result:getDZone() return self.zone end
    function result:isDead() return self.dead end
    function result:isWild() return false end
    function result:isOnHook() return false end
    function result:getVehicle() return nil end
    function result:getModData() return self.modData end
    function result:getData() return data end
    function result:getBreed() return breed end
    function result:canBeMilked() return kind == "cow" end
    function result:canBeSheared() return kind == "sheep" end
    function result:getAnimalType() return kind end
    function result:getUsedGene() return nil end
    function result:getEggsPerDay() return AnimalDefinitions.animals[kind] and 1 or 0 end
    return result
end

dofile(root .. "/shared/CjsAnimalCollectorsProduction.lua")
local function build(kind, x, zoneAtSquare)
    local objects = {}
    local square = {
        zone = zoneAtSquare,
        getX = function() return x end,
        getY = function() return 10 end,
        getZ = function() return 0 end,
        getObjects = function() return list(objects) end,
    }
    squares[x] = square
    local modData = {}
    local object = {
        getModData = function() return modData end,
        hasModData = function() return true end,
        getSquare = function() return square end,
    }
    objects[1] = object
    CjsAnimalCollectorBuild[kind]({thumpable = object})
    return object, modData[Collectors.key], square, objects
end

local contents = {}
local capacity, carried = 0, 0
local vessel = {amount = 0}
function vessel:getCapacity() return 1 end
function vessel:getAmount() return self.amount end
function vessel:addFluid(_, amount) self.amount = self.amount + amount end
local inventory = {
    hasRoomFor = function() return carried < capacity end,
    AddItem = function(_, item)
        contents[item] = (contents[item] or 0) + 1
        carried = carried + 1
        return item
    end,
    getFirstAvailableFluidContainer = function(_, milkType)
        assert(milkType == "CowMilk")
        if vessel.amount < 1 then return {getFluidContainer = function() return vessel end} end
    end,
}
local player = {
    getInventory = function() return inventory end,
    Say = function(self, text) self.message = text end,
}

local hen = animal("hen")
hen.zone = nil
local _, _, hutchSquare = build("eggs", 0)
hutchSquare.zone = zone
zone.hutches = {{
    getSquare = function() return hutchSquare end,
    getAnimalInside = function() return {values = function() return {hen, hen} end} end,
}}
local egg, eggState, _, objects = build("eggs", 1, zone)
hour = 124
Collectors.open(player, egg)
assert(math.abs(eggState.stock["Base.Egg"] - 0.5) < 1e-9)
local spare, spareState = build("eggs", 2, zone)
hour = 148
Collectors.open(player, spare)
assert(player.message == "ContextMenu_CjsAnimalCollectors_Occupied")
Collectors.open(player, egg)
assert(eggState.stock["Base.Egg"] == 1)
assert(player.message == "ContextMenu_CjsAnimalCollectors_NeedSpace")
capacity = 1000
Collectors.open(player, egg)
assert(contents["Base.Egg"] == 1)
Collectors.open(player, egg)
assert(contents["Base.Egg"] == 1)
objects[1] = nil
hour = 196
Collectors.open(player, spare)
assert(contents["Base.Egg"] == 1)
assert(spareState.zone == zone.id)
hour = 244
Collectors.open(player, spare)
assert(contents["Base.Egg"] == 2)

zone.hutches = {}
local cow, ewe, turkey = animal("cow"), animal("sheep"), animal("turkeyhen")
zone.animals = {cow, ewe, turkey}
local milk, milkState = build("milk", 3, zone)
local wool, woolState = build("wool", 4, zone)
hour = 264
Collectors.open(player, milk)
assert(vessel.amount == 1 and milkState.stock.CowMilk == 3)
Collectors.open(player, milk)
assert(milkState.stock.CowMilk == 3)
vessel.amount = 0
Collectors.open(player, milk)
assert(vessel.amount == 1 and milkState.stock.CowMilk == 2)
Collectors.open(player, wool)
assert(contents["Base.WoolRaw"] == 2 and woolState.stock["Base.WoolRaw"] == 0.5)
hour = 266
cow.dead = true
Collectors.open(player, milk)
assert(milkState.stock.CowMilk == 2)
cow.dead = false

month, day = 4, 30
Collectors.open(player, spare)
hour, month, day = 290, 5, 1
Collectors.open(player, spare)
assert(not spareState.stock["Base.TurkeyEgg"])
hour, month, day = 1050, 6, 1
Collectors.open(player, spare)
assert(contents["Base.TurkeyEgg"] == 8)
Collectors.open(player, wool)
assert(contents["Base.WoolRaw"] == 34)
assert(woolState.stock["Base.WoolRaw"] > 0)

local newcomer = animal("cow")
zone.animals = {newcomer}
Collectors.open(player, milk)
local existingMilk = milkState.stock.CowMilk
hour = hour + 30 * 24
newcomer.activeMilk = false
newcomer.hoursSinceMilking = 30 * 24
Collectors.open(player, milk)
assert(math.abs(milkState.stock.CowMilk - existingMilk - 21 * 24 * 0.2) < 1e-9)
Collectors.open(player, milk)
assert(math.abs(milkState.stock.CowMilk - existingMilk - 21 * 24 * 0.2) < 1e-9)

local outside = build("milk", 5)
Collectors.open(player, outside)
assert(player.message == "ContextMenu_CjsAnimalCollectors_NoZone")
print("Collector catch-up, hutch, fractional yields, capacity, duplicate machines, and seasonal tests passed")
