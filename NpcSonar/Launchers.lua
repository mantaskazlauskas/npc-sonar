--------------------------------------------------------------------------------
-- NPC Sonar -- launchers: the minimap button and the addon compartment entry
--
-- Both do the same thing:
--   left-click    open or close the window
--   right-click   start or stop the scan (opens the window if no name is set)
--   hover         tooltip with the scan state
--
-- Minimap button: a LibDataBroker launcher shown through LibDBIcon-1.0, the
-- library most addons use. Button collectors (EllesmereUI's flyout, OneForAll's
-- bar, Leatrix Plus, Enhance QoL's button sink ...) look for LibDBIcon buttons
-- first and some take nothing else, and LibDBIcon follows square minimaps and
-- saves the position. A hand-made button was missed or fought over by them.
--
-- Addon compartment: registered from code rather than with the .toc's
-- AddonCompartmentFunc line, because only Retail reads that line while the
-- Classic clients that have the compartment still accept RegisterAddon. Doing
-- both would list us twice on Retail.
--------------------------------------------------------------------------------

local _, ns = ...

local ICON = "Interface\\AddOns\\NpcSonar\\Media\\sonar_search"
local DEFAULT_ANGLE = 225   -- degrees, bottom-left of the minimap

--------------------------------------------------------------------------------
-- Shared behaviour

local function OnLauncherClick(mouseButton)
    if mouseButton == "RightButton" then
        if ns.scanning then
            ns.Stop(true)
        elseif not ns.Start() then
            -- No name saved yet: open the window so there's somewhere to type
            -- one, instead of leaving only a chat message.
            if not (NpcSonarFrame and NpcSonarFrame:IsShown()) then ns.ToggleWindow() end
        end
    else
        ns.ToggleWindow()
    end
end

local function ShowTooltip(owner, anchor)
    GameTooltip:SetOwner(owner, anchor or "ANCHOR_LEFT")
    GameTooltip:SetText("NPC Sonar")
    if ns.scanning then
        GameTooltip:AddLine("Scanning for: " .. ns.NamesText(), 0.32, 0.85, 0.48, true)
    else
        GameTooltip:AddLine("Idle", 0.55, 0.57, 0.63)
    end
    GameTooltip:AddLine("Left-click: open window", 0.7, 0.7, 0.7)
    GameTooltip:AddLine(ns.scanning and "Right-click: stop scan" or "Right-click: start scan", 0.7, 0.7, 0.7)
    GameTooltip:Show()
end

--------------------------------------------------------------------------------
-- Minimap button

local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
local LDBIcon = LibStub and LibStub("LibDBIcon-1.0", true)
local NAME = "NpcSonar"   -- the LDB object name; the frame is LibDBIcon10_NpcSonar

-- LibDBIcon's saved state ({ minimapPos, hide }). The hand-made button saved
-- `minimapAngle` (degrees, same zero and direction) and `minimapHidden`; carry
-- both over once.
local function IconDb()
    local db = ns.db
    if type(db.minimapIcon) ~= "table" then
        db.minimapIcon = {
            minimapPos = db.minimapAngle or DEFAULT_ANGLE,
            hide = db.minimapHidden and true or nil,
        }
        db.minimapAngle, db.minimapHidden = nil, nil
    end
    return db.minimapIcon
end

local launcher = LDB and LDB:NewDataObject(NAME, {
    type = "launcher",
    label = "NPC Sonar",
    icon = ICON,
    OnClick = function(_, mouseButton) OnLauncherClick(mouseButton) end,
    OnEnter = function(self) ShowTooltip(self) end,
    OnLeave = function() GameTooltip:Hide() end,
})

local function RegisterMinimapButton()
    if not (launcher and LDBIcon) or LDBIcon:IsRegistered(NAME) then return end
    LDBIcon:Register(NAME, launcher, IconDb())
end

function ns.ToggleMinimapButton()
    if not (launcher and LDBIcon) then return end
    local db = IconDb()
    db.hide = not db.hide or nil
    if db.hide then LDBIcon:Hide(NAME) else LDBIcon:Show(NAME) end
    ns.Print(db.hide
        and "Minimap button hidden. Type /npcsonar minimap to show it again."
        or "Minimap button shown.")
end

--------------------------------------------------------------------------------
-- Addon compartment

local function RegisterCompartment()
    if not (AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon) then return end
    AddonCompartmentFrame:RegisterAddon({
        text = "NPC Sonar",
        icon = ICON,
        notCheckable = true,
        registerForAnyClick = true,
        func = function(_, menuInputData)
            OnLauncherClick(menuInputData and menuInputData.buttonName)
        end,
        funcOnEnter = function(button) ShowTooltip(button) end,
        funcOnLeave = function() GameTooltip:Hide() end,
    })
end

--------------------------------------------------------------------------------

-- Called by Core once the saved settings exist.
function ns.SetupLaunchers()
    RegisterMinimapButton()
    RegisterCompartment()
end
