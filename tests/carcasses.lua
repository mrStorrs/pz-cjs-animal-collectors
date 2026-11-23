local root = arg[1] or "42.22/media/lua"
local Carcasses = dofile(root .. "/shared/CjsAnimalCollectorsCarcasses.lua")
SandboxVars = {AnimalMatingSeason = false}
AnimalDefinitions = {animals = {
    boar = {mate = "sow"},
    sow = {babyType = "piglet"},
}}
local function animal(animalType, female)
    local data = {
        getDaysSurvived = function() return 100 end,
        getPregnantPeriod = function() return 10 end,
        getTimeBeforeNextPregnancy = function() return 2 end,
    }
    local definition = {
        getMinBaby = function() return 5 end,
        getMaxBaby = function() return 7 end,
    }
    local breed = {getName = function() return "landrace" end}
    local modData = {}
    return {
        isBaby = function() return false end,
        isGeriatric = function() return false end,
        getHealth = function() return 1 end,
        getMinAgeForBaby = function() return 20 end,
        getEggsPerDay = function() return 0 end,
        getAnimalType = function() return animalType end,
        isFemale = function() return female end,
        getData = function() return data end,
        getAdef = function() return definition end,
        getBreed = function() return breed end,
        getModData = function() return modData end,
    }
end

local male, first, second = animal("boar", false), animal("sow", true), animal("sow", true)
local stock = {}
local state = {zone = 1, placed = 0, stock = stock}
local key = "piglet:landrace"
Carcasses.sample(state, {first, second}, 0, 0.5)
Carcasses.sample(state, {male, first, second}, 50, 0.5)
Carcasses.sample(state, {male, first, second}, 289, 0.5)
assert(stock[key] == nil)
Carcasses.sample(state, {male, first, second}, 290, 0.5)
assert(stock[key] == 6)
Carcasses.sample(state, {male, first, second}, 290, 0.5)
assert(stock[key] == 6)
Carcasses.sample(state, {male, first}, 578, 0.5)
assert(stock[key] == 9)
Carcasses.sample(state, {male, first, second}, 866, 0.5)
assert(stock[key] == 12)
Carcasses.sample(state, {male, first, second}, 1106, 0.7)
assert(math.abs(stock[key] - 19.7) < 1e-9)

local creations, stored = 0, 0
local freezer = {
    getItems = function() return {size = function() return 30 + stored end} end,
    getAvailableWeightCapacity = function() return 100 end,
    hasRoomFor = function() return true end,
    AddItem = function(_, corpse) stored = stored + 1 return corpse end,
}
local machine = {
    getSquare = function() return {
        getX = function() return 1 end, getY = function() return 1 end, getZ = function() return 0 end,
    } end,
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
assert(Carcasses.store({}, machine, stock) == 2)
assert(creations == 2 and Carcasses.store({}, machine, stock) == 0)
assert(math.abs(stock[key] - 17.7) < 1e-9)
print("Carcass courtship, first litter, multiple females, missed observations, skill scaling and freezer capacity passed")
