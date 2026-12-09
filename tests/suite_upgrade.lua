-- Saved settings from before 1.9.0: "Ripple around: Off" was how to have no
-- effect. It becomes the effect switch, and the ripple goes back to the health bar.
local ns = ...
NpcSonarDB = { rippleMode = "off" }
Fire("ADDON_LOADED", "NpcSonar")
Fire("PLAYER_LOGIN")
check("Off becomes the effect switched off", ns.db.npcEffectOn == false)
check("and the ripple goes around the health bar again", ns.db.rippleMode == "bar")
check("the marker stays on", ns.db.npcMarker == true)
local plate = NewPlate()
units.nameplate1 = { name = "Hogger", plate = plate }
Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
ns.Start("Hogger")
Tick()
check("so the NPC gets its marker and no effect, as before", MarkerOn(plate) and not RingOn(plate))
