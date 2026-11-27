local Collectors = require "CjsAnimalCollectors"
local Carcasses = require "CjsAnimalCollectorsCarcasses"

local baseEfficiency = 0.5
local featherBaseEfficiency = 0.75
local tankCapacity = 40
local solidBatchSize = 32
local monthLengths = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}

local function production(animal, kind)
    local data = animal:getData()
    if kind == "feathers" then
        return animal:getFeatherItem(), 0.01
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

local function sampleAnimal(state, animal, zoneId, now, calendar, efficiency, kind)
    local key = Collectors.key .. kind
    local modData = animal:getModData()
    local previous = modData[key]
    local continuing = type(previous) == "table" and previous.zone == zoneId
        and type(previous.hour) == "number" and previous.hour <= now and previous.hour >= state.placed
    local item, rate, season = production(animal, kind)
    local phase = season and seasonalClock(calendar, season)
    if efficiency > 0 and continuing and type(previous.rate) == "number" and previous.rate > 0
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

local function eligible(animal)
    return not animal:isDead() and not animal:isWild() and not animal:isOnHook() and not animal:getVehicle()
end

local function sample(state, zone, now, efficiency)
    local zoneId = zone:getId()
    local animals = zone:getAnimalsInZone():iterator()
    local kind = state.kind
    local featherEfficiency = efficiency > 0 and efficiency + (featherBaseEfficiency - baseEfficiency) or 0
    local needsHutches = kind == "eggs"
    local calendar = kind == "eggs" and getGameTime():getCalender()
    local seen = needsHutches and {}

    local function sampleOne(animal)
        if kind == "byproducts" then
            sampleAnimal(state, animal, zoneId, now, nil, featherEfficiency, "feathers")
        else
            sampleAnimal(state, animal, zoneId, now, calendar, efficiency, kind)
        end
    end

    while animals:hasNext() do
        local animal = animals:next()
        if animal:getDZone() == zone and eligible(animal) then
            if seen then seen[animal] = true end
            sampleOne(animal)
        end
    end
    if needsHutches then
        local hutches = zone:getHutchs()
        if not hutches:isEmpty() then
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
                if not seen[animal] and eligible(animal) then
                    seen[animal] = true
                    sampleOne(animal)
                end
            end
        end
    end
end

local function milkTank(object)
    local tank = object:getFluidContainer()
    if not tank then
        -- Collectors already in a save predate the scripted fluid component.
        tank = ComponentType.FluidContainer:CreateComponent()
        tank:setCapacity(tankCapacity)
        tank:setContainerName("MilkTank")
        tank:setInputLocked(true)
        GameEntityFactory.AddComponent(object, true, tank)
    end
    return tank
end

local milkRegistry = "CjsAnimalCollectorsMilk"
local manureRegistry = "CjsAnimalCollectorsManure"

local function milkCollector(object, zone)
    local square = object:getSquare()
    local zones = ModData.getOrCreate(milkRegistry)
    local id = zone:getId()
    local record = zones[id]
    if type(record) ~= "table" or record.x ~= square:getX()
        or record.y ~= square:getY() or record.z ~= square:getZ() then
        record = {x = square:getX(), y = square:getY(), z = square:getZ(), milk = {}, total = 0}
        zones[id] = record
    end
    return record
end

local function removeCollectorRecord(object, state, registry)
    local zones = ModData.get(registry)
    local square = object:getSquare()
    local record = zones and zones[state.zone]
    if square and type(record) == "table" and record.x == square:getX()
        and record.y == square:getY() and record.z == square:getZ() then
        zones[state.zone] = nil
    end
end

local function manureCollector(object, zone)
    local square = object:getSquare()
    local zones = ModData.getOrCreate(manureRegistry)
    local id = zone:getId()
    local record = zones[id]
    if type(record) ~= "table" or record.x ~= square:getX()
        or record.y ~= square:getY() or record.z ~= square:getZ() then
        record = {x = square:getX(), y = square:getY(), z = square:getZ(), drops = {}}
        zones[id] = record
    end
    return record
end

local function collectManure(object, state, zone, efficiency)
    local record = manureCollector(object, zone)
    if type(record.drops) ~= "table" then
        print("[CJS Animal Collectors] Invalid saved manure record for zone " .. tostring(zone:getId()))
        return
    end
    for item, count in pairs(record.drops) do
        if type(item) ~= "string" or type(count) ~= "number" or count ~= count
            or count < 0 or count == math.huge then
            print("[CJS Animal Collectors] Invalid saved manure quantity for zone " .. tostring(zone:getId()))
            return
        end
    end
    for item, count in pairs(record.drops) do
        state.stock[item] = (state.stock[item] or 0) + count * efficiency
    end
    record.drops = {}
end

local function create(params, kind)
    local object = params.thumpable
    local square = object:getSquare()
    if kind == "carcass" then
        object:setIsContainer(true)
        local freezer = object:getContainer()
        freezer:setType("freezer")
        freezer:setCapacity(100)
    elseif kind == "milk" then
        milkTank(object)
    end
    local state = {
        kind = kind,
        placed = getGameTime():getWorldAgeHours(),
        stock = {},
    }
    object:getModData()[Collectors.key] = state
    local zone = Collectors.zoneAt(square)
    if zone and getRegistration(object, state, zone) then
        state.zone = zone:getId()
        if kind == "milk" then
            milkCollector(object, zone)
        elseif kind ~= "carcass" then
            if kind == "byproducts" then manureCollector(object, zone) end
            sample(state, zone, state.placed, 0)
        end
    end
end

CjsAnimalCollectorBuild = {}
function CjsAnimalCollectorBuild.milk(params) create(params, "milk") end
function CjsAnimalCollectorBuild.eggs(params) create(params, "eggs") end
function CjsAnimalCollectorBuild.wool(params) create(params, "wool") end
function CjsAnimalCollectorBuild.byproducts(params) create(params, "byproducts") end
function CjsAnimalCollectorBuild.carcass(params) create(params, "carcass") end

local function storeMilk(player, object, state)
    local tank = milkTank(object)
    tank:setInputLocked(false)
    for milkType, quantity in pairs(state.stock) do
        if quantity > 0 and not tank:isFull() then
            tank:addFluid(milkType, quantity)
        end
    end
    tank:setInputLocked(true)
    state.stock = {}
    player:Say(getText("ContextMenu_CjsAnimalCollectors_MilkTank",
        string.format("%.2f", tank:getAmount()), tank:getCapacity()))
    return tank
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
    local efficiency = baseEfficiency + player:getPerkLevel(Perks.Husbandry) * 0.02
    if state.kind == "milk" then
        if state.zone ~= zone:getId() then removeCollectorRecord(object, state, milkRegistry) end
        state.zone = zone:getId()
        if CjsAnimalCollectorsBridge and CjsAnimalCollectorsBridge.available() then
            local record = milkCollector(object, zone)
            if type(record.milk) ~= "table" or type(record.total) ~= "number"
                or record.total ~= record.total or record.total < 0 or record.total == math.huge then
                print("[CJS Animal Collectors] Invalid saved milk record for zone " .. tostring(state.zone))
                return milkTank(object)
            end
            for milkType, quantity in pairs(record.milk) do
                if type(milkType) ~= "string" or type(quantity) ~= "number"
                    or quantity ~= quantity or quantity < 0 or quantity == math.huge then
                    print("[CJS Animal Collectors] Invalid saved milk quantity for zone " .. tostring(state.zone))
                    return milkTank(object)
                end
            end
            local animals = zone:getAnimalsInZone():iterator()
            while animals:hasNext() do
                CjsAnimalCollectorsBridge.collectMilk(animals:next())
            end
            for milkType, quantity in pairs(record.milk) do
                state.stock[milkType] = (state.stock[milkType] or 0) + quantity * efficiency
            end
            record.milk = {}
            record.total = 0
        else
            player:Say(getText("ContextMenu_CjsAnimalCollectors_MilkingUnavailable"))
            return milkTank(object)
        end
        return storeMilk(player, object, state)
    end
    if state.kind == "carcass" then
        if state.zone ~= zone:getId() then Carcasses.remove(object, state) end
        state.zone = zone:getId()
        Carcasses.accrue(Carcasses.policy(zone, object), state.stock, efficiency, now)
        local added = Carcasses.store(player, object, state.stock)
        if added > 0 then
            player:Say(getText("ContextMenu_CjsAnimalCollectors_CarcassesStored", added))
        else
            player:Say(getText("ContextMenu_CjsAnimalCollectors_FreezerWaiting"))
        end
        return
    end

    local sameZone = state.zone == zone:getId()
    if state.kind == "byproducts" then
        if not sameZone then removeCollectorRecord(object, state, manureRegistry) end
        collectManure(object, state, zone, efficiency)
    end
    if sameZone then
        sample(state, zone, now, efficiency)
    else
        state.zone = zone:getId()
        state.placed = now
        sample(state, zone, now, 0)
    end

    local inventory = player:getInventory()
    local taken = 0
    local ready = false
    for item, quantity in pairs(state.stock) do
        local whole = math.floor(quantity + 1e-9)
        ready = ready or whole >= 1
        local amount = takeItems(player, inventory, item, math.min(whole, solidBatchSize - taken))
        state.stock[item] = math.max(0, quantity - amount)
        taken = taken + amount
    end

    if taken > 0 then
        player:Say(getText("ContextMenu_CjsAnimalCollectors_TookItems", taken))
    elseif ready then
        player:Say(getText("ContextMenu_CjsAnimalCollectors_NeedSpace"))
    else
        player:Say(getText("ContextMenu_CjsAnimalCollectors_Empty"))
    end
end


function Collectors.isButchering(object)
    local square = object:getSquare()
    local zone = square and Collectors.zoneAt(square)
    local policy = zone and Carcasses.policy(zone, object)
    return policy and policy.enabled == true
end

function Collectors.setButchering(player, object, enabled)
    if not CjsAnimalCollectorsBridge or not CjsAnimalCollectorsBridge.available() then return false end
    local state = Collectors.machine(object)
    if not state or state.kind ~= "carcass" then return false end
    local zone = Collectors.zoneAt(object:getSquare())
    if not zone then
        player:Say(getText("ContextMenu_CjsAnimalCollectors_NoZone"))
        return false
    end
    if not getRegistration(object, state, zone) then
        player:Say(getText("ContextMenu_CjsAnimalCollectors_Occupied"))
        return false
    end
    if state.zone ~= zone:getId() then Carcasses.remove(object, state) end
    state.zone = zone:getId()
    Carcasses.setEnabled(zone, object, enabled)
    return true
end

function Collectors.canReach(player, object)
    local square = object:getSquare()
    local playerSquare = player:getSquare()
    return square and playerSquare and object:getObjectIndex() >= 0 and not player:getVehicle()
        and square:getZ() == playerSquare:getZ() and playerSquare:DistToProper(square) < 2
        and playerSquare:canReachTo(square)
end

if Events then
    Events.OnObjectAboutToBeRemoved.Add(function(object)
        if not instanceof(object, "IsoThumpable") or not object:hasModData() then return end
        local state = Collectors.machine(object)
        if not state then return end
        if state.kind == "carcass" then
            Carcasses.remove(object, state)
        elseif state.kind == "milk" then
            removeCollectorRecord(object, state, milkRegistry)
        elseif state.kind == "byproducts" then
            removeCollectorRecord(object, state, manureRegistry)
        end
    end)
end
