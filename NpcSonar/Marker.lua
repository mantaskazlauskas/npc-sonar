--------------------------------------------------------------------------------
-- NPC Sonar -- the Marker tab
--
-- The marker icon Core draws over matching NPCs' nameplates: whether it shows
-- (npcMarker), the default marker for names without their own, and its size and
-- height. All of these are Core's settings; this file is only their controls,
-- moved off the Scan tab so that one is about finding NPCs. The effect on NPCs
-- has its own switch on the Effects tab, so players pick marker, effect or both.
--
-- Removing this file from the .toc leaves the settings at their saved values,
-- with no control for them in the window.
--------------------------------------------------------------------------------

local _, ns = ...
local S = ns.Style
local C = S.C

local onToggle, sizeStepper, heightStepper
local tiles = {}

local function PaintTile(t)
    local selected = t.index == ns.db.icon
    t:SetBackdropColor(unpack(t.hovered and C.hover or C.panel))
    t:SetBackdropBorderColor(unpack(selected and C.accent or C.border))
    t.icon:SetAlpha((selected or t.hovered) and 1 or 0.55)
end

local function Percent(v) return ("%d%%"):format(math.floor(v * 100 + 0.5)) end
local function Offset(v) return ("%+d px"):format(v) end

local function Build(page, width)
    local y = 0

    onToggle = S.Toggle(page, "Show a marker over matching NPCs", function(on)
        ns.db.npcMarker = on
        ns.Refresh()
    end)
    onToggle:SetPoint("TOPLEFT", 0, y)
    S.Tooltip(onToggle, "The raid-marker icon above a matching NPC's nameplate.\n"
        .. "Off, they get only the effect (Effects tab), and an NPC tagged\n"
        .. "by other players, which gets no effect, shows nothing.\n"
        .. "The badge still puts the marker on the NPC itself.")
    y = y - 18 - 14

    -- Default marker: eight tiles, skull first --------------------------------
    local cap = S.Caption(page, "Default marker")
    cap:SetPoint("TOPLEFT", 0, y)
    y = y - 14
    local tileSize, gap = 32, 5
    for slot = 1, 8 do
        local i = 9 - slot
        local t = CreateFrame("Button", nil, page, "BackdropTemplate")
        t:SetSize(tileSize, tileSize)
        t:SetPoint("TOPLEFT", (slot - 1) * (tileSize + gap), y)
        t.index = i
        S.Backdrop(t, C.panel)
        t.icon = t:CreateTexture(nil, "ARTWORK")
        t.icon:SetPoint("TOPLEFT", 5, -5)
        t.icon:SetPoint("BOTTOMRIGHT", -5, 5)
        t.icon:SetTexture(ns.IconPath(i))
        t:SetScript("OnClick", function()
            ns.db.icon = i
            ns.Refresh()
            ns.Rescan()
        end)
        t:SetScript("OnEnter", function(self)
            self.hovered = true; PaintTile(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(ns.ICON_NAMES[i])
            GameTooltip:AddLine("For NPCs whose marker is Default (Scan tab),", 0.7, 0.7, 0.7)
            GameTooltip:AddLine("over the nameplate and from the badge", 0.7, 0.7, 0.7)
            GameTooltip:Show()
        end)
        t:SetScript("OnLeave", function(self)
            self.hovered = false; PaintTile(self)
            GameTooltip:Hide()
        end)
        tiles[i] = t
    end
    y = y - tileSize - 14

    -- Size and height ----------------------------------------------------------
    local half = (width - 8) / 2
    local sizeCap = S.Caption(page, "Marker size")
    sizeCap:SetPoint("TOPLEFT", 0, y)
    sizeStepper = S.Stepper(page, half, function(delta)
        ns.StepSetting("markerScale", ns.MARKER_SCALES, delta)
    end, "Size of the marker icon over the nameplate")
    sizeStepper:SetPoint("TOPLEFT", 0, y - 14)

    local heightCap = S.Caption(page, "Marker height")
    heightCap:SetPoint("TOPLEFT", half + 8, y)
    heightStepper = S.Stepper(page, half, function(delta)
        ns.StepSetting("markerOffset", ns.MARKER_OFFSETS, delta)
    end, "Moves the marker up or down from the nameplate,\n"
        .. "e.g. to clear buffs and debuffs shown above it.")
    heightStepper:SetPoint("TOPLEFT", half + 8, y - 14)
    y = y - 40

    return -y
end

local function Refresh()
    onToggle:SetChecked(ns.db.npcMarker)
    for _, t in pairs(tiles) do PaintTile(t) end
    -- Not greyed out with the marker off: the ripple's marker rings still
    -- take their size and place from these, and the tiles pick the badge's marker.
    sizeStepper.label:SetText(Percent(ns.db.markerScale))
    heightStepper.label:SetText(Offset(ns.db.markerOffset))
end

ns.RegisterTab({ title = "Marker", build = Build, refresh = Refresh })
