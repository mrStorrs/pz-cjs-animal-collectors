require "TimedActions/ISBaseTimedAction"
require "CjsAnimalCollectorsProduction"

local Collectors = require "CjsAnimalCollectors"
local FreezerPanel = require "CjsAnimalCollectorsFreezerPanel"
local OpenCollector = ISBaseTimedAction:derive("CjsOpenAnimalCollector")

function OpenCollector:isValid()
    return Collectors.canReach(self.character, self.machine)
end

function OpenCollector:perform()
    local state = Collectors.machine(self.machine)
    if state and state.kind == "carcass" then
        ISBaseTimedAction.perform(self)
        FreezerPanel.open(self.character, self.machine)
        return
    end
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
