--------------------------------------------------------------------------------
-- NPC Sonar -- marks world objects (ore, herbs, chests, quest objects)
--
-- Addons can't list the objects around you or draw at a place in the world.
-- The one opening is the client's soft-interact target: the object the
-- Interact key would use. With the right CVars (below) the client gives that
-- object a nameplate, and a frame on that plate follows the object. The client
-- picks one such object at a time, so normally one object is marked, and it
-- moves on as you do. Any other object plate the client shows with an
-- interact cursor is marked too.
--
-- It doesn't need a scan running: it is on whenever its setting is. What is
-- drawn is one of the registered effects (ns.effectStyles: the ripple from
-- Effects.lua, the rest from EffectStyles.lua); with none, nothing is.
-- Removing this file from the .toc removes the feature, its tab and its
-- command. Details: docs/world-objects.md.
--------------------------------------------------------------------------------

local _, ns = ...
local S = ns.Style
local C = S.C

local SCALES = { 0.5, 0.75, 1, 1.5, 2, 3 }
local OFFSETS = {}  -- px up (+) or down (-) from the default spot
for v = -200, 60, 10 do OFFSETS[#OFFSETS + 1] = v end

-- Off by default: turning it on changes what the Interact key picks (range
-- and angle), which shouldn't happen to someone who only updated the addon.
ns.RegisterSetting("objects", false, { true, false })
ns.RegisterSetting("objectScale", 1.5, SCALES)
ns.RegisterSetting("objectOffset", 0, OFFSETS)
ns.RegisterSetting("objectColors", true, { true, false })
-- An effect's id. Not checked at load: StyleNow falls back when it is gone.
ns.RegisterSetting("objectEffect", "ripple")

-- With a controller connected the game runs its own interact target, and
-- settings changed by an addon make its gamepad bar raise "action blocked"
-- errors (seen by OneForAll's users). So our settings are put back then.
-- GamePadEnable can be 1 with no controller plugged in, hence the device check.
local function PadConnected()
    if ns.ReadCVar("GamePadEnable") ~= "1" then return false end
    if not (C_GamePad and C_GamePad.GetAllDeviceIDs) then return false end
    local ok, ids = pcall(C_GamePad.GetAllDeviceIDs)
    return ok and type(ids) == "table" and #ids > 0
end

-- Account-wide game settings, with the same names and meanings on every client
-- the .toc lists (SoftTargetInteractOnlyInRange only on Retail and Forever).
ns.RegisterCVarOption({
    option = "objects",
    always = true,
    active = function() return not PadConnected() end,
    sets = {
        {
            { cvar = "SoftTargetInteract",       value = "3",  min = 3 },   -- on for keyboard and gamepad
            { cvar = "SoftTargetIconGameObject", value = "1",  min = 1 },   -- include objects you can't target
            -- Without this, objects that already sparkle (quest, loot) are left out.
            { cvar = "SoftTargetLowPriorityIcons", value = "1", min = 1 },
            { cvar = "SoftTargetInteractArc",    value = "2",  min = 2 },   -- any direction, not only straight ahead
            -- Yards. The client also caps it by each object's own interact range.
            { cvar = "SoftTargetInteractRange",  value = "30", min = 30 },
            { cvar = "SoftTargetInteractOnlyInRange", value = "0", max = 0 },  -- also before you can reach it
        },
    },
})

-- The nameplate itself. This setting covers every soft-interact target, so left
-- on it would also put plates on friendly NPCs and corpses. It is therefore
-- held only while the target is an object (UpdateGate), and never in combat,
-- where it couldn't be taken back.
local gateOpen = false
ns.RegisterCVarOption({
    option = "objects",
    always = true,
    active = function() return gateOpen and not PadConnected() end,
    sets = { { { cvar = "SoftTargetNameplateInteract", value = "1", min = 1 } } },
})

local function SetGate(open)
    if open == gateOpen then return end
    gateOpen = open
    ns.UpdatePinning()
end

local function UpdateGate()
    SetGate(ns.db.objects and not InCombatLockdown() and ns.IsGameObject("softinteract"))
end

--------------------------------------------------------------------------------
-- What kind of object it is, for the colour. No API says; the cursor the
-- client would show over it does. Depending on the client the cursor comes
-- back as an atlas name ("Crosshair_Mine_64"), a file path or a bare file ID.
-- An unknown one gets the sonar blue, never nothing.

local COLORS = {
    quest = { 1.00, 0.85, 0.20 },
    ore   = { 1.00, 0.55, 0.20 },
    herb  = { 0.35, 0.95, 0.35 },
    loot  = { 0.80, 0.45, 1.00 },
}
local CURSORS = {  -- lower-case text found in the cursor's name -> kind, first match wins
    { "quest", "quest" },
    { "gather", "herb" },
    { "mine", "ore" },
    { "pickup", "loot" }, { "loot", "loot" }, { "lock", "loot" },
}

-- Cursor files by ID, for clients that answer with one. "Unable" is the greyed
-- cursor shown while you are too far away or lack the skill.
local CURSOR_FILES = {
    Quest = "quest", QuestTurnIn = "quest", GatherHerbs = "herb", Mine = "ore",
    Pickup = "loot", LootAll = "loot", PickLock = "loot",
}
local kindByFile
local function KindOfFile(id)
    if not kindByFile then
        kindByFile = {}
        for file, kind in pairs(CURSOR_FILES) do
            for _, dir in ipairs({ "", "Crosshair\\" }) do
                for _, state in ipairs({ "", "Unable" }) do
                    local ok, fileID = pcall(GetFileIDFromPath, "Interface\\Cursor\\" .. dir .. state .. file)
                    -- A path the client doesn't know gives nil or 0.
                    if ok and type(fileID) == "number" and fileID > 0 then kindByFile[fileID] = kind end
                end
            end
        end
    end
    return kindByFile[id]
end

local probe = CreateFrame("Frame"):CreateTexture()

-- Whether the client has an interact cursor for the unit, and its names.
local function CursorOf(unit)
    if not SetUnitCursorTexture then return false end
    -- 4th argument: include low-priority cursors, as with the CVar above.
    local ok, has = pcall(SetUnitCursorTexture, probe, unit, nil, true)
    if not ok or not ns.Clean(has) then return false end
    return true, ns.Clean(probe:GetAtlas()), ns.Clean(probe:GetTexture())
end

local function KindOf(unit, atlas, file)
    if C_QuestLog and C_QuestLog.UnitIsRelatedToActiveQuest then
        local ok, related = pcall(C_QuestLog.UnitIsRelatedToActiveQuest, unit)
        if ok and ns.Clean(related) then return "quest" end
    end
    local byFile = type(file) == "number" and KindOfFile(file)
    if byFile then return byFile end
    local text = (tostring(atlas or "") .. " " .. tostring(file or "")):lower()
    for _, c in ipairs(CURSORS) do
        if text:find(c[1], 1, true) then return c[2] end
    end
    return nil
end

--------------------------------------------------------------------------------
-- Drawing. One holder per plate frame, kept as plates are recycled.

local BASE_SIZE = 24    -- px at 100%: a ripple ring before it grows
-- px below the plate's centre, where the object roughly is (OneForAll's value).
-- How far the plate floats above an object differs per object (far above a book
-- on a table), and addons can't measure it, hence the objectOffset setting.
local DROP      = 45
local TICK      = 0.3   -- catches what has no event: scan marks, quest progress

-- The chosen effect, or the first one when its module is gone.
local function StyleNow()
    for _, s in ipairs(ns.effectStyles) do
        if s.id == ns.db.objectEffect then return s end
    end
    return ns.effectStyles[1]
end

-- Plays the chosen effect on `holder`, replacing another one playing there.
-- Effects are made on first use and kept, since frames can't be deleted.
local function PlayOn(holder, color)
    local style = StyleNow()
    if not style then return end
    holder.effects = holder.effects or {}
    local fx = holder.effects[style.id]
    if not fx then
        fx = style.new(holder)
        holder.effects[style.id] = fx
    end
    if holder.effect and holder.effect ~= fx then holder.effect:Stop() end
    holder.effect = fx
    fx:PlayAround(BASE_SIZE * ns.db.objectScale, color)
end

local holders = {}

local function HolderFor(plate)
    local h = holders[plate]
    if h then return h end
    -- A forbidden plate refuses children; skip it rather than error.
    local ok
    ok, h = pcall(CreateFrame, "Frame", nil, plate)
    if not ok then return nil end
    holders[plate] = h
    return h
end

-- Puts the holder at the chosen height, again whenever that changes.
-- Two anchors, not one plus a size: see docs/nameplate-effects.md.
local function PlaceHolder(h, plate)
    local y = ns.db.objectOffset - DROP
    if h.y == y then return end
    h.y = y
    local half = BASE_SIZE / 2
    h:SetPoint("TOPLEFT", plate, "CENTER", -half, y + half)
    h:SetPoint("BOTTOMRIGHT", plate, "CENTER", half, y - half)
end

local function ShowOn(unit)
    if not ns.IsGameObject(unit) then return end
    local has, atlas, file = CursorOf(unit)
    -- Some objects have plates only to show a widget (a progress bar, say);
    -- they have no cursor and aren't the interact target.
    if not has and not ns.Clean(UnitIsUnit(unit, "softinteract")) then return end
    local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
    if not ok or not plate or ns.IsPlateRippling(plate) then return end
    local h = HolderFor(plate)
    if not h or h.used then return end  -- used: seen under its other unit
    local color = ns.db.objectColors and COLORS[KindOf(unit, atlas, file)] or ns.PING_COLOR
    PlaceHolder(h, plate)
    PlayOn(h, color)
    h.used = true
end

-- The interact target is asked for by its own unit first; the plate units
-- after it cover any other object the client shows a plate for.
local function Update()
    UpdateGate()
    if ns.db.objects then
        ShowOn("softinteract")
        for i = 1, 40 do ShowOn("nameplate" .. i) end
    end
    for _, h in pairs(holders) do
        if not h.used and h.effect then h.effect:Stop() end
        h.used = false
    end
end

--------------------------------------------------------------------------------
-- On and off

local events = CreateFrame("Frame")
local ticker

local function Apply()
    if ns.db.objects then
        events:RegisterEvent("NAME_PLATE_UNIT_ADDED")
        events:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
        -- pcall: registering an event a client doesn't know raises an error.
        for _, e in ipairs({ "PLAYER_SOFT_INTERACT_CHANGED", "GAME_PAD_CONNECTED", "GAME_PAD_DISCONNECTED" }) do
            pcall(events.RegisterEvent, events, e)
        end
        events:RegisterEvent("PLAYER_REGEN_DISABLED")
        ticker = ticker or C_Timer.NewTicker(TICK, Update)
    else
        events:UnregisterAllEvents()
        if ticker then ticker:Cancel(); ticker = nil end
    end
    Update()
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        Apply()
    elseif event == "PLAYER_REGEN_DISABLED" then
        SetGate(false)  -- the last moment before combat locks settings
    elseif event == "GAME_PAD_CONNECTED" or event == "GAME_PAD_DISCONNECTED" then
        ns.UpdatePinning()
        Update()
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        C_Timer.After(0, Update)  -- the unit still exists while this event runs
    else
        Update()
    end
end)

local function SetOn(on)
    ns.db.objects = on
    ns.UpdatePinning()
    Apply()
    ns.Refresh()
    if InCombatLockdown() then
        ns.Print("Game settings can't change in combat, so this takes full effect when combat ends.")
    end
    if on and PadConnected() then
        ns.Print("Objects can't be marked while a controller is connected.")
    end
end

ns.RegisterCommand("objects", function(rest)
    rest = rest:lower()
    if rest ~= "" and rest ~= "on" and rest ~= "off" then
        ns.Print("Usage: /npcsonar objects [on | off]")
        return
    end
    local on = rest == "on" or (rest == "" and not ns.db.objects)
    SetOn(on)
    ns.Print("Marking world objects is " .. (on and "on." or "off."))
end)

-- The cursor names are what KindOf goes by, so a wrong colour can be reported.
ns.RegisterDebug(function()
    ns.Print(("world objects: %s, controller=%s"):format(ns.db.objects and "on" or "off", tostring(PadConnected())))
    for _, name in ipairs({ "SoftTargetInteract", "SoftTargetIconGameObject", "SoftTargetNameplateInteract",
            "SoftTargetInteractRange" }) do
        ns.Print(("  %s = %s"):format(name, tostring(ns.ReadCVar(name))))
    end
    local function Line(unit)
        if not ns.IsGameObject(unit) then return false end
        local has, atlas, file = CursorOf(unit)
        local okPlate, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
        ns.Print(("%s: object=%s cursor=%s atlas=%s file=%s kind=%s plate=%s"):format(
            unit, tostring(ns.Clean(UnitName(unit))), tostring(has), tostring(atlas), tostring(file),
            tostring(KindOf(unit, atlas, file)), tostring(okPlate and plate ~= nil)))
        return true
    end
    local any = Line("softinteract")
    for i = 1, 40 do any = Line("nameplate" .. i) or any end
    if not any then ns.Print("No object in reach. Stand next to one and run it again.") end
end)

--------------------------------------------------------------------------------
-- Objects tab

-- The tallest effects (beam, arrow) are cut off at the top at the largest sizes.
-- Accepted: a box that fits them would be mostly empty for the rest.
local PREVIEW_H    = 200
local PREVIEW_DROP = 20    -- below the middle: most effects reach up from the object
local onToggle, colorToggle, effectStepper, sizeStepper, heightStepper, preview

local function Build(page, width)
    local y = 0
    onToggle = S.Toggle(page, "Mark objects you can use", SetOn)
    onToggle:SetPoint("TOPLEFT", 0, y)
    S.Tooltip(onToggle, "Puts an effect on ore, herbs, chests, quest objects and\n"
        .. "other things you can click, when you are close to them. The\n"
        .. "game points out one object at a time. Works without a scan.\n"
        .. "Changes the game's Interact key settings while it is on (it\n"
        .. "picks things further away and beside you) and puts yours back\n"
        .. "when you turn it off. Not while a controller is connected.")
    y = y - 18 - 8

    colorToggle = S.Toggle(page, "Colour by kind of object", function(on)
        ns.db.objectColors = on
        Update()
        ns.Refresh()
    end)
    colorToggle:SetPoint("TOPLEFT", 0, y)
    S.Tooltip(colorToggle, "Quest objects yellow, ore orange, herbs green, chests and\n"
        .. "other loot purple, the rest sonar blue. Off, all are blue.")
    y = y - 18 - 14

    local effectCap = S.Caption(page, "Effect")
    effectCap:SetPoint("TOPLEFT", 0, y)
    effectStepper = S.Stepper(page, width, function(delta)
        local ids = {}
        for i, s in ipairs(ns.effectStyles) do ids[i] = s.id end
        if #ids == 0 then return end
        ns.StepSetting("objectEffect", ids, delta)
        Update()
    end, "What marks the object. Speed and brightness are on the Effects\n"
        .. "tab, and so is the number of rings for the sonar ripple.")
    effectStepper:SetPoint("TOPLEFT", 0, y - 14)
    y = y - 40 - 8

    local half = (width - 8) / 2
    local cap = S.Caption(page, "Size")
    cap:SetPoint("TOPLEFT", 0, y)
    sizeStepper = S.Stepper(page, half, function(delta)
        ns.StepSetting("objectScale", SCALES, delta)
        Update()
    end)
    sizeStepper:SetPoint("TOPLEFT", 0, y - 14)

    local heightCap = S.Caption(page, "Height")
    heightCap:SetPoint("TOPLEFT", half + 8, y)
    heightStepper = S.Stepper(page, half, function(delta)
        ns.StepSetting("objectOffset", OFFSETS, delta)
        Update()
    end, "Moves the effect down (<) or up (>). Stand next to an object\n"
        .. "and step until it sits right; the preview doesn't show it.\n"
        .. "The game floats its marker higher above some objects than\n"
        .. "others, so no height fits all of them.")
    heightStepper:SetPoint("TOPLEFT", half + 8, y - 14)
    y = y - 40 - 12

    local box = CreateFrame("Frame", nil, page, "BackdropTemplate")
    box:SetPoint("TOPLEFT", 0, y)
    box:SetSize(width, PREVIEW_H)
    box:SetClipsChildren(true)
    S.Backdrop(box, C.panel)
    preview = CreateFrame("Frame", nil, box)
    preview:SetSize(BASE_SIZE, BASE_SIZE)
    preview:SetPoint("CENTER", 0, -PREVIEW_DROP)
    local icon = preview:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexture("Interface\\Icons\\INV_Ore_Copper_01")
    y = y - PREVIEW_H

    return -y
end

local function Refresh()
    onToggle:SetChecked(ns.db.objects)
    colorToggle:SetChecked(ns.db.objectColors)
    sizeStepper.label:SetText(("%d%%"):format(ns.db.objectScale * 100))
    heightStepper.label:SetText(("%+d px"):format(ns.db.objectOffset))
    local style = StyleNow()
    effectStepper.label:SetText(style and style.label or "None")
    PlayOn(preview, ns.db.objectColors and COLORS.ore or ns.PING_COLOR)
end

ns.RegisterTab({ title = "Objects", build = Build, refresh = Refresh })
