-- A stub WoW client, just enough to load the addon and drive its events.
-- Frames answer any method they don't define with a do-nothing function.

FAILED = 0
function check(what, ok)
    if not ok then FAILED = FAILED + 1 end
    print((ok and "  ok    " or "  FAIL  ") .. what)
end

unpack = unpack or table.unpack
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function tContains(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end
function tDeleteItem(t, v) for i = #t, 1, -1 do if t[i] == v then table.remove(t, i) end end end
function geterrorhandler() return error end
function hooksecurefunc() end
time, date = os.time, os.date
tinsert = table.insert
function strsplit(sep, s)
    local out = {}
    for part in (s .. sep):gmatch("(.-)%" .. sep) do out[#out + 1] = part end
    return unpack(out)
end
function UnitLevel() return 10 end
function GetRealZoneText() return "Elwynn Forest" end
function GetSubZoneText() return "" end
function GetBindingKey() end
C_AddOns = { GetAddOnMetadata = function() return "test" end }

local frames = {}
local methods = {}
local function noop() end
local meta = { __index = function(_, k)
    if methods[k] then return methods[k] end
    -- Only API-style names: addon fields (f.fx, f.tex) must stay nil.
    if type(k) == "string" and k:match("^%u") and k ~= "UnitFrame" then return noop end
end }
local function New(parent)
    local f = setmetatable({ events = {}, scripts = {}, shown = true, parent = parent }, meta)
    frames[#frames + 1] = f
    return f
end
function methods:CreateTexture() return New(self) end
function methods:CreateAnimationGroup() return New(self) end
function methods:CreateAnimation() return New(self) end
function methods:CreateMaskTexture() return New(self) end
function methods:CreateFontString() return New(self) end
function methods:GetStringWidth() return 10 end
function methods:GetWidth() return 10 end
function methods:GetHeight() return 10 end
function methods:GetFrameLevel() return self.level or 1 end
-- nil until a suite sets f.left / f.top, as for a frame the client hasn't laid out
function methods:GetLeft() return self.left end
function methods:GetTop() return self.top end
function methods:SetFrameLevel(l) self.level = l end
function methods:GetText() return "" end
function methods:GetParent() return self.parent end
function methods:GetChildren() end
function methods:SetPoint(p, _, _, _, y) self.pointY = self.pointY or {}; self.pointY[p] = y end
function methods:Show() self.shown = true end
function methods:Hide() self.shown = false end
function methods:SetShown(v) self.shown = v and true or false end
function methods:IsShown() return self.shown end
function methods:SetVertexColor(r, g, b) self.rgb = { r, g, b } end
function methods:SetAlpha(a) self.alpha = a end
function methods:RegisterEvent(e) self.events[e] = true end
function methods:UnregisterEvent(e) self.events[e] = nil end
function methods:UnregisterAllEvents() self.events = {} end
function methods:SetScript(k, fn) self.scripts[k] = fn end
function methods:GetScript(k) return self.scripts[k] end
function methods:GetAtlas() return self.atlas end
function methods:GetTexture() return self.file end
function CreateFrame(_, name, parent)
    local f = New(parent)
    if name then _G[name] = f end
    return f
end
UIParent, Minimap, GameTooltip = New(), New(), New()
function GameTooltip_Hide() end

function Fire(event, ...)
    for i = 1, #frames do
        local f = frames[i]
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end

chat = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) chat[#chat + 1] = m end }
SlashCmdList, SOUNDKIT, UISpecialFrames, StaticPopupDialogs = {}, {}, {}, {}
STANDARD_TEXT_FONT = "font"

tickers = {}
later = {}  -- functions given to C_Timer.After with a delay
function RunLater() local fns = later; later = {}; for _, fn in ipairs(fns) do fn() end end
C_Timer = {
    After = function(delay, fn)
        if delay == 0 then fn() else later[#later + 1] = fn end
    end,
    NewTicker = function(_, fn)
        local t = { fn = fn }
        function t:Cancel() tickers[self] = nil end
        tickers[t] = true
        return t
    end,
}
function Tick() for t in pairs(tickers) do t.fn() end end

combat = false
function InCombatLockdown() return combat end
function GetTime() return 100 end
function GetBuildInfo() return "12.1.7", "71319", "", 120107 end
function IsInInstance() return false, "none" end

cvars = {
    SoftTargetInteract = "1", SoftTargetIconGameObject = "0", SoftTargetLowPriorityIcons = "0",
    SoftTargetInteractArc = "0", SoftTargetInteractRange = "45",
    SoftTargetInteractOnlyInRange = "1", SoftTargetNameplateInteract = "0", GamePadEnable = "1",
    nameplateShowFriendlyNPCs = "0", nameplateTargetRadialPosition = "0", nameplateShowEnemies = "1",
}
C_CVar = {
    GetCVar = function(n) return cvars[n] end,
    GetCVarBool = function(n) return cvars[n] == "1" end,
    SetCVar = function(n, v)
        if refuse then return nil end           -- a refusal that doesn't say so
        assert(not combat, "CVar written in combat")
        if clamp and clamp[n] then v = math.min(tonumber(v), clamp[n]) end
        cvars[n] = tostring(v)
        if onWrite then onWrite(n) end           -- events the client fires at once
        return true
    end,
}

-- units[token] = { name, object = bool, cursor = atlas, plate = frame }
units = {}
local function U(u) return units[u] or {} end
function UnitExists(u) return units[u] ~= nil end
function UnitName(u) return U(u).name end
function UnitGUID(u) return U(u).name and ("guid-" .. U(u).name) end
function UnitIsPlayer() return false end
function UnitIsDead() return false end
function UnitIsTapDenied() return false end
function UnitIsUnit(a, b) return units[a] ~= nil and units[a] == units[b] end
function UnitIsGameObject(u) return U(u).object == true end
function SetUnitCursorTexture(tex, u)
    tex.atlas, tex.file = U(u).cursor, U(u).file
    return (U(u).cursor or U(u).file) ~= nil
end
C_QuestLog = { UnitIsRelatedToActiveQuest = function(u) return U(u).quest == true end }
-- As OneForAll found on the real client: the interact target only has a plate
-- while SoftTargetNameplateInteract is on.
C_NamePlate = { GetNamePlateForUnit = function(u)
    if u == "softinteract" and cvars.SoftTargetNameplateInteract ~= "1" then return nil end
    return U(u).plate
end }
pads = {}
C_GamePad = { GetAllDeviceIDs = function() return pads end }
local fileIDs = { ["Interface\\Cursor\\UnableMine"] = 4321 }
function GetFileIDFromPath(p) return fileIDs[p] end
C_Map = {}

function NewPlate() return New() end

-- The effect playing on a plate: its colour, the effect, and how many play.
function RingOn(plate)
    local found, n = nil, 0
    for _, f in ipairs(frames) do
        if f.parent == plate and f.shown then
            -- Objects.lua's holder keeps every effect it has played. The scan's
            -- overlay has a ripple, and a holder like that for the others.
            local all = { f.fx and f.fx.ripple }
            for _, fx in pairs(f.effects or f.fx and f.fx.holder.effects or {}) do all[#all + 1] = fx end
            for _, fx in ipairs(all) do
                if fx.playing then found, n = found or fx, n + 1 end
            end
        end
    end
    return found and found.color, found, n
end

-- Whether the scan's marker icon shows on a plate (Core's overlay texture).
function MarkerOn(plate)
    for _, f in ipairs(frames) do
        if f.parent == plate and f.shown and f.tex then return f.tex.shown end
    end
    return false
end

-- pcall that prints the error, so a failed check says why.
function Try(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then print("  " .. tostring(err)) end
    return ok
end
