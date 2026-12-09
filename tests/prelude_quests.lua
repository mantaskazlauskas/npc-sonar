-- Turns on Quests.lua's quest scan for a scenario: run after harness.lua and
-- before the addon files, since Quests.lua decides `supported` at file scope.
-- questLog = { { questID = n, isOnMap = bool }, ... } is the player's log.
questLog = {}
C_TooltipInfo = { GetUnit = function() return { lines = {} } end }
C_QuestLog.GetNumQuestLogEntries = function() return #questLog end
C_QuestLog.GetInfo = function(i) return questLog[i] end
C_QuestLog.IsComplete = function() return false end
C_QuestLog.IsOnQuest = function(id)
    for _, q in ipairs(questLog) do if q.questID == id then return true end end
    return false
end
C_QuestLog.GetTitleForQuestID = function(id) return "Quest " .. id end
