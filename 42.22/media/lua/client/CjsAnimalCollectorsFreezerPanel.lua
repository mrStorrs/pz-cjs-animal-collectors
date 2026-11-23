require "ISUI/ISPanel"
require "ISUI/ISButton"
require "ISUI/ISLabel"
require "neatui_framework/ui/ni_squarebutton"
require "neatui_framework/neattool/neattool_truncatetext"

local Collectors = require "CjsAnimalCollectors"
local Panel = ISPanel:derive("CjsAnimalFreezerPanel")
local active
local prefix = "ContextMenu_CjsAnimalCollectors_"
local padding = 16

function Panel:close()
    self:removeFromUIManager()
    self:setVisible(false)
    if active == self then active = nil end
end

function Panel:refresh()
    local enabled = Collectors.isButchering(self.machine)
    local available = CjsAnimalCollectorsBridge and CjsAnimalCollectorsBridge.available()
    local key = not available and "BridgeUnavailable" or (enabled and "ButcheringOn" or "ButcheringOff")
    self.status:setName(NeatTool.truncateText(getText(prefix .. key), self.width - 76, UIFont.Small))
    self.toggle:setEnable(available == true)
    self.toggle:setActive(available == true and enabled == true)
    local container = self.machine:getContainer()
    self.contents:setName(getText(prefix .. "FreezerItems", container:getItems():size()))
end

function Panel:toggleMode()
    if not Collectors.canReach(self.player, self.machine) then self:close() return end
    Collectors.setButchering(self.player, self.machine, not Collectors.isButchering(self.machine))
    self:refresh()
end

function Panel:restock()
    if not Collectors.canReach(self.player, self.machine) then self:close() return end
    Collectors.open(self.player, self.machine)
    self:refresh()
end

function Panel:createChildren()
    local title = ISLabel:new(padding, 12, 24, getText(prefix .. "FreezerTitle"), 1, 0.88, 0.62, 1, UIFont.Medium, true)
    self:addChild(title)

    self.toggle = NI_SquareButton:new(padding, 46, 32, getTexture("Item_HuntingKnife"), self, Panel.toggleMode)
    self.toggle:initialise()
    self.toggle:setTooltip(getText(prefix .. "ToggleButchering"))
    self:addChild(self.toggle)
    self.status = ISLabel:new(60, 49, 24, "", 0.92, 0.92, 0.92, 1, UIFont.Small, true)
    self:addChild(self.status)

    self.contents = ISLabel:new(padding, 86, 24, "", 0.92, 0.92, 0.92, 1, UIFont.Small, true)
    self:addChild(self.contents)

    local restock = ISButton:new(padding, 123, 226, 30, getText(prefix .. "Restock"), self, Panel.restock)
    restock:initialise()
    self:addChild(restock)

    local close = ISButton:new(270, 123, self.width - 270 - padding, 30, getText("UI_Close"), self, Panel.close)
    close:initialise()
    self:addChild(close)
    self:refresh()
end

function Panel.open(player, machine)
    if active then active:close() end
    local width, height = 388, 168
    local index = player:getPlayerNum()
    local x = getPlayerScreenLeft(index) + math.floor((getPlayerScreenWidth(index) - width) / 2)
    local y = getPlayerScreenTop(index) + math.floor((getPlayerScreenHeight(index) - height) / 2)
    local panel = ISPanel.new(Panel, x, y, width, height)
    panel.player = player
    panel.machine = machine
    panel.moveWithMouse = true
    panel.backgroundColor = {r = 0.075, g = 0.075, b = 0.085, a = 0.97}
    panel.borderColor = {r = 0.47, g = 0.37, b = 0.25, a = 1}
    panel:initialise()
    panel:addToUIManager()
    panel:setVisible(true)
    active = panel
end

return Panel
