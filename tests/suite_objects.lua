-- Objects.lua: the ripple on world objects, and the game settings it holds.
local ns = ...
NpcSonarDB = { objects = false }   -- what 1.7.0 saved for everyone by default
Fire("ADDON_LOADED", "NpcSonar")
Fire("PLAYER_LOGIN")

local ore = { name = "Copper Vein", object = true, cursor = "Crosshair_Mine_64", plate = NewPlate() }
units.nameplate1 = ore
Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
check("on by default, also after 1.7.0, without a scan", RingOn(ore.plate) and not ns.scanning)
SlashCmdList.NPCSONAR("objects off")
check("off: no ripple", not RingOn(ore.plate))
check("off: game settings put back", cvars.SoftTargetInteract == "1")
SlashCmdList.NPCSONAR("objects on")
check("soft interact switched on", cvars.SoftTargetInteract == "3" and cvars.SoftTargetIconGameObject == "1")
check("a larger range of the player's is kept", cvars.SoftTargetInteractRange == "45")
local color, ripple = RingOn(ore.plate)
check("ore ripples orange", color == ns.HexColor("FF8C33"))
ripple:Update(0.1)
check("rings draw", ripple.circles[1].alpha > 0)
ns.db.rippleMode = "off"
Tick()
check("the NPC ripple's Off doesn't stop it", RingOn(ore.plate))
ns.db.rippleMode = "bar"

local npc = { name = "Hogger", plate = NewPlate() }
local widget = { name = "Beacon", object = true, plate = NewPlate() }
local odd = { name = "Lever", object = true, cursor = "something", plate = NewPlate() }
local crate = { name = "Crate", object = true, cursor = "Crosshair_pickup_64", quest = true, plate = NewPlate() }
units.nameplate2, units.nameplate3, units.nameplate4, units.nameplate5 = npc, widget, odd, crate
Fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
check("NPCs are left alone", not RingOn(npc.plate))
check("widget-only objects are left alone", not RingOn(widget.plate))
check("an unknown cursor is Other, in sonar blue", RingOn(odd.plate) == ns.PING_COLOR)
check("a quest object is yellow", RingOn(crate.plate) == ns.HexColor("FFD933"))

units.nameplate4 = nil
Fire("NAME_PLATE_UNIT_REMOVED", "nameplate4")
check("stops when the object goes", not RingOn(odd.plate))

-- Scanning for an object by name: Core marks it, and only Core ripples.
SlashCmdList.NPCSONAR("Copper Vein")
Tick(); Tick()
check("a scanned object is marked by the scan, with one ripple",
    ns.IsPlateRippling(ore.plate) and select(3, RingOn(ore.plate)) == 1)
check("the object ripple gives way", not ripple.playing)
check("an object's plate isn't picked for the badge", next(ns.platePicks) == nil)
check("the badge doesn't light up for an object", not ns.found)
ns.db.npcEffectOn = false
Tick(); Tick()
check("with the NPC effect off, a scanned object keeps the object ripple", ripple.playing)
ns.db.npcEffectOn = true
Tick(); Tick()
check("and gives way again", not ripple.playing and select(3, RingOn(ore.plate)) == 1)
check("the scan's settings join ours", cvars.nameplateShowFriendlyNPCs == "1")
ns.Stop(true)
Tick()
check("stopping the scan restores only its settings",
    cvars.nameplateShowFriendlyNPCs == "0" and cvars.SoftTargetInteract == "3")
check("the object ripple comes back", ripple.playing)

-- The interact target's own plate, and the setting that creates it.
local function Soft(u)
    units.softinteract = u
    Fire("PLAYER_SOFT_INTERACT_CHANGED")
end
local function Gate() return cvars.SoftTargetNameplateInteract end
check("no object to use: no plates for NPCs", Gate() == "0")
local vein = { name = "Tin Vein", object = true, file = 4321, plate = NewPlate() }
Soft(vein)
check("object to use: its plate is switched on", Gate() == "1")
check("it ripples, and a cursor file ID gives the colour",
    RingOn(vein.plate) == ns.HexColor("FF8C33"))
Soft({ name = "Innkeeper", plate = NewPlate() })
check("an NPC to use: plate setting put back", Gate() == "0")
check("and the rest is kept", cvars.SoftTargetInteract == "3")
Soft(vein)
Fire("PLAYER_REGEN_DISABLED")
check("put back as combat starts", Gate() == "0")
combat = true
Tick()   -- the harness raises an error on a write in combat
combat = false
Fire("PLAYER_REGEN_ENABLED")
Tick()
check("and on again after it", Gate() == "1")

pads = { 1 }
Fire("GAME_PAD_CONNECTED")
check("controller connected: every setting put back", Gate() == "0" and cvars.SoftTargetInteract == "1"
    and cvars.SoftTargetInteractOnlyInRange == "1")
pads = {}
Fire("GAME_PAD_DISCONNECTED")
check("controller gone: on again", Gate() == "1" and cvars.SoftTargetInteract == "3"
    and cvars.SoftTargetInteractOnlyInRange == "0")

-- The server's copy of the settings arriving after login.
cvars.SoftTargetInteract, cvars.SoftTargetInteractArc = "2", "1"
RunLater()
check("settings overwritten after login are set again",
    cvars.SoftTargetInteract == "3" and cvars.SoftTargetInteractArc == "2")
cvars.SoftTargetInteractArc = "1"
RunLater(); Tick(); Soft(nil)
check("a later change by the player is left alone", cvars.SoftTargetInteractArc == "1")
cvars.SoftTargetInteractArc = "2"

-- The height setting moves an effect that is already showing.
Soft(vein); Tick()
local holder = select(2, RingOn(vein.plate)).owner
local top, bottom = holder.pointY.TOPLEFT, holder.pointY.BOTTOMRIGHT
ns.db.objectOffset = -90
Tick()
check("height moves the effect down, keeping its size",
    holder.pointY.TOPLEFT == top - 90 and holder.pointY.BOTTOMRIGHT == bottom - 90)
ns.db.objectOffset = 0
Tick()
check("and back", holder.pointY.TOPLEFT == top)

-- Every registered effect plays, draws, and is replaced by the next one.
check("ten effects to choose from", #ns.effectStyles == 10)
local seen, good = {}, true
for _, s in ipairs(ns.effectStyles) do
    ns.db.objectOreEffect = s.id
    Soft(vein); Tick()
    local _, fx, count = RingOn(vein.plate)
    good = good and fx ~= nil and count == 1 and not seen[fx] and not seen[s.id]
    if fx then
        seen[fx], seen[s.id] = true, true
        local visible = false
        for _ = 1, 100 do
            good = Try(fx.Update, fx, 0.05) and good
            for _, t in ipairs(fx.textures or fx.circles) do visible = visible or t.alpha > 0 end
        end
        good = good and visible
    end
end
check("each plays alone and draws", good)
ns.db.objectOreEffect = "gone"
Tick()
check("an effect that no longer exists falls back to the ripple", select(2, RingOn(vein.plate)).circles ~= nil)
ns.db.objectOreEffect = "ripple"

ns.ToggleWindow()   -- builds the tabs
check("debug runs", Try(SlashCmdList.NPCSONAR, "debug"))

-- A value of the player's that did the job and was then lowered by them.
cvars.SoftTargetInteractRange = "20"
Soft(vein); Soft(nil); Soft(vein)
check("a lowered value isn't raised when the target changes", cvars.SoftTargetInteractRange == "20")

combat = true
SlashCmdList.NPCSONAR("objects off")
check("off in combat: rings stop, settings wait", not ripple.playing and cvars.SoftTargetInteract == "3")
combat = false
Fire("PLAYER_REGEN_ENABLED")
check("settings restored after combat", cvars.SoftTargetInteract == "2"
    and cvars.SoftTargetInteractArc == "1" and Gate() == "0")
check("no ticker left running", next(tickers) == nil)

-- Logging out while standing at an object. Last: nothing is set after it.
SlashCmdList.NPCSONAR("objects on")
check("on again", Gate() == "1" and cvars.SoftTargetInteract == "3")
onWrite = function() units.softinteract = nil; Fire("PLAYER_SOFT_INTERACT_CHANGED") end
Fire("PLAYER_LOGOUT")
Tick()
check("logout restores, and nothing sets them again", cvars.SoftTargetInteract == "2"
    and cvars.SoftTargetInteractArc == "1" and Gate() == "0" and ns.db.pinBackup == nil)
