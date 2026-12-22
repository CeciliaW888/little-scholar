--[[--
Little Scholar: offline English, maths and thinking practice for kids.
--]]--

local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local _ = require("gettext")

local LittleScholar = WidgetContainer:extend{
    name = "littlescholar",
    is_doc_only = false,
}

-- KOReader re-creates plugins whenever a book opens or closes; the app must
-- only pop up by itself once, when the Library icon started KOReader.
local launched = false

function LittleScholar:init()
    self.ui.menu:registerToMainMenu(self)
    local from_launcher = os.getenv("LITTLESCHOLAR_AUTOSTART") == "1"
    if from_launcher and not launched then
        launched = true
        UIManager:scheduleIn(1, function() self:open(true) end)
    end
end

function LittleScholar:addToMainMenu(menu_items)
    menu_items.littlescholar = {
        text = _("Little Scholar"),
        sorting_hint = "more_tools",
        callback = function() self:open(false) end,
    }
end

function LittleScholar:open(from_launcher)
    local App = require("lib.app")
    math.randomseed(os.time())
    UIManager:show(App:new{ path = self.path, from_launcher = from_launcher })
end

return LittleScholar
