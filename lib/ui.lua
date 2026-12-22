--[[--
Small building blocks for Little Scholar's screens, sized for e-ink.
--]]--

local Blitbuffer = require("ffi/blitbuffer")
local Button = require("ui/widget/button")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local ImageWidget = require("ui/widget/imagewidget")
local InputContainer = require("ui/widget/container/inputcontainer")
local ProgressWidget = require("ui/widget/progresswidget")
local Size = require("ui/size")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")

local Screen = Device.screen
local UI = {}

UI.GREY = Blitbuffer.COLOR_DARK_GRAY
UI.LIGHT = Blitbuffer.COLOR_LIGHT_GRAY
UI.WHITE = Blitbuffer.COLOR_WHITE
UI.GAP = Size.span.vertical_default
UI.HGAP = Size.span.horizontal_default

function UI.px(n) return Screen:scaleBySize(n) end
function UI.margin() return Size.padding.large end
function UI.page_width() return Screen:getWidth() - 2 * UI.margin() end

local function face(size) return Font:getFace("cfont", size or 20) end

function UI.text(text, o)
    o = o or {}
    return TextWidget:new{
        text = text, face = face(o.size), bold = o.bold, fgcolor = o.color,
        max_width = o.max_width,
    }
end

function UI.para(text, width, o)
    o = o or {}
    return TextBoxWidget:new{
        text = text, face = face(o.size), width = width, bold = o.bold,
        fgcolor = o.color, alignment = o.align or "left", line_height = o.line_height or 0.3,
    }
end

function UI.button(text, width, callback, o)
    o = o or {}
    return Button:new{
        text = text, width = width, callback = callback,
        height = math.max(Size.item.height_large, UI.px(o.height or 56)),
        text_font_face = "cfont", text_font_size = o.size or 22, text_font_bold = o.bold ~= false,
        align = o.align or "center", background = o.background, enabled = o.enabled ~= false,
        bordersize = o.border or Size.border.button, radius = Size.radius.button,
        padding = Size.padding.default, avoid_text_truncation = true,
    }
end

--- Lay widgets side by side, splitting `width` evenly with gaps.
function UI.row(width, items)
    local n = #items
    local each = math.floor((width - (n - 1) * UI.HGAP) / n)
    local group = HorizontalGroup:new{ align = "center" }
    for i, make in ipairs(items) do
        if i > 1 then table.insert(group, HorizontalSpan:new{ width = UI.HGAP }) end
        table.insert(group, make(each))
    end
    return group
end

function UI.space(h) return VerticalSpan:new{ width = h or UI.GAP } end

function UI.box(child, width, o)
    o = o or {}
    local pad = o.padding or Size.padding.large
    local border = o.border or Size.border.thin
    return FrameContainer:new{
        width = width, padding = pad, bordersize = border, radius = Size.radius.window,
        background = o.background,
        CenterContainer:new{ dimen = Geom:new{ w = width - 2 * pad - 2 * border, h = child:getSize().h }, child },
    }
end

function UI.center(child, width, height)
    return CenterContainer:new{ dimen = Geom:new{ w = width, h = height or child:getSize().h }, child }
end

function UI.column(...)
    local group = VerticalGroup:new{ align = "center" }
    for _, w in ipairs({ ... }) do table.insert(group, w) end
    return group
end

function UI.bar(fraction, width)
    return ProgressWidget:new{
        width = width, height = UI.px(14), percentage = math.max(0, math.min(1, fraction)),
        margin_h = 0, margin_v = 0, radius = UI.px(4),
    }
end

function UI.image(path, size)
    return ImageWidget:new{ file = path, width = size, height = size, scale_factor = 0, alpha = true }
end

function UI.banner(path, width, height)
    return ImageWidget:new{ file = path, width = width, height = height, scale_factor = 0, alpha = true }
end

-- Any widget that runs `callback` when tapped.
local Tappable = InputContainer:extend{ callback = nil }

function Tappable:init()
    self.ges_events = {
        TapIt = { GestureRange:new{ ges = "tap", range = function() return self.dimen end } },
    }
end

function Tappable:onTapIt()
    if self.callback then self.callback() end
    return true
end

function UI.tappable(child, callback)
    return Tappable:new{ callback = callback, child }
end

return UI
