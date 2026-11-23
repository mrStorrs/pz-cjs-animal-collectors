require "TimedActions/ISBaseTimedAction"
require "CjsAnimalCollectorsProduction"

local Collectors = require "CjsAnimalCollectors"
local OpenCollector = ISBaseTimedAction:derive("CjsOpenAnimalCollector")

function OpenCollector:isValid()
    local square = self.machine:getSquare()
    local playerSquare = self.character:getSquare()
    return square and playerSquare and self.machine:getObjectIndex() >= 0 and not self.character:getVehicle()
        and square:getZ() == playerSquare:getZ() and playerSquare:DistToProper(square) < 2
        and playerSquare:canReachTo(square)
end

function OpenCollector:perform()
    local tank = Collectors.open(self.character, self.machine)
    ISBaseTimedAction.perform(self)
    if tank then ISFluidContainerMenu.transferFluids(self.character, tank) end
end

function OpenCollector:new(player, machine)
    local action = ISBaseTimedAction.new(self, player)
    action.machine = machine
    action.maxTime = 1
    return action
end

local function open(player, machine)
    local square = machine:getSquare()
    if square and luautils.walkAdj(player, square) then
        ISTimedActionQueue.add(OpenCollector:new(player, machine))
    end
end

local function fillMenu(playerIndex, context, objects, test)
    if isClient() then return end
    for _, object in ipairs(objects) do
        if instanceof(object, "IsoThumpable") and object:hasModData() then
            local state = Collectors.machine(object)
            if state then
                if test then return ISWorldObjectContextMenu.setTest() end
                context:addOption(getText(Collectors.names[state.kind]), getSpecificPlayer(playerIndex), open, object)
                return
            end
        end
    end
end

Events.OnFillWorldObjectContextMenu.Add(fillMenu)
