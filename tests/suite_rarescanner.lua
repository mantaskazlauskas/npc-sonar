-- RareScannerLink.lua and Core's watched names: what RareScanner announces is
-- marked once its nameplate is in range, without a second alert, and dropped on
-- death, after 15 minutes, on a find in another zone, or on Stop.
local ns = ...
local now = 100
GetTime = function() return now end
local zone = "Elwynn Forest"
GetRealZoneText = function() return zone end
UnitIsDead = function(u) return units[u] ~= nil and units[u].dead == true end
-- Runs the hook after the method, as the client's does.
hooksecurefunc = function(t, key, fn)
    local orig = t[key]
    t[key] = function(...) orig(...); fn(...) end
end

Fire("ADDON_LOADED", "NpcSonar")
Fire("PLAYER_LOGIN")
check("the option stays out of the window without RareScanner", ns.scanOptions[1].available() == false)

RARESCANNER_BUTTON = { ShowButton = function() end }
Fire("ADDON_LOADED", "RareScanner")
check("hooks RareScanner once it loads", ns.scanOptions[1].available())
check("the window opens with the option", Try(ns.ToggleWindow))

local announced = 0
local announce = ns.Announce
ns.Announce = function(...) announced = announced + 1; return announce(...) end

local function Found(name)
    RARESCANNER_BUTTON.name = name
    RARESCANNER_BUTTON:ShowButton()
end

local plate = NewPlate()
units.nameplate1 = { name = "Hogger", plate = plate }
Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
check("idle until RareScanner finds something", not ns.scanning)
Found("Hogger")
check("a find starts a scan", ns.scanning)
Tick()
check("and marks the NPC once its plate is there", MarkerOn(plate) and RingOn(plate) ~= nil)
check("without a second alert", announced == 0)
check("the badge can target it", tContains(ns.MacroNames(), "hogger"))
check("the player's rows are left out", #ns.WantedNames() == 0)

units.nameplate1.dead = true
Tick()
check("its death ends it, and the scan with it", not ns.scanning)
units.nameplate1.dead = false

Found("Hogger")
Tick()
now = now + 15 * 60 - 1
Tick()
check("still looked for just before 15 minutes", ns.scanning and MarkerOn(plate))
now = now + 1
Tick()
check("dropped after 15 minutes", not ns.scanning)

local plate2 = NewPlate()
units.nameplate2 = { name = "Mother Fang", plate = plate2 }
Fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
Found("Hogger")
Found("Mother Fang")
Tick()
check("two finds in one zone are both looked for", MarkerOn(plate) and MarkerOn(plate2))
zone = "Westfall"
Found("Mother Fang")
Tick()
check("a find in another zone drops the others", not MarkerOn(plate) and MarkerOn(plate2))

ns.Stop(true)
ns.db.npcs = { { name = "Hogger" } }
announced = 0
ns.Start()
Tick()
check("the player's own NPCs still alert as before", announced == 1)
now = now + 10   -- past the alert cooldown
Found("Mother Fang")
Tick()
check("a find during the player's scan joins it, quietly", announced == 1 and MarkerOn(plate2)
    and ns.WantedNames()[1] == "hogger")
ns.Stop(true)
check("Stop drops watched names", not tContains(ns.MacroNames(), "mother fang"))

ns.db.rareScanner = false
Found("Hogger")
check("off, finds are ignored", not ns.scanning)

-- A name that is both watched and one of the player's rows, with "Stop
-- looking once it dies" off: the death ends the watch, not the row.
ns.db.rareScanner = true
ns.db.doneOnDeath = false
ns.db.npcs = { { name = "Hogger" } }
ns.Start()
Found("Hogger")
Tick()
units.nameplate1.dead = true
Tick()
check("with the option off, a death keeps the player's row", ns.scanning
    and ns.WantedNames()[1] == "hogger")
units.nameplate1.dead = false
ns.Stop(true)
ns.db.doneOnDeath = true

-- Switching the option off forgets what it added.
Found("Mother Fang")
check("a find scans", ns.scanning)
ns.db.rareScanner = false
ns.scanOptions[1].onChange(false)
check("turning the option off ends a scan run only for its names", not ns.scanning)
ns.db.rareScanner = true

-- Expiry of a name that is also a row: the row goes on, quietly.
ns.db.npcs = { { name = "Hogger" } }
ns.Start()
Found("Hogger")
now = now + 15 * 60
Tick()
check("expiry leaves a row the player has", ns.scanning and ns.WantedNames()[1] == "hogger")
ns.Stop(true)
