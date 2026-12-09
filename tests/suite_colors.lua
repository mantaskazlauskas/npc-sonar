-- Picked colours: the NPC effect colour (Effects.lua), each object kind's own
-- on/off, effect and colour (Objects.lua), the 1.8.0 settings they replace, and
-- the colour swatch on both colour picker APIs (Style.lua).
local ns = ...
NpcSonarDB = {
    npcColor = "not a colour",                   -- reset to the default at load
    objectEffect = "arrow", objectColors = false, -- what 1.8.0 saved
    objectHerbColor = "112233",                   -- a kind's own colour wins
}
Fire("ADDON_LOADED", "NpcSonar")
Fire("PLAYER_LOGIN")

check("a bad saved colour is reset", ns.db.npcColor == ns.PING_HEX)
check("the old shared effect goes to every kind",
    ns.db.objectOreEffect == "arrow" and ns.db.objectQuestEffect == "arrow")
check("colours off became sonar blue for every kind", ns.db.objectOreColor == ns.PING_HEX)
check("unless a kind had its own", ns.db.objectHerbColor == "112233")
check("the old keys are gone", ns.db.objectEffect == nil and ns.db.objectColors == nil)

-- NPCs ------------------------------------------------------------------------
local hogger = { name = "Hogger", plate = NewPlate() }
local fang = { name = "Mother Fang", plate = NewPlate() }
units.nameplate1, units.nameplate2 = hogger, fang
SlashCmdList.NPCSONAR("Hogger, Mother Fang {skull}")
Tick()
check("an NPC without its own marker gets the picked colour", RingOn(hogger.plate) == ns.PING_COLOR)
ns.db.npcColor = "FF0000"
Tick()
check("a new colour shows on the next tick", RingOn(hogger.plate) == ns.HexColor("FF0000"))
check("one with its own marker keeps the marker's colour", RingOn(fang.plate) ~= ns.HexColor("FF0000"))
ns.db.rippleMarkerColor = false
Tick()
check("with that option off, it gets the picked colour too", RingOn(fang.plate) == ns.HexColor("FF0000"))
ns.db.npcEffect = "arrow"
Tick()
check("other effects take the colour as well", RingOn(hogger.plate) == ns.HexColor("FF0000"))
ns.db.npcEffect, ns.db.rippleMarkerColor = "ripple", true
ns.Stop(true)

-- Object kinds ---------------------------------------------------------------
local ore = { name = "Copper Vein", object = true, cursor = "Crosshair_Mine_64", plate = NewPlate() }
local herb = { name = "Peacebloom", object = true, cursor = "Crosshair_Gather_64", plate = NewPlate() }
units.nameplate1, units.nameplate2 = ore, herb
ns.db.objectOreEffect, ns.db.objectHerbEffect = "ripple", "ripple"
Tick()
check("each kind in its own colour",
    RingOn(ore.plate) == ns.PING_COLOR and RingOn(herb.plate) == ns.HexColor("112233"))
ns.db.objectHerbEffect = "arrow"
Tick()
local _, oreFx = RingOn(ore.plate)
local _, herbFx = RingOn(herb.plate)
check("each kind with its own effect", oreFx.circles ~= nil and herbFx.circles == nil)
ns.db.objectHerbOn = false
Tick()
check("a kind switched off isn't marked", not RingOn(herb.plate))
check("the others still are", RingOn(ore.plate) ~= nil)
ns.db.objectHerbOn = true

check("the window builds", Try(ns.ToggleWindow))

-- Colour swatch ----------------------------------------------------------------
local saved = "40B3F2"
local function Swatch()
    return ns.Style.ColorSwatch(UIParent, "Colour", function() return saved end,
        function(hex) saved = hex end)
end
local picked
ColorPickerFrame = {
    GetColorRGB = function() return picked[1], picked[2], picked[3] end,
    SetupColorPickerAndShow = function(self, info) self.info = info end,
}
local sw = Swatch()
sw.scripts.OnClick(sw)
local info = ColorPickerFrame.info
check("the modern picker opens with the colour", info and math.abs(info.r - 0x40 / 255) < 1e-6)
picked = { 1, 0.5, 0 }
info.swatchFunc()
check("a pick is saved at once, as hex", saved == "FF8000")
info.cancelFunc()
check("cancel puts the old colour back", saved == "40B3F2")

local shown
ShowUIPanel = function(f) shown = f end
ColorPickerFrame = {
    GetColorRGB = function() return picked[1], picked[2], picked[3] end,
    SetColorRGB = function(self, r, g, b) self.rgb = { r, g, b } end,
    Hide = function() end,
}
sw = Swatch()
sw.scripts.OnClick(sw)
check("the older picker is set up by its fields", shown == ColorPickerFrame
    and ColorPickerFrame.func and ColorPickerFrame.cancelFunc and ColorPickerFrame.rgb)
picked = { 0, 1, 0 }
ColorPickerFrame.func()
check("and saves a pick", saved == "00FF00")
ColorPickerFrame.cancelFunc()
check("and cancels", saved == "40B3F2")

-- The picker is cut off when what it writes to changes under it.
ColorPickerFrame = {
    GetColorRGB = function() return picked[1], picked[2], picked[3] end,
    SetupColorPickerAndShow = function(self, info) self.info = info end,
    Hide = function(self) self.hidden = true end,
}
sw = Swatch()
sw.scripts.OnClick(sw)
info = ColorPickerFrame.info
ns.Style.CloseColorPicker()
check("closing hides it", ColorPickerFrame.hidden)
picked = { 1, 1, 1 }
info.swatchFunc()
info.cancelFunc()
check("and a closed picker writes nothing", saved == "40B3F2")

-- A kind switched off gets no plate from us either.
local function Gate() return cvars.SoftTargetNameplateInteract end
units.softinteract = herb
ns.db.objectHerbOn = false
Fire("PLAYER_SOFT_INTERACT_CHANGED")
check("a switched-off kind as the interact target: no plate", Gate() ~= "1")
ns.db.objectHerbOn = true
Fire("PLAYER_SOFT_INTERACT_CHANGED")
check("switched on: its plate is", Gate() == "1")
