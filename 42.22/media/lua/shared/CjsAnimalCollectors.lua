local Collectors = {}

Collectors.key = "CjsAnimalCollectors"
Collectors.names = {
    milk = "ContextMenu_CjsAnimalCollectors_Milk",
    eggs = "ContextMenu_CjsAnimalCollectors_Eggs",
    wool = "ContextMenu_CjsAnimalCollectors_Wool",
    byproducts = "ContextMenu_CjsAnimalCollectors_Byproducts",
    carcass = "ContextMenu_CjsAnimalCollectors_Carcass",
}

function Collectors.zoneAt(square)
    return DesignationZoneAnimal.getZone(square:getX(), square:getY(), square:getZ())
end

function Collectors.machine(object)
    local state = object:getModData()[Collectors.key]
    if type(state) == "table" and Collectors.names[state.kind] then
        return state
    end
end

return Collectors
