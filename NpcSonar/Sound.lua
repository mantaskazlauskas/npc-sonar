--------------------------------------------------------------------------------
-- NPC Sonar -- the Sound tab
--
-- The alert sound for names whose sound is Default (Core's `sound` setting;
-- Core plays it in ns.Announce). Moved off the Scan tab so that one is about
-- finding NPCs. A name's own sound is still picked on its row there.
--
-- Removing this file from the .toc keeps the saved sound, with no control for
-- it in the window.
--------------------------------------------------------------------------------

local _, ns = ...
local S = ns.Style
local C = S.C

local soundLabel

-- Every step plays the sound so you hear what you picked; clicking the name
-- plays it again. Wraps around, unlike the other steppers: the list has no
-- smallest or largest.
local function Step(delta)
    local list = ns.SoundChoices()
    local at = 1
    for i, s in ipairs(list) do
        if s.key == ns.db.sound then at = i end
    end
    ns.db.sound = list[(at - 1 + delta) % #list + 1].key
    ns.PlayAlertSound()
    ns.Refresh()
end

local function Build(page, width)
    local y = 0
    local cap = S.Caption(page, "Default sound")
    cap:SetPoint("TOPLEFT", 0, y)
    y = y - 14

    local prevBtn = S.Button(page, "<", 28, 26)
    prevBtn:SetPoint("TOPLEFT", 0, y)
    local nextBtn = S.Button(page, ">", 28, 26)
    nextBtn:SetPoint("TOPLEFT", width - 28, y)
    prevBtn:SetScript("OnClick", function() Step(-1) end)
    nextBtn:SetScript("OnClick", function() Step(1) end)

    local box = CreateFrame("Button", nil, page, "BackdropTemplate")
    box:SetPoint("TOPLEFT", prevBtn, "TOPRIGHT", 4, 0)
    box:SetPoint("BOTTOMRIGHT", nextBtn, "BOTTOMLEFT", -4, 0)
    S.Backdrop(box, C.panel)
    soundLabel = S.Font(box, 12, C.text)
    soundLabel:SetPoint("CENTER")
    box:SetScript("OnClick", function() ns.PlayAlertSound() end)
    box:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(unpack(C.accent))
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Click to preview")
        GameTooltip:AddLine("For NPCs whose sound is Default", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    box:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(unpack(C.border))
        GameTooltip:Hide()
    end)
    y = y - 26 - 10

    local note = S.Font(page, 11, C.muted)
    note:SetPoint("TOPLEFT", 0, y)
    note:SetWidth(width)
    note:SetJustifyH("LEFT")
    note:SetWordWrap(true)
    note:SetText("Plays when a scan finds a match. A name can have its own sound: "
        .. "click the speaker on its row on the Scan tab. Quest NPCs found by the "
        .. "automatic quest scan get a chat line only.")
    y = y - 56  -- room for four wrapped lines

    return -y
end

local function Refresh()
    soundLabel:SetText(ns.SoundLabel(ns.db.sound))
    soundLabel:SetTextColor(unpack(ns.db.sound == "NONE" and C.muted or C.text))
end

ns.RegisterTab({ title = "Sound", build = Build, refresh = Refresh })
