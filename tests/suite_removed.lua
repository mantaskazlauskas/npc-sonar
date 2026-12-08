-- The addon with a module's line taken out of the .toc still loads, scans and
-- opens its window.
local ns = ...
Fire("ADDON_LOADED", "NpcSonar")
Fire("PLAYER_LOGIN")
ns.db.npcEffect = "scope"   -- may be in a file that is left out
units.nameplate1 = { name = "Hogger", plate = NewPlate() }
units.nameplate2 = { name = "Copper Vein", object = true, cursor = "Crosshair_Mine_64", plate = NewPlate() }
Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
check("scan starts", ns.Start("Hogger"))
Tick()
check("scan finds its NPC", ns.found)
check("and marks it, with an effect if Effects.lua is there",
    (RingOn(units.nameplate1.plate) ~= nil) == (ns.db.rippleMode ~= nil))
check("window opens", Try(ns.ToggleWindow))
check("debug runs", Try(SlashCmdList.NPCSONAR, "debug"))
ns.Stop(true)
units.softinteract = units.nameplate2
Fire("PLAYER_SOFT_INTERACT_CHANGED")
Tick()
local _, fx = RingOn(units.nameplate2.plate)
check("an object is still marked if Objects.lua is there", (fx ~= nil) == HAS_OBJECTS)
if fx then check("and drawn", Try(fx.Update, fx, 0.05)) end
