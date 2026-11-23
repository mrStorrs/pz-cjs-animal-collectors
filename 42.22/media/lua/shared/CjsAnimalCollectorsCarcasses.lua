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
        policy = {x = square:getX(), y = square:getY(), z = square:getZ(), births = {}}
        ModData.getOrCreate(storeKey)[zone:getId()] = policy
    end
    if policy then policy.enabled = enabled end
end

function Carcasses.accrue(policy, stock, efficiency)
    if not policy or type(policy.births) ~= "table" then return end
    for product, count in pairs(policy.births) do
        if type(product) == "string" and type(count) == "number" and count > 0 and count < math.huge then
            stock[product] = (stock[product] or 0) + count * efficiency
        end
    end
    policy.births = {}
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

function Carcasses.remove(object, machineState)
    local zones = ModData.get(storeKey)
    local policy = zones and zones[machineState.zone]
    if type(policy) == "table" and sameMachine(policy, object) then
        zones[machineState.zone] = nil
    end
end

return Carcasses
