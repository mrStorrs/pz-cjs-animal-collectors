local Carcasses = {}

local function breeder(animal)
    return not animal:isBaby() and not animal:isGeriatric() and animal:getHealth() >= 0.5
        and animal:getData():getDaysSurvived() >= animal:getMinAgeForBaby()
end

local function breedingRate(animal, definition)
    local eggs = animal:getEggsPerDay()
    if eggs > 0 then
        local delay = definition.timeToHatch or 0
        if delay <= 0 then return 0, 0, 0 end
        if animal:getData():haveLayingEggPeriod() and definition.maxClutchSize then
            local gene = animal:getUsedGene("eggClutch")
            local clutch = math.floor(definition.maxClutchSize * (gene and gene:getCurrentValue() or 1))
            return math.min(clutch, eggs * 31) / (365 * 24), delay, 1
        end
        return eggs / 24, delay, 1
    end

    local data = animal:getData()
    local adef = animal:getAdef()
    local delay = data:getPregnantPeriod() * 24
    local cycle = delay + data:getTimeBeforeNextPregnancy() * 24
    local litter = (adef:getMinBaby() + adef:getMaxBaby()) / 2
    local startMonth, endMonth = definition.matingPeriodStart, definition.matingPeriodEnd
    if SandboxVars.AnimalMatingSeason and startMonth and endMonth and startMonth > 0 and endMonth > 0 then
        local activeMonths = (endMonth - startMonth) % 12
        -- Pregnancies continue outside mating season. The off-season adds waiting, not slower gestation.
        if activeMonths > 0 then
            cycle = math.max(cycle, 365 * 24 / math.max(1, activeMonths * (365 / 12) * 24 / cycle))
        end
    end
    return litter / cycle, delay, litter
end

function Carcasses.sample(state, animals, now, efficiency)
    local definitions = AnimalDefinitions.animals
    local mates = {}
    for _, animal in ipairs(animals) do
        local definition = definitions[animal:getAnimalType()]
        if definition and definition.mate and not animal:isFemale() and breeder(animal) then
            mates[definition.mate] = true
        end
    end
    local key = "CjsAnimalCollectorsCarcass"
    for _, animal in ipairs(animals) do
        local animalType = animal:getAnimalType()
        local definition = definitions[animalType]
        local modData = animal:getModData()
        if definition and definition.babyType and mates[animalType] and animal:isFemale() and breeder(animal) then
            local rate, gestation, firstLitter = breedingRate(animal, definition)
            local output = definition.babyType .. ":" .. animal:getBreed():getName()
            local previous = modData[key]
            if type(previous) ~= "table" or previous.zone ~= state.zone or previous.output ~= output
                or type(previous.hour) ~= "number" or type(previous.ready) ~= "number"
                or previous.hour ~= state.lastCarcassSample or previous.hour < state.placed or previous.hour > now then
                modData[key] = {zone = state.zone, output = output, hour = now, ready = now + gestation}
            else
                if now >= previous.ready and rate > 0 then
                    local elapsed = now - math.max(previous.hour, previous.ready)
                    local first = previous.hour < previous.ready and firstLitter or 0
                    local quantity = (first + elapsed * rate) * efficiency
                    if quantity > 0 then
                        state.stock[output] = (state.stock[output] or 0) + quantity
                    end
                end
                previous.hour = now
            end
        elseif modData[key] then
            modData[key] = nil
        end
    end
    state.lastCarcassSample = now
end

function Carcasses.store(player, object, stock)
    local freezer = object:getContainer()
    local taken = 0
    local slots = 32 - freezer:getItems():size()
    if slots <= 0 then return 0 end
    local attempts = math.min(8, slots)
    local square = object:getSquare()
    for output, quantity in pairs(stock) do
        if attempts == 0 or freezer:getAvailableWeightCapacity() <= 0 then break end
        local animalType, breed = string.match(output, "^([^:]+):([^:]+)$")
        local whole = math.min(math.floor(quantity + 1e-9), attempts)
        for _ = 1, animalType and whole or 0 do
            attempts = attempts - 1
            local offspring = IsoAnimal.new(getCell(), square:getX(), square:getY(), square:getZ(), animalType, breed, false)
            if not offspring or not offspring:getData() then break end
            offspring:setHealth(0)
            local corpse = IsoDeadBody.new(offspring, true, false):getItem()
            if not corpse or not freezer:hasRoomFor(player, corpse) then break end
            if not freezer:AddItem(corpse) then break end
            stock[output] = math.max(0, stock[output] - 1)
            taken = taken + 1
        end
    end
    return taken
end

return Carcasses
