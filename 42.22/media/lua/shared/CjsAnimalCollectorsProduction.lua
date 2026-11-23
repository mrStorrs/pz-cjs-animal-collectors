local Collectors = require "CjsAnimalCollectors"

local efficiency = 0.5
local solidBatchSize = 32
local monthLengths = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}

local function production(animal, kind)
    local data = animal:getData()
    if kind == "milk" then
        if animal:canBeMilked() and data:canHaveMilk() then
            return animal:getBreed():getMilkType(), data:getMilkInc()
        end
    elseif kind == "wool" then
        if animal:canBeSheared() then
            return animal:getBreed():getWoolType(), data:getWoolInc()
        end
    else
        local eggsPerDay = animal:getEggsPerDay()
        if eggsPerDay <= 0 then return end
        local definition = AnimalDefinitions.animals[animal:getAnimalType()]
        if not definition then return end
        if data:haveLayingEggPeriod() and definition.maxClutchSize and definition.minClutchSize
            and definition.minClutchSize > 0 then
            local gene = animal:getUsedGene("eggClutch")
            local clutch = math.floor(definition.maxClutchSize * (gene and gene:getCurrentValue() or 1))
            return definition.eggType, math.min(clutch, eggsPerDay * monthLengths[definition.layEggPeriodStart]),
                definition.layEggPeriodStart
        end
        return definition.eggType, eggsPerDay / 24
    end
end

local function seasonalClock(calendar, layingMonth)
    local year = calendar:get(1)
    local month = calendar:get(2) + 1
    if month < layingMonth then return year end
    if month > layingMonth then return year + 1 end
    local days = monthLengths[layingMonth]
    if layingMonth == 2 and year % 4 == 0 and (year % 100 ~= 0 or year % 400 == 0) then
        days = 29
    end
    local day = calendar:get(5) - 1 + calendar:get(11) / 24 + calendar:get(12) / 1440
    return year + day / days
end

local function getRegistration(object, state, zone)
    local registry = ModData.getOrCreate(Collectors.key)
    local id = tostring(zone:getId()) .. ":" .. state.kind
    local square = object:getSquare()
    local owner = registry[id]
    if type(owner) == "table" and type(owner.x) == "number"
        and type(owner.y) == "number" and type(owner.z) == "number" then
        if owner.x == square:getX() and owner.y == square:getY() and owner.z == square:getZ() then
            return true
        end
        local ownerSquare = getCell():getGridSquare(owner.x, owner.y, owner.z)
        if not ownerSquare then return false end
        if Collectors.zoneAt(ownerSquare) == zone then
            local objects = ownerSquare:getObjects()
            for index = 0, objects:size() - 1 do
                local candidate = objects:get(index)
                local other = candidate:hasModData() and Collectors.machine(candidate)
                if other and other.kind == state.kind then return false end
            end
        end
    end
    registry[id] = {x = square:getX(), y = square:getY(), z = square:getZ()}
    return true
end

local function sampleAnimal(state, animal, zoneId, now, calendar, opening)
    if animal:isDead() or animal:isWild() or animal:isOnHook() or animal:getVehicle() then return end
    local kind = state.kind
    local key = Collectors.key .. kind
    local modData = animal:getModData()
    local previous = modData[key]
    local continuing = type(previous) == "table" and previous.zone == zoneId
        and type(previous.hour) == "number" and previous.hour <= now and previous.hour >= state.placed
    local item, rate, season = production(animal, kind)
    local phase = season and seasonalClock(calendar, season)
    if opening and continuing and type(previous.rate) == "number" and previous.rate > 0
        and type(previous.item) == "string" then
        local elapsed = 0
        local effectiveRate = previous.rate
        if item == previous.item and season == previous.season then
            if not season then
                elapsed = now - previous.hour
            elseif type(previous.phase) == "number" then
                elapsed = phase - previous.phase
            end
            effectiveRate = math.min(rate, previous.rate)
        elseif kind == "milk" and not item then
            local hoursSinceMilking = animal:getData():getLastTimeMilkedInHour() * 24
            local dryHours = hoursSinceMilking - 21 * 24
            if dryHours >= 0 then elapsed = now - dryHours - previous.hour end
        end
        if elapsed > 0 and effectiveRate > 0 then
            local product = previous.item
            state.stock[product] = (state.stock[product] or 0) + elapsed * effectiveRate * efficiency
        end
    end
    if item and rate > 0 then
        modData[key] = {zone = zoneId, hour = now, item = item, rate = rate, season = season, phase = phase}
    elseif continuing then
        modData[key] = nil
    end
end

local function sample(state, zone, now, opening)
    local zoneId = zone:getId()
    local animals = zone:getAnimalsInZone():iterator()
    local calendar = state.kind == "eggs" and getGameTime():getCalender()
    local seen = calendar and {}
    while animals:hasNext() do
        local animal = animals:next()
        if animal:getDZone() == zone then
            if seen then seen[animal] = true end
            sampleAnimal(state, animal, zoneId, now, calendar, opening)
        end
    end
    if not seen then return end
    local hutches = zone:getHutchs()
    if hutches:isEmpty() then return end
    local inside = ArrayList.new()
    for index = 0, hutches:size() - 1 do
        local hutch = hutches:get(index)
        local square = hutch:getSquare()
        if square and Collectors.zoneAt(square) == zone then
            inside:addAll(hutch:getAnimalInside():values())
        end
    end
    for index = 0, inside:size() - 1 do
        local animal = inside:get(index)
        if not seen[animal] then
            seen[animal] = true
            sampleAnimal(state, animal, zoneId, now, calendar, opening)
        end
    end
end

local function create(params, kind)
    local object = params.thumpable
    local square = object:getSquare()
    local state = {
        kind = kind,
        placed = getGameTime():getWorldAgeHours(),
        stock = {},
    }
    object:getModData()[Collectors.key] = state
    local zone = Collectors.zoneAt(square)
    if zone and getRegistration(object, state, zone) then
        state.zone = zone:getId()
        sample(state, zone, state.placed, false)
    end
end

CjsAnimalCollectorBuild = {}
function CjsAnimalCollectorBuild.milk(params) create(params, "milk") end
function CjsAnimalCollectorBuild.eggs(params) create(params, "eggs") end
function CjsAnimalCollectorBuild.wool(params) create(params, "wool") end

local function takeMilk(inventory, milkType, quantity)
    if quantity < 0.01 then return 0 end
    local item = inventory:getFirstAvailableFluidContainer(milkType)
    if not item then return 0 end
    local fluid = item:getFluidContainer()
    local before = fluid:getAmount()
    local amount = math.min(quantity, fluid:getCapacity() - before)
    if amount <= 0 then return 0 end
    fluid:addFluid(milkType, amount)
    return math.min(quantity, math.max(0, fluid:getAmount() - before))
end

local function takeItems(player, inventory, itemType, count)
    local taken = 0
    while taken < count do
        local item = instanceItem(itemType)
        if not item or not inventory:hasRoomFor(player, item) or not inventory:AddItem(item) then break end
        taken = taken + 1
    end
    return taken
end

function Collectors.open(player, object)
    local state = Collectors.machine(object)
    if not state then return end
    local zone = Collectors.zoneAt(object:getSquare())
    if not zone then
        player:Say(getText("ContextMenu_CjsAnimalCollectors_NoZone"))
        return
    end
    local now = getGameTime():getWorldAgeHours()
    if type(state.stock) ~= "table" or type(state.placed) ~= "number" or state.placed > now then
        print("[CJS Animal Collectors] Invalid saved stock or placement time at " .. tostring(object:getSquare()))
        return
    end
    for item, quantity in pairs(state.stock) do
        if type(item) ~= "string" or type(quantity) ~= "number" or quantity ~= quantity or quantity < 0
            or quantity == math.huge then
            print("[CJS Animal Collectors] Invalid saved quantity for " .. tostring(item) .. ": " .. tostring(quantity))
            return
        end
    end
    if not getRegistration(object, state, zone) then
        player:Say(getText("ContextMenu_CjsAnimalCollectors_Occupied"))
        return
    end
    if state.zone == zone:getId() then
        sample(state, zone, now, true)
    else
        state.zone = zone:getId()
        state.placed = now
        sample(state, zone, now, false)
    end

    local inventory = player:getInventory()
    local taken = 0
    local ready = false
    local milk = state.kind == "milk"
    for item, quantity in pairs(state.stock) do
        local amount = 0
        if milk then
            ready = ready or quantity >= 0.01
            amount = takeMilk(inventory, item, quantity)
        else
            local whole = math.floor(quantity + 1e-9)
            ready = ready or whole >= 1
            amount = takeItems(player, inventory, item, math.min(whole, solidBatchSize - taken))
        end
        state.stock[item] = math.max(0, quantity - amount)
        taken = taken + amount
    end

    if taken > 0 then
        if milk then
            player:Say(getText("ContextMenu_CjsAnimalCollectors_TookMilk", string.format("%.2f", taken)))
        else
            player:Say(getText("ContextMenu_CjsAnimalCollectors_TookItems", taken))
        end
    elseif ready then
        player:Say(getText(milk and "ContextMenu_CjsAnimalCollectors_NeedVessel"
            or "ContextMenu_CjsAnimalCollectors_NeedSpace"))
    else
        player:Say(getText("ContextMenu_CjsAnimalCollectors_Empty"))
    end
end
