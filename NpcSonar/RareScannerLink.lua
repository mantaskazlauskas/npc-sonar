--------------------------------------------------------------------------------
-- NPC Sonar -- RareScanner link
--
-- NPC Sonar finds NPCs by nameplate, so within ~60 yd. Spotting rares from far
-- away (minimap vignettes) is RareScanner's job; NPC Sonar had its own radar
-- for that until 1.9.0 and dropped it. Instead, when RareScanner announces
-- something, its name is handed to the scan (ns.Watch), so the marker and
-- effect show on it once its nameplate is in range. No second alert: RareScanner
-- has already alerted.
--
-- RareScanner has no API for this. A find that shows RareScanner's alert
-- button goes through RARESCANNER_BUTTON:ShowButton(), after it has filled in
-- button.name (and mapID, entityID). Not every find does: with RareScanner's
-- button turned off, or a second find while a locked button is up, only its
-- chat/raid-warning message runs, and in combat the button waits for combat to
-- end. Those finds reach us late or not at all (docs/rarescanner.md). That
-- method has the same name on
-- RareScanner's Retail, Forever, Classic Era and Anniversary builds (checked
-- against 12.1.7.2, 1.60.1.19, 1.15.9 and 2.5.6). hooksecurefunc runs our
-- function after it without touching the secure button, so it can't taint
-- its click (/targetexact).
--
-- A name stays WATCH_SECONDS, until the NPC is seen dead, or until RareScanner
-- announces something in another zone; Stop ends them all (Core).
-- Removing this file from the .toc leaves the two addons independent.
-- Decisions: docs/rarescanner.md.
--------------------------------------------------------------------------------

local _, ns = ...

local WATCH_SECONDS = 15 * 60

ns.RegisterSetting("rareScanner", true, { true, false })

local hooked = false
local lastZone, lastName, lastAt

local function OnAnnounce(button)
    if not ns.db.rareScanner then return end
    local name = ns.Clean(button and button.name)  -- nil for a secret value
    if type(name) ~= "string" then return end
    -- A find in another zone means the player moved on: the old names go.
    local zone = GetRealZoneText()
    ns.Watch(name, WATCH_SECONDS, zone ~= lastZone)
    lastZone, lastName, lastAt = zone, name, GetTime()
end

local function TryHook()
    if hooked then return true end
    local button = _G.RARESCANNER_BUTTON
    if not (button and type(button.ShowButton) == "function" and hooksecurefunc) then return false end
    hooksecurefunc(button, "ShowButton", OnAnnounce)
    hooked = true
    return true
end

-- RareScanner usually loads after us (addons load in name order), so its
-- button doesn't exist yet at our file scope.
if not TryHook() then
    local events = CreateFrame("Frame")
    events:RegisterEvent("ADDON_LOADED")
    events:RegisterEvent("PLAYER_LOGIN")
    events:SetScript("OnEvent", function(self, event, addon)
        if event == "ADDON_LOADED" and addon ~= "RareScanner" then return end
        if TryHook() then self:UnregisterAllEvents() end
    end)
end

ns.RegisterScanOption({
    key = "rareScanner",
    text = "Mark rares RareScanner finds",
    tooltip = "When RareScanner announces a rare, treasure or event, NPC Sonar\n"
        .. "looks for it too, and marks it once its nameplate is in range.\n"
        .. "No second alert. Starts a scan if none is running, without your\n"
        .. "NPCs. A name goes after 15 minutes, when it dies, or when\n"
        .. "RareScanner finds something in another zone.",
    available = function() return hooked end,
    onChange = function(on) if not on then ns.Unwatch() end end,
})

ns.RegisterDebug(function()
    ns.Print(("RareScanner link: %s, %s, last: %s"):format(
        hooked and "hooked" or "RareScanner not loaded",
        ns.db.rareScanner and "on" or "off",
        lastName and ("%s, %d s ago"):format(lastName, GetTime() - lastAt) or "none"))
end)
