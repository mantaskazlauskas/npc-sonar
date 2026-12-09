--------------------------------------------------------------------------------
-- NPC Sonar -- sightings: where each name was last seen, waypoints, sharing
--
-- Every find is logged per wanted name in NpcSonarDB.sightings: the NPC's
-- display name, when, and where. Finds are by nameplate, within ~60 yd, so
-- the player's position is stored. Inside instances there is no position, and
-- only the zone name is kept. (Until 1.9.0 a minimap radar stored the NPC's
-- own position and flagged it `precise`; old entries may still carry that.)
--
-- The window's Waypoint button puts a map waypoint on the latest sighting,
-- Share posts it to group or guild chat, and Log prints them all
-- (/npcsonar log).
--------------------------------------------------------------------------------

local _, ns = ...

local function Sightings()
    ns.db.sightings = ns.db.sightings or {}
    return ns.db.sightings
end

local function PlayerPosition()
    local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local pos = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
    if pos then return mapID, pos.x, pos.y end
    return nil
end

local function MapName(mapID)
    local info = mapID and C_Map.GetMapInfo(mapID)
    return info and info.name
end

local function Where(s)
    local zone = MapName(s.mapID) or s.zone or "unknown place"
    if s.x then
        return ("%s (%.1f, %.1f)"):format(zone, s.x * 100, s.y * 100)
    end
    return zone
end

local function Ago(t)
    local d = time() - t
    if d < 60 then return "just now" end
    if d < 3600 then return ("%d min ago"):format(d / 60) end
    if d < 86400 then return ("%d h ago"):format(d / 3600) end
    return ("%d days ago"):format(d / 86400)
end

-- The player asked for it (the Waypoint button), so it replaces their own
-- waypoint and takes super-tracking.
local function SetWaypoint(s)
    local function Fail(msg)
        ns.Print(msg)
        return false
    end
    if not (s and s.x and C_Map.SetUserWaypoint) then
        return Fail("No map position for that sighting.")
    end
    if C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(s.mapID) then
        return Fail("Waypoints can't be placed on this map.")
    end
    local point = UiMapPoint and UiMapPoint.CreateFromCoordinates(s.mapID, s.x, s.y)
        or { uiMapID = s.mapID, position = CreateVector2D(s.x, s.y) }
    local ok, wasSet = pcall(C_Map.SetUserWaypoint, point)
    if not (ok and wasSet ~= false) then
        return Fail("Couldn't place a waypoint there.")
    end
    -- Retail also shows the pin in the world and on the edge of the screen.
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
        pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
    end
    return true
end

-- Called by Core when a scan finds a name (announced or only marked).
function ns.RecordSighting(name, want)
    local s = { name = name, time = time(), zone = GetRealZoneText() }
    s.mapID, s.x, s.y = PlayerPosition()
    Sightings()[want] = s
end

-- The most recent sighting of anything.
local function Latest()
    local best
    for _, s in pairs(Sightings()) do
        if not best or s.time > best.time then best = s end
    end
    return best
end

function ns.WaypointLatest()
    local s = Latest()
    if not s then
        ns.Print("Nothing sighted yet.")
        return
    end
    if SetWaypoint(s) then ns.Print(("Waypoint set on %s, %s."):format(s.name, Where(s))) end
end

function ns.ShareLatest()
    local s = Latest()
    if not s then
        ns.Print("Nothing sighted yet.")
        return
    end
    local channel
    if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        channel = "INSTANCE_CHAT"
    elseif IsInRaid() then
        channel = "RAID"
    elseif IsInGroup() then
        channel = "PARTY"
    elseif IsInGuild() then
        channel = "GUILD"
    else
        ns.Print("Not in a group or guild, so there's no one to share with.")
        return
    end
    -- During encounters, Mythic+ and PvP matches (Midnight) addon chat is
    -- dropped silently, so check first rather than trusting the send.
    if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then
        ns.Print("Chat is locked right now (encounter or match), so it can't be shared.")
        return
    end
    local msg = ("NPC Sonar: %s seen at %s, %s."):format(s.name, Where(s), Ago(s.time))
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    if not pcall(send, msg, channel) then
        ns.Print("The game didn't allow that message here.")
    end
end

function ns.PrintSightings()
    local list = {}
    for _, s in pairs(Sightings()) do list[#list + 1] = s end
    if #list == 0 then
        ns.Print("Nothing sighted yet.")
        return
    end
    table.sort(list, function(a, b) return a.time > b.time end)
    for _, s in ipairs(list) do
        ns.Print(("|cffffd100%s|r: %s, %s"):format(s.name, Ago(s.time), Where(s)))
    end
end
