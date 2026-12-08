--------------------------------------------------------------------------------
-- NPC Sonar -- nameplate effects
--
-- What draws attention to a matched NPC: the sonar ripple, or any other
-- registered effect (ns.effectStyles). And the window's Effects tab that
-- configures it (with a live preview), along with the marker's size and height,
-- which Core owns.
--
-- Core asks for one effect per nameplate overlay through ns.NewPlateEffect and
-- calls :PlayOnPlate / :Stop on it; it knows nothing else about the effect.
-- The ripple is also registered as an effect itself, for world objects.
-- Removing this file from the .toc leaves plates with their marker and no
-- effect, and the window without the Effects tab. The marker size and height
-- (Core's settings) then keep their saved values but have no control left.
-- Design and settings: docs/nameplate-effects.md.
--------------------------------------------------------------------------------

local _, ns = ...
local S = ns.Style
local C = S.C

--------------------------------------------------------------------------------
-- Settings, each with the values the tab steps through. Core fills and
-- checks them at load (ns.RegisterSetting).

local MODES       = { "bar", "marker", "off" }
local SIZES       = { 0.5, 0.75, 1, 1.25, 1.5, 2, 2.5 }
local SPEEDS      = { 0.5, 0.75, 1, 1.25, 1.5, 2 }
local RING_COUNTS = { 1, 2, 3, 4 }
local THICKNESSES = { 1, 2, 3, 4 }
local BRIGHTNESS  = { 0.3, 0.5, 0.7, 0.9, 1 }
local HEIGHTS     = {}  -- px up (+) or down (-) from the default spot
for v = -200, 100, 10 do HEIGHTS[#HEIGHTS + 1] = v end

local DEFAULTS = {
    npcEffect         = "ripple",  -- an effect's id; not checked at load, ns.EffectStyle falls back
    npcEffectOffset   = 0,      -- height of every effect but the ripple
    rippleMode        = "bar",  -- around the health bar, around the marker, or none
    pingSize          = 1,      -- how far rings spread; the key predates this module, kept so saved sizes carry over
    rippleSpeed       = 1,      -- multiplies the ping rate
    rippleRings       = 2,      -- rings in flight at once, evenly staggered
    rippleThickness   = 2,      -- px, health-bar rings only (the marker ring is a texture)
    rippleAlpha       = 0.9,    -- a ring's opacity as it starts
    rippleMarkerColor = true,   -- names with their own {tag} ripple in that marker's colour
}
local ALLOWED = {
    npcEffectOffset = HEIGHTS,
    rippleMode = MODES, pingSize = SIZES, rippleSpeed = SPEEDS, rippleRings = RING_COUNTS,
    rippleThickness = THICKNESSES, rippleAlpha = BRIGHTNESS, rippleMarkerColor = { true, false },
}
for key, default in pairs(DEFAULTS) do
    ns.RegisterSetting(key, default, ALLOWED[key])
end

--------------------------------------------------------------------------------
-- The ripple. Rings expand and fade on a loop: each lives DURATION of every
-- PERIOD, and ring i starts (i-1)/n of a period after the first, so the
-- pings are evenly spaced and may overlap. Both values are divided by the
-- speed setting.
--
-- Everything is driven from one OnUpdate per ripple rather than Animation
-- groups, for two reasons:
--  * Health-bar rings are rectangles that must grow by the same number of
--    pixels on every edge. A Scale animation scales by a factor, which on a
--    wide, flat bar moves the left and right edges much farther than the
--    top and bottom, and thickens the lines as they grow.
--  * Ring count and speed are settings. With animation groups each change
--    meant rebuilding them and restaggering their start timers; here the
--    next frame simply uses the new values.
-- The driver is a child of the overlay, so it stops while the plate (or the
-- preview) is hidden.

local DURATION     = 1.2                 -- one ring's expand-and-fade at 100% speed
local PERIOD       = 1.6                 -- time between pings of one ring at 100% speed
local BAR_SPREAD   = 10                  -- px a health-bar ring travels at 100% size
local CIRCLE_SCALE = { 0.6, 2.4 }        -- marker ring, relative to marker size * ripple size
local RING_TEXTURE = "Interface\\AddOns\\NpcSonar\\Media\\ping_ring"  -- assets/make_ring.py

assert(PERIOD >= DURATION, "PERIOD must cover DURATION")

-- The health bar shown on a nameplate, whoever draws it.
--
-- Blizzard's is plate.UnitFrame.healthBar (its alias for
-- UnitFrame.HealthBarsContainer.healthBar on Retail and every Classic client).
-- Nameplate addons hide that frame and attach their own as a child of the
-- plate, under their own key, so after Blizzard's each child of the plate is
-- tried under the keys addons use:
--   EllesmereUINameplates  child.health (EUI_Nameplates_PlatePool.lua)
--   Plater                 child.healthBar (plate.unitFrame)
--   ElvUI (oUF)            child.Health
--   KuiNameplates          child.HealthBar (plate.kui)
-- A bar only counts when it is a StatusBar that is shown and not faded out:
-- addons and name-only modes often hide Blizzard's bar with alpha 0 instead
-- of Hide(), and a ripple around that would ring nothing.
-- Nil when no bar is found (name-only friendly plates, an addon using other
-- keys); the ripple then rings the marker. pcall guards forbidden plates and
-- script nameplates.
local BAR_KEYS = { "healthBar", "health", "Health", "HealthBar" }

local issecretvalue = issecretvalue

local function Secret(v) return issecretvalue ~= nil and issecretvalue(v) end

-- Fails open: inside Midnight instances GetObjectType, IsVisible and GetAlpha
-- on nameplate frames may answer with secrets, and testing one throws, which
-- would drop the bar in exactly the content that matters. An answer we can't
-- read lets the bar through; only a readable "no" rejects it.
--
-- "Faded out" is read from GetAlpha on the bar and each parent up to (not
-- including) the plate, never from GetEffectiveAlpha. EllesmereUI drives its
-- plate's alpha with SetAlphaFromBoolean during casts, which makes the
-- effective alpha of everything on the plate secret -- Blizzard's bar too,
-- which Ellesmere has faded to 0 on its UnitFrame. Failing open on that would
-- pick the invisible Blizzard bar mid-cast and switch back after, restarting
-- the ripple on every cast. The plate's own alpha never enters the decision,
-- and the UnitFrame's readable 0 still rejects Blizzard's bar.
local MAX_DEPTH = 6

local function FadedOut(f, plate)
    for _ = 1, MAX_DEPTH do
        if f == nil or f == plate then return false end
        local a = f:GetAlpha()
        if not Secret(a) and a ~= nil and a <= 0 then return true end
        local parent = f:GetParent()
        if Secret(parent) then return false end
        f = parent
    end
    return false
end

local function IsShownBar(f, plate)
    if type(f) ~= "table" or not f.GetObjectType then return false end
    local kind = f:GetObjectType()
    if not Secret(kind) and kind ~= "StatusBar" then return false end
    local vis = f:IsVisible()
    if not Secret(vis) and not vis then return false end
    return not FadedOut(f, plate)
end

-- Each candidate is checked in its own pcall, so one frame that errors
-- (forbidden, or an odd secret) doesn't hide the ones after it.
local function ShownBar(f, plate)
    local ok, yes = pcall(IsShownBar, f, plate)
    return ok and yes and f or nil
end

local function HealthBarOf(plate)
    local ok, blizz = pcall(function() return plate.UnitFrame and plate.UnitFrame.healthBar end)
    local bar = ok and ShownBar(blizz, plate)
    if bar then return bar end
    local okKids, kids = pcall(function() return { plate:GetChildren() } end)
    if not okKids then return nil end
    for _, child in ipairs(kids) do
        for _, key in ipairs(BAR_KEYS) do
            local okKey, f = pcall(function() return child[key] end)
            bar = okKey and ShownBar(f, plate)
            if bar then return bar end
        end
    end
    return nil
end

-- Lays a rectangle ring's four edges out at `th` px. Top and bottom span the
-- full width; left and right fit between them, so the corners aren't drawn
-- twice (ADD blending would make them brighter).
-- Every edge is defined by two anchors, never anchor plus size: inside the
-- nameplate's restricted subtree, regions sized with SetSize/SetHeight are
-- seen drawing displaced from their anchor, while rects fully defined by
-- anchors draw exactly (found by EllesmereUINameplates).
local function LayoutEdges(ring, th)
    local top, bottom, left, right = unpack(ring.edges)
    for _, e in ipairs(ring.edges) do e:ClearAllPoints() end
    top:SetPoint("TOPLEFT", ring, "TOPLEFT");              top:SetPoint("BOTTOMRIGHT", ring, "TOPRIGHT", 0, -th)
    bottom:SetPoint("TOPLEFT", ring, "BOTTOMLEFT", 0, th); bottom:SetPoint("BOTTOMRIGHT", ring, "BOTTOMRIGHT")
    left:SetPoint("TOPLEFT", ring, "TOPLEFT", 0, -th);     left:SetPoint("BOTTOMRIGHT", ring, "BOTTOMLEFT", th, th)
    right:SetPoint("TOPLEFT", ring, "TOPRIGHT", -th, -th); right:SetPoint("BOTTOMRIGHT", ring, "BOTTOMRIGHT", 0, th)
    ring.th = th
end

local Ripple = {}
Ripple.__index = Ripple

-- `owner` is the marker frame: marker rings are drawn behind its icon, and
-- everything hides with it.
local function NewRipple(owner)
    local r = setmetatable({ owner = owner, circles = {}, rects = {}, t = 0 }, Ripple)
    r.driver = ns.NewDriver(owner, r)
    return r
end

function Ripple:NewCircle()
    local t = self.owner:CreateTexture(nil, "BACKGROUND")
    t:SetTexture(RING_TEXTURE)
    t:SetBlendMode("ADD")
    t:SetAlpha(0)
    t.tinted = { t }
    return t
end

function Ripple:NewRect()
    local ring = CreateFrame("Frame", nil, self.owner)
    ring.edges = {}
    for i = 1, 4 do
        local t = ring:CreateTexture(nil, "BACKGROUND")
        t:SetColorTexture(1, 1, 1)
        t:SetBlendMode("ADD")
        ring.edges[i] = t
    end
    ring.tinted = ring.edges
    ring:SetAlpha(0)
    return ring
end

-- The overlay sits low in the plate, while the health bar is nested a few
-- frames deep and would draw over a ring at its brightest, when it still lies
-- on the bar's outline. Rings are lifted just above the bar, and the marker
-- (the owner) one above them, so a wide ripple passing the marker doesn't
-- brighten its icon. The owner goes first: rings are its children, and their
-- levels are set after it so they end up where they should.
-- A level that can't be read (a secret number throws on arithmetic) leaves
-- the levels as they are.
function Ripple:LiftRects()
    local ok, level = pcall(self.bar.GetFrameLevel, self.bar)
    if not ok or type(level) ~= "number" or Secret(level) then
        self.level = nil
        return
    end
    self.level = level + 1
    self.owner:SetFrameLevel(self.level + 1)
    for _, ring in ipairs(self.rects) do ring:SetFrameLevel(self.level) end
end

-- Meant to be called on every scan tick: a ripple already playing the same
-- way carries on, and only its colour and size are updated.
-- `base` is a round ring's size in px before it grows; nil follows the marker.
function Ripple:Begin(bar, color, base)
    self.color, self.base = color, base
    local kind = bar and "rect" or "circle"
    -- Playing state is kept in Lua, not read back from the driver: getters
    -- on frames anchored into the nameplate tree can answer with secrets.
    if kind ~= self.kind or bar ~= self.bar or not self.playing then
        self:Stop()
        self.kind, self.bar, self.t = kind, bar, 0
        if bar then self:LiftRects() end
        self.playing = true
        self.driver:Show()
    end
end

-- Plays around `bar` (a frame) when the mode is "bar" and there is one, else
-- behind the marker. Returns whether it plays (false when the mode is "off").
function Ripple:Play(bar, color)
    local mode = ns.db.rippleMode
    if mode == "off" then
        self:Stop()
        return false
    end
    if mode ~= "bar" then bar = nil end
    self:Begin(bar, ns.db.rippleMarkerColor and color or ns.PING_COLOR)
    return true
end

-- Round rings centred on the owner, `size` px before they grow. For things
-- with no health bar or marker: the "Ripple around", "Ripple size" and colour
-- settings are about those, so only speed, ring count and brightness apply.
function Ripple:PlayAround(size, color)
    self:Begin(nil, color, size)
end

function Ripple:Stop()
    self.playing = false
    self.driver:Hide()
    for _, c in ipairs(self.circles) do c:SetAlpha(0) end
    -- Rect rings let go of the old bar. Update moves one anchor at a time, so
    -- a ring still holding BOTTOMRIGHT on the last bar would, for a moment,
    -- hang between two bars. EllesmereUI pools its plates, so that bar may by
    -- now sit on another nameplate, and the client refuses ("SetPoint would
    -- result in anchor family connection") without throwing: the pcall
    -- latch never sees it and it repeats every frame.
    for _, r in ipairs(self.rects) do
        r:SetAlpha(0)
        r:ClearAllPoints()
    end
    self.kind, self.bar = nil, nil
end

-- Colours a ring's textures (ring.tinted), only when the colour changed.
local function Tint(ring, color)
    if ring.color == color then return end
    for _, t in ipairs(ring.tinted) do t:SetVertexColor(color[1], color[2], color[3]) end
    ring.color = color
end

function Ripple:Update(elapsed)
    local db = ns.db
    self.t = self.t + elapsed
    local period, duration = PERIOD / db.rippleSpeed, DURATION / db.rippleSpeed
    local n = db.rippleRings
    local rect = self.kind == "rect"
    local rings = rect and self.rects or self.circles
    for i = 1, math.max(n, #rings) do
        local ring = rings[i]
        if i > n then
            ring:SetAlpha(0)  -- left over from a higher ring count
        else
            if not ring then
                ring = rect and self:NewRect() or self:NewCircle()
                rings[i] = ring
                if rect and self.level then ring:SetFrameLevel(self.level) end
            end
            local phase = self.t - (i - 1) * period / n
            local p = phase >= 0 and (phase % period) / duration or 1
            if p >= 1 then
                ring:SetAlpha(0)  -- before its first ping, or between pings
            else
                local e = 1 - (1 - p) ^ 2  -- ease out
                if rect then
                    if ring.th ~= db.rippleThickness then LayoutEdges(ring, db.rippleThickness) end
                    Tint(ring, self.color)
                    local d = BAR_SPREAD * db.pingSize * e
                    ring:SetPoint("TOPLEFT", self.bar, "TOPLEFT", -d, d)
                    ring:SetPoint("BOTTOMRIGHT", self.bar, "BOTTOMRIGHT", d, -d)
                else
                    Tint(ring, self.color)
                    -- The marker's size comes from the settings, never from
                    -- GetWidth: measuring a frame anchored into a nameplate
                    -- raises "Can't measure restricted regions" in instances.
                    -- Two anchors rather than CENTER + SetSize, for the same
                    -- displacement reason as the edges above.
                    local base = self.base or ns.OVERLAY_SIZE * (db.markerScale or 1) * db.pingSize
                    local half = base * (CIRCLE_SCALE[1] + (CIRCLE_SCALE[2] - CIRCLE_SCALE[1]) * e) / 2
                    ring:SetPoint("TOPLEFT", self.owner, "CENTER", -half, half)
                    ring:SetPoint("BOTTOMRIGHT", self.owner, "CENTER", half, -half)
                end
                ring:SetAlpha(db.rippleAlpha * (1 - p))
            end
        end
    end
end

--------------------------------------------------------------------------------
-- The effect on one nameplate overlay: the ripple, or the chosen other effect.
-- Only the ripple can follow the health bar or sit behind the marker. The others
-- draw around a point, which is put below the plate, on the NPC itself. Tall ones
-- (beam, arrow) and large sizes still reach the plate, so they are drawn behind it.

local NPC_SIZE = 36   -- px at 100%, the same as world objects at their default size
-- px below the plate's centre: enough for the scope to clear the health bar at
-- 100%. How far the plate floats above the NPC's middle depends on its size and
-- the camera, and addons can't measure it, hence the npcEffectOffset setting.
local NPC_DROP = 70
local BEHIND   = 0    -- frame level under the plate's health bar and the marker

local PlateEffect = {}
PlateEffect.__index = PlateEffect

function ns.NewPlateEffect(owner)
    return setmetatable({
        ripple = NewRipple(owner),
        holder = CreateFrame("Frame", nil, owner),  -- what the other effects draw around
    }, PlateEffect)
end

local function IsRipple() return ns.EffectStyle(ns.db.npcEffect).id == "ripple" end

-- `plate` is what the height is measured from, `bar` the health bar, if any, and
-- `level` the frame level for effects other than the ripple.
-- Meant to be called on every scan tick. Returns whether anything plays.
function PlateEffect:Play(plate, bar, color, level)
    local h = self.holder
    if IsRipple() then
        if h.effect then h.effect:Stop() end
        return self.ripple:Play(bar, color)
    end
    if self.ripple.playing then self.ripple:Stop() end
    local y = ns.db.npcEffectOffset - NPC_DROP
    if h.y ~= y then
        h.y = y
        -- Two anchors, not one plus a size: see docs/nameplate-effects.md.
        local half = NPC_SIZE / 2
        h:SetPoint("TOPLEFT", plate, "CENTER", -half, y + half)
        h:SetPoint("BOTTOMRIGHT", plate, "CENTER", half, y - half)
    end
    -- Every time: the ripple raises the overlay (LiftRects), and this frame with
    -- it, so the layer would depend on what the plate showed before.
    h:SetFrameLevel(level)
    ns.PlayEffect(h, ns.db.npcEffect, NPC_SIZE * ns.db.pingSize,
        ns.db.rippleMarkerColor and color or ns.PING_COLOR)
    return true
end

function PlateEffect:PlayOnPlate(plate, color)
    return self:Play(plate, HealthBarOf(plate), color, BEHIND)
end

function PlateEffect:Stop()
    self.ripple:Stop()
    if self.holder.effect then self.holder.effect:Stop() end
end

--------------------------------------------------------------------------------
-- Effects tab. Every change is saved at once and shows in the preview on the
-- next frame; matched plates pick it up on the next scan tick.

local MODE_LABELS = { bar = "Health bar", marker = "Marker", off = "Off" }
-- With the ripple, tall enough for the largest marker (2x) at its highest (+60 px)
-- over the bar. With other effects a large or high marker and a low or large
-- effect are cut off. Accepted: a box that fits them all would be mostly empty.
local PREVIEW_H   = 170
-- Where the bar sits in the preview, px from the bottom: low for the ripple, to
-- leave room for a high marker; higher for effects that go below the bar.
local BAR_Y_RIPPLE, BAR_Y_OTHER = 22, 115

local function Percent(v) return ("%d%%"):format(math.floor(v * 100 + 0.5)) end
local function Px(v) return ("%d px"):format(v) end
local function Offset(v) return ("%+d px"):format(v) end

local steppers = {}
local preview, previewBar, previewMarker, previewIcon, colorToggle, effectStepper

-- A caption and a < value > stepper at (x, y) on `page`. `needs` returns
-- false when the setting does nothing right now (greys the arrows out). Set
-- `showIf` on the result to a function to hide it instead, when two share a spot.
local function Stepper(page, x, y, width, caption, key, values, format, tooltip, needs)
    local cap = S.Caption(page, caption)
    cap:SetPoint("TOPLEFT", x, y)
    local st = S.Stepper(page, width, function(delta) ns.StepSetting(key, values, delta) end, tooltip)
    st:SetPoint("TOPLEFT", x, y - 14)
    st.cap, st.key, st.format, st.needs = cap, key, format, needs
    steppers[#steppers + 1] = st
    return st
end

local function NotRipple() return not IsRipple() end
local function EffectOn() return ns.db.rippleMode ~= "off" or not IsRipple() end
local function BarRipple() return ns.db.rippleMode == "bar" and IsRipple() end

local function Build(page, width)
    local half = (width - 8) / 2
    local y = 0

    -- Preview: a stand-in health bar with the default marker over it, running
    -- the same ripple code as the plates. Clipped, so the largest settings
    -- don't spill over the controls below.
    local cap = S.Caption(page, "Preview")
    cap:SetPoint("TOPLEFT", 0, y)
    y = y - 14
    preview = CreateFrame("Frame", nil, page, "BackdropTemplate")
    preview:SetPoint("TOPLEFT", 0, y)
    preview:SetSize(width, PREVIEW_H)
    preview:SetClipsChildren(true)
    S.Backdrop(preview, C.panel)
    y = y - PREVIEW_H - 12

    previewBar = CreateFrame("Frame", nil, preview, "BackdropTemplate")
    previewBar:SetSize(130, 10)
    S.Backdrop(previewBar, { 0.05, 0.05, 0.05, 1 }, { 0, 0, 0, 1 })
    local fill = previewBar:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMLEFT", 1, 1)
    fill:SetWidth(128 * 0.7)
    fill:SetColorTexture(0.80, 0.12, 0.10, 1)

    previewMarker = CreateFrame("Frame", nil, preview)
    previewIcon = previewMarker:CreateTexture(nil, "OVERLAY")
    previewIcon:SetAllPoints()
    previewMarker.fx = ns.NewPlateEffect(previewMarker)

    -- Effect --------------------------------------------------------------------
    local effectCap = S.Caption(page, "Effect on NPCs")
    effectCap:SetPoint("TOPLEFT", 0, y)
    effectStepper = S.Stepper(page, width, function(delta) ns.StepEffect("npcEffect", delta) end,
        "What draws attention to a matching NPC, besides the marker.\n"
        .. "The sonar ripple goes around the health bar or the marker,\n"
        .. "the others on the NPC, below its nameplate. For no effect,\n"
        .. "pick the sonar ripple and set Ripple around to Off.\n"
        .. "World objects have their own on the Objects tab.")
    effectStepper:SetPoint("TOPLEFT", 0, y - 14)
    y = y - 40 - 8

    -- These two share a spot: each means nothing for the other's effects.
    Stepper(page, 0, y, half, "Ripple around", "rippleMode", MODES,
        function(v) return MODE_LABELS[v] end,
        "Health bar: rings spread out from the nameplate's health bar\n"
        .. "(Blizzard's, or EllesmereUI, Plater, ElvUI or Kui nameplates).\n"
        .. "Plates where none is found (name-only plates) get rings\n"
        .. "around the marker instead.\n"
        .. "Marker: rings behind the marker icon.\nOff: the marker only.").showIf = IsRipple
    Stepper(page, 0, y, half, "Effect height", "npcEffectOffset", HEIGHTS, Offset,
        "Moves the effect down (<) or up (>). The game floats nameplates\n"
        .. "higher above some NPCs than others, so no height fits all of\n"
        .. "them. Far from the middle, the preview cuts it off.").showIf = NotRipple
    Stepper(page, half + 8, y, half, "Effect size", "pingSize", SIZES, Percent,
        "How large the effect is, or how far the ripple's rings spread", EffectOn)
    y = y - 40 - 8

    -- Speed, rings and brightness stay usable whatever is chosen here: the
    -- effects on world objects use them too.
    Stepper(page, 0, y, half, "Speed", "rippleSpeed", SPEEDS, Percent,
        "How fast the effect runs, on world objects too")
    Stepper(page, half + 8, y, half, "Brightness", "rippleAlpha", BRIGHTNESS, Percent,
        "How bright the effect is, on world objects too")
    y = y - 40 - 8

    Stepper(page, 0, y, half, "Rings", "rippleRings", RING_COUNTS, tostring,
        "The sonar ripple's rings in flight at once, on world objects too")
    Stepper(page, half + 8, y, half, "Line thickness", "rippleThickness", THICKNESSES, Px,
        "Thickness of the rings around the health bar", BarRipple)
    y = y - 40 - 8

    colorToggle = S.Toggle(page, "Colour effect by the NPC's own marker", function(on)
        ns.db.rippleMarkerColor = on
        ns.Refresh()
    end)
    colorToggle:SetPoint("TOPLEFT", 0, y)
    S.Tooltip(colorToggle, "Names with their own marker ({skull} etc.) get the effect in\n"
        .. "that marker's colour, so several matches stay apart. Off,\n"
        .. "every effect is sonar blue.")
    y = y - 18 - 14

    -- Marker (Core's settings) ---------------------------------------------------
    Stepper(page, 0, y, half, "Marker size", "markerScale", ns.MARKER_SCALES, Percent,
        "Size of the marker icon over the nameplate")
    Stepper(page, half + 8, y, half, "Marker height", "markerOffset", ns.MARKER_OFFSETS, Offset,
        "Moves the marker up or down from the nameplate,\n"
        .. "e.g. to clear buffs and debuffs shown above it.")
    y = y - 40 - 12

    local reset = S.Button(page, "Reset effect to defaults", width, 26)
    reset:SetPoint("TOPLEFT", 0, y)
    reset:SetScript("OnClick", function()
        for key, default in pairs(DEFAULTS) do ns.db[key] = default end
        ns.Refresh()
    end)
    y = y - 26

    return -y
end

local function Refresh()
    for _, st in ipairs(steppers) do
        st.label:SetText(st.format(ns.db[st.key]))
        local on = not st.needs or st.needs()
        st.less:SetEnabled(on)
        st.more:SetEnabled(on)
        st.label:SetTextColor(unpack(on and C.text or C.muted))
        if st.showIf then
            st:SetShown(st.showIf())
            st.cap:SetShown(st.showIf())
        end
    end
    effectStepper.label:SetText(ns.EffectStyle(ns.db.npcEffect).label)
    colorToggle:SetChecked(ns.db.rippleMarkerColor)

    previewBar:ClearAllPoints()
    previewBar:SetPoint("BOTTOM", 0, IsRipple() and BAR_Y_RIPPLE or BAR_Y_OTHER)
    local size = ns.OVERLAY_SIZE * ns.db.markerScale
    previewMarker:SetSize(size, size)
    previewMarker:ClearAllPoints()
    previewMarker:SetPoint("BOTTOM", previewBar, "TOP", 0, 6 + ns.MARKER_GAP + ns.db.markerOffset)
    previewIcon:SetTexture(ns.IconPath(ns.db.icon))
    -- The box's own level: above its background, behind the bar and marker.
    previewMarker.fx:Play(previewBar, previewBar, ns.PING_COLOR, preview:GetFrameLevel())
end

ns.RegisterEffectStyle({ id = "ripple", label = "Sonar ripple", new = NewRipple })

ns.RegisterTab({ title = "Effects", build = Build, refresh = Refresh })
