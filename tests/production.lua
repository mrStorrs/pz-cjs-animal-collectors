local root = arg[1] or "42.22/media/lua"
local loadModule = require
package.path = root .. "/shared/?.lua;" .. package.path
local Collectors = loadModule "CjsAnimalCollectors"
loadModule "CjsAnimalCollectorsCarcasses"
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
ModData = {
    get = function(key) return registry[key] end,
    getOrCreate = function(key)
        registry[key] = registry[key] or {}
        return registry[key]
    end,
}
CjsAnimalCollectorsBridge = {
    available = function() return true end,
    collectMilk = function(animal)
        if not animal.udder or animal.dead then return end
        local record = registry.CjsAnimalCollectorsMilk[zone.id]
        local collected = math.min(animal.udder, 80 - record.total)
        record.milk.CowMilk = (record.milk.CowMilk or 0) + collected
        record.total = record.total + collected
        animal.udder = 0
    end,
}
function getText(key) return key end
function instanceItem(itemType) return itemType end

AnimalDefinitions = {animals = {
    hen = {eggType = "Base.Egg", dung = "Dung_Chicken"},
    cow = {dung = "Base.Dung_Cow", dungChancePerDay = 70},
    turkeyhen = {eggType = "Base.TurkeyEgg", minClutchSize = 9, maxClutchSize = 16, layEggPeriodStart = 5},
}}
local function animal(kind)
    local result = {kind = kind, modData = {}, zone = zone}
    local data = {
        getWoolInc = function() return 0.25 end,
        haveLayingEggPeriod = function() return kind == "turkeyhen" end,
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
    function result:getFeatherItem() return kind == "hen" and "Base.ChickenFeather" or nil end
    function result:getEggsPerDay()
        local definition = AnimalDefinitions.animals[kind]
        return definition and definition.eggType and 1 or 0
    end
    return result
end

dofile(root .. "/shared/CjsAnimalCollectorsProduction.lua")
local function fluidTank()
    local tank = {amount = 0, capacity = 40, locked = true}
    function tank:getCapacity() return self.capacity end
    function tank:getAmount() return self.amount end
    function tank:isFull() return self.amount >= self.capacity end
    function tank:setInputLocked(locked) self.locked = locked end
    function tank:addFluid(kind, amount)
        assert(not self.locked and kind == "CowMilk")
        self.amount = math.min(self.amount + amount, self.capacity)
    end
    return tank
end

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
    local tank = kind == "milk" and fluidTank()
    local object = {
        getModData = function() return modData end,
        hasModData = function() return true end,
        getSquare = function() return square end,
        getFluidContainer = function() return tank end,
    }
    objects[1] = object
    CjsAnimalCollectorBuild[kind]({thumpable = object})
    return object, modData[Collectors.key], square, objects
end

local contents = {}
local capacity, carried = 0, 0
local inventory = {
    hasRoomFor = function() return carried < capacity end,
    AddItem = function(_, item)
        contents[item] = (contents[item] or 0) + 1
        carried = carried + 1
        return item
    end,

}
Perks = {Husbandry = "Husbandry"}
local player = {
    getPerkLevel = function(self) return self.skill or 0 end,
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
cow.udder = 8
local tank = Collectors.open(player, milk)
assert(tank.amount == 4 and cow.udder == 0 and not milkState.stock.CowMilk and tank.locked)
Collectors.open(player, milk)
assert(tank.amount == 4)
tank.amount = 39
cow.udder = 120
Collectors.open(player, milk)
assert(tank.amount == 40 and not milkState.stock.CowMilk)
tank.amount = 0
Collectors.open(player, milk)
assert(tank.amount == 0)
player.skill = 5
hour = 269
cow.udder = 2
Collectors.open(player, milk)
assert(math.abs(tank.amount - 1.2) < 1e-9)
player.skill = 10
hour = 274
cow.udder = 2
Collectors.open(player, milk)
assert(math.abs(tank.amount - 2.6) < 1e-9)
player.skill = 0
Collectors.open(player, wool)
assert(contents["Base.WoolRaw"] == 3 and woolState.stock["Base.WoolRaw"] == 0.75)
hour = 276
cow.dead = true
Collectors.open(player, milk)
assert(math.abs(tank.amount - 2.6) < 1e-9)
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
assert(contents["Base.WoolRaw"] == 35)
assert(woolState.stock["Base.WoolRaw"] > 0)

local newcomer = animal("cow")
zone.animals = {newcomer}
Collectors.open(player, milk)
tank.amount = 0
hour = hour + 30 * 24
for _ = 1, 22 do
    newcomer.udder = 4
    CjsAnimalCollectorsBridge.collectMilk(newcomer)
end
assert(newcomer.udder == 0 and registry.CjsAnimalCollectorsMilk[zone.id].total == 80)
Collectors.open(player, milk)
assert(tank.amount == 40 and not milkState.stock.CowMilk)
Collectors.open(player, milk)
assert(tank.amount == 40 and not milkState.stock.CowMilk)

hen.zone = zone
zone.animals = {hen, newcomer}
local byproducts, byproductState = build("byproducts", 6, zone)
local manure = registry.CjsAnimalCollectorsManure[zone.id]
assert(manure.x == 6 and type(manure.drops) == "table")
manure.drops = {["Base.Dung_Cow"] = 5, ["Base.Dung_Pig"] = 3}
hour = hour + 240
Collectors.open(player, byproducts)
assert(contents["Base.ChickenFeather"] == 1 and contents["Base.Dung_Cow"] == 2 and contents["Base.Dung_Pig"] == 1)
assert(math.abs(byproductState.stock["Base.ChickenFeather"] - 0.8) < 1e-9)
assert(byproductState.stock["Base.Dung_Cow"] == 0.5 and byproductState.stock["Base.Dung_Pig"] == 0.5)
Collectors.open(player, byproducts)
assert(contents["Base.ChickenFeather"] == 1 and contents["Base.Dung_Cow"] == 2 and contents["Base.Dung_Pig"] == 1)
player.skill = 10
manure.drops["Base.Dung_Pig"] = 1
hour = hour + 240
Collectors.open(player, byproducts)
assert(contents["Base.ChickenFeather"] == 4)
assert(math.abs(byproductState.stock["Base.ChickenFeather"] - 0.08) < 1e-9)
assert(contents["Base.Dung_Pig"] == 2 and math.abs(byproductState.stock["Base.Dung_Pig"] - 0.2) < 1e-9)
assert(contents["Base.Dung_Cow"] == 2 and not contents["Base.Dung_Chicken"])

registry.CjsAnimalCollectorsManure[zone.id] = nil
byproductState.stock["Base.Dung_Cow"] = 1.5
Collectors.open(player, byproducts)
assert(registry.CjsAnimalCollectorsManure[zone.id].x == 6)
assert(contents["Base.Dung_Cow"] == 3 and byproductState.stock["Base.Dung_Cow"] == 0.5)

local outside = build("milk", 5)
Collectors.open(player, outside)
assert(player.message == "ContextMenu_CjsAnimalCollectors_NoZone")
print("Collector catch-up, hutch, fractional yields, capacity, duplicate machines, seasonality, and byproducts passed")
