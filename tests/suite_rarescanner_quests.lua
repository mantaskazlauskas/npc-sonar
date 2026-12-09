-- ns.Watch with Quests.lua's quest scan on (prelude_quests.lua): quest-log
-- updates must not stop a scan that runs for a watched name, and a find must
-- not end a pause the player made with Stop.
local ns = ...
local now = 100
GetTime = function() return now end
GetRealZoneText = function() return "Elwynn Forest" end
hooksecurefunc = function(t, key, fn)
    local orig = t[key]
    t[key] = function(...) orig(...); fn(...) end
end
RARESCANNER_BUTTON = { ShowButton = function() end }
Fire("ADDON_LOADED", "NpcSonar")
Fire("PLAYER_LOGIN")
check("quest scan is on in this scenario", ns.QuestSupported())

local function Found(name)
    RARESCANNER_BUTTON.name = name
    RARESCANNER_BUTTON:ShowButton()
end

ns.SetQuestMode("off")
Found("Hogger")
Fire("QUEST_LOG_UPDATE")
check("a quest-log update keeps a scan running for a watched name", ns.scanning)
ns.Stop(true)

ns.SetQuestMode("zone")
questLog = { { questID = 11, isOnMap = true } }
Fire("QUEST_LOG_UPDATE")
check("the automatic quest scan starts by itself", ns.scanning and ns.HasQuests())
ns.Stop(true)   -- the player pauses it
check("Stop pauses it", not ns.scanning and not ns.HasQuests())
Found("Hogger")
check("a find starts a scan for the rare", ns.scanning)
check("without the paused automatic quests", not ns.HasQuests())
now = now + 15 * 60
Tick()
check("the scan ends when the rare expires", not ns.scanning)
Fire("QUEST_LOG_UPDATE")
check("and the automatic quest scan stays paused", not ns.scanning)

ns.Start()  -- the player starts a scan: the pause ends
check("a scan the player starts resumes the quests", ns.HasQuests())
ns.Stop(true)
