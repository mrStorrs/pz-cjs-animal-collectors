local Carcasses = {}
local storeKey = "CjsAnimalCollectorsBirths"

local function sameMachine(policy, object)
    local square = object:getSquare()
    return square and policy.x == square:getX() and policy.y == square:getY() and policy.z == square:getZ()
end

function Carcasses.policy(zone, object)
    local zones = ModData.get(storeKey)
    local policy = zones and zones[zone:getId()]
    if type(policy) == "table" and sameMachine(policy, object) then return policy end
end

function Carcasses.setEnabled(zone, object, enabled)
    local policy = Carcasses.policy(zone, object)
    if not policy and enabled then
        local square = object:getSquare()
        policy = {x = square:getX(), y = square:getY(), z = square:getZ()}
        ModData.getOrCreate(storeKey)[zone:getId()] = policy
    end
    if policy then policy.enabled = enabled end
end

local function positiveCount(value)
    return type(value) == "number" and value > 0 and value < math.huge
end

local function validCredit(value)
    return value == nil or value == 0 or positiveCount(value)
end

function Carcasses.accrue(policy, stock, efficiency, now)
    if not policy then return end
    if type(policy.births) == "table" and CjsAnimalCollectorsBridge then
        local unresolved
        for product, count in pairs(policy.births) do
            local animalType, breed
            if type(product) == "string" then animalType, breed = string.match(product, "^([^:]+):([^:]+)$") end
            if not animalType or not positiveCount(count)
                or not CjsAnimalCollectorsBridge.migrateBirths(policy, animalType, breed, count) then
                unresolved = unresolved or {}
                unresolved[product] = count
            end
        end
        policy.births = unresolved
    end
    if type(policy.growing) ~= "table" then return end
    local matured
    for readyHour, batch in pairs(policy.growing) do
        if type(readyHour) == "number" and readyHour <= now and type(batch) == "table" then
            local unresolved
            for product, count in pairs(batch) do
                if type(product) == "string" and positiveCount(count) and validCredit(stock[product]) then
                    stock[product] = (stock[product] or 0) + count * efficiency
                else
                    unresolved = unresolved or {}
                    unresolved[product] = count
                end
            end
            matured = matured or {}
            matured[readyHour] = unresolved or false
        end
    end
    if matured then
        for readyHour, unresolved in pairs(matured) do policy.growing[readyHour] = unresolved or nil end
    end
end

function Carcasses.store(player, object, stock)
    if not CjsAnimalCollectorsBridge then return 0 end
    local freezer = object:getContainer()
    local taken = 0
    local slots = 32 - freezer:getItems():size()
    if slots <= 0 then return 0 end
    local attempts = math.min(8, slots)
    local square = object:getSquare()
    for output, quantity in pairs(stock) do
        if attempts == 0 or freezer:getAvailableWeightCapacity() <= 0 then break end
        local animalType, breed
        if type(output) == "string" then animalType, breed = string.match(output, "^([^:]+):([^:]+)$") end
        local whole = positiveCount(quantity) and math.min(math.floor(quantity + 1e-9), attempts) or 0
        for _ = 1, animalType and whole or 0 do
            attempts = attempts - 1
            local corpse = CjsAnimalCollectorsBridge.adultCarcass(getCell(), square:getX(), square:getY(), square:getZ(), animalType, breed)
            if not corpse then break end
            -- Full-grown livestock can exceed the freezer's weight limit by itself.
            if slots - taken < 32 and not freezer:hasRoomFor(player, corpse) then break end
            if not freezer:AddItem(corpse) then break end
            stock[output] = math.max(0, stock[output] - 1)
            taken = taken + 1
            if freezer:getAvailableWeightCapacity() <= 0 then break end
        end
    end
    return taken
end

function Carcasses.remove(object, machineState)
    local zones = ModData.get(storeKey)
    local policy = zones and zones[machineState.zone]
    if type(policy) == "table" and sameMachine(policy, object) then
        zones[machineState.zone] = nil
    end
end

return Carcasses
