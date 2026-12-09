-- Effects.lua: the effect on NPCs a scan matched.
local ns = ...
Fire("ADDON_LOADED", "NpcSonar")
Fire("PLAYER_LOGIN")
local plate = NewPlate()
units.nameplate1 = { name = "Hogger", plate = plate }
Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
ns.Start("Hogger {skull}")
Tick()
local color, ripple, count = RingOn(plate)
check("the ripple by default", ripple and ripple.circles and count == 1)

ns.db.npcEffect = "scope"
Tick(); Tick()
local scopeColor, scope
scopeColor, scope, count = RingOn(plate)
check("the scope replaces it", scope and scope.style and scope.style.id == "scope" and count == 1)
check("in the marker's colour", scopeColor == color and color ~= ns.PING_COLOR)
check("and draws", Try(scope.Update, scope, 1) and scope.scope.alpha > 0)
check("other modules see the plate is taken", ns.IsPlateRippling(plate))
ns.db.rippleMode = "marker"
Tick()
check("the ripple's placement doesn't affect it", scope.playing)
ns.db.rippleMode = "bar"
ns.db.rippleMarkerColor = false
Tick()
check("blue when not coloured by marker", scope.color == ns.PING_COLOR)

local holder = scope.owner
local top, bottom = holder.pointY.TOPLEFT, holder.pointY.BOTTOMRIGHT
check("it sits below the plate", top < 0)
holder:SetFrameLevel(9)   -- as when the ripple raises the overlay
Tick()
check("and is drawn behind it", holder:GetFrameLevel() == 0)
ns.db.npcEffectOffset = 30
Tick()
check("height moves it, keeping its size",
    holder.pointY.TOPLEFT == top + 30 and holder.pointY.BOTTOMRIGHT == bottom + 30)
local reach = scope.reach
ns.db.pingSize = 2
Tick()
check("size scales it", scope.reach == reach * 2)

UnitIsTapDenied = function() return true end
Tick()
check("an NPC tagged by others gets no effect", not RingOn(plate) and not ns.IsPlateRippling(plate))
UnitIsTapDenied = function() return false end
Tick()
check("and gets it back", scope.playing)

ns.ToggleWindow()
local good = true
for _, s in ipairs(ns.effectStyles) do
    ns.db.npcEffect = s.id
    good = Try(ns.Refresh) and good
    Tick()
    good = good and select(3, RingOn(plate)) == 1
end
check("each effect plays alone, and the tab shows it", good)
ns.db.npcEffect = "ripple"
ns.StepEffect("npcEffect", 1)
check("the tab steps to the next effect", ns.db.npcEffect == ns.effectStyles[2].id)
ns.db.npcEffect = "gone"
Tick()
check("an effect that no longer exists falls back to the ripple",
    select(2, RingOn(plate)) == ripple and select(3, RingOn(plate)) == 1)
ns.Stop(true)
check("stopping the scan ends it", not RingOn(plate))

-- Marker, effect or both (Marker and Effects tabs)
ns.db.npcEffect = "ripple"
ns.Start("Hogger")
Tick()
check("marker and effect by default", MarkerOn(plate) and RingOn(plate) ~= nil)
ns.db.npcMarker = false
Tick()
check("effect only: no marker", not MarkerOn(plate) and RingOn(plate) ~= nil and ns.IsPlateRippling(plate))
ns.db.npcMarker, ns.db.npcEffectOn = true, false
Tick()
check("marker only: no effect", MarkerOn(plate) and not RingOn(plate) and not ns.IsPlateRippling(plate))
ns.db.npcMarker = false
Tick()
check("neither: the scan still finds it", ns.found and not MarkerOn(plate) and not RingOn(plate))
check("the tabs show both switched off", Try(ns.Refresh))
ns.db.npcMarker, ns.db.npcEffectOn = true, true
Tick()
check("and both come back", MarkerOn(plate) and RingOn(plate) ~= nil)
ns.Stop(true)
