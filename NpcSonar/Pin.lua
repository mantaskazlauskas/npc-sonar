--------------------------------------------------------------------------------
-- NPC Sonar -- game settings the addon changes and puts back
--
-- Two options here change console variables (CVars) for the length of a scan.
-- Modules add their own with ns.RegisterCVarOption (Objects.lua), which may
-- also hold them whenever the option is on, scanning or not.
--
-- Keep target's nameplate on screen (pinTarget). Addons can't place a
-- nameplate themselves (no world-to-screen API, and NPC positions are
-- hidden), but the client can hold off-screen plates at the screen edge.
-- Which CVar does that differs by client:
--
--   Retail (Midnight)  nameplateTargetRadialPosition  1 = target only
--   Classic clients    nameplate{Other,Large}{Top,Bottom}Inset  >= 0 clamps
--                      plates that far inside the edge, -1 lets them leave
--
-- Show friendly NPC nameplates (friendlyPlates). The scan sees NPCs through
-- their nameplates, and friendly NPC plates are a separate, per-character
-- setting that is off by default (nameplateShowFriendlyNPCs). Without it a
-- friendly quest NPC is only found under the mouse or as your target.
--
-- Within each option the client is told apart by which CVar exists, not by
-- version checks (see the rule sets). A rule is skipped when the player's own
-- setting already does the job, so we never downgrade it.
--
-- The player's values are saved in NpcSonarDB.pinBackup first and put back
-- when the scan stops (unless the option is an `always` one), when the option
-- is turned off, at logout, and again at login if that failed. NpcSonarDB.pinKey
-- records which rules are in effect. A value the player changed themselves
-- meanwhile is left alone. CVars can't be changed in combat, so a change
-- requested then waits for PLAYER_REGEN_ENABLED.
--------------------------------------------------------------------------------

local _, ns = ...

local function ReadCVar(name)
    if C_CVar and C_CVar.GetCVar then return C_CVar.GetCVar(name) end
    return GetCVar(name)
end
ns.ReadCVar = ReadCVar

-- Values are compared as numbers: the client may hand "30" back as "30.000000".
local function Same(a, b)
    return a == b or (tonumber(a) ~= nil and tonumber(a) == tonumber(b))
end

-- Writes a CVar and returns what it holds afterwards, or nil when the write was
-- refused. Read back rather than trusted: a refusal can raise, return false or
-- return nothing, and the client may clamp a value.
local function WriteCVar(name, value)
    local set = (C_CVar and C_CVar.SetCVar) or SetCVar
    local ok, res = pcall(set, name, value)
    if not ok or res == false then return nil end
    return ReadCVar(name)
end

-- Whether the player's own value already does a rule's job: it lies between
-- the rule's `min` and `max` (either may be left out).
local function Satisfied(rule, value)
    local n = tonumber(value)
    return n ~= nil and n >= (rule.min or -math.huge) and n <= (rule.max or math.huge)
end

-- Each option lists sets of rules, best first. Only the first set whose lead
-- CVar exists is used: for pinTarget, the insets move every plate, so they
-- are never applied on a client that has the target-only radial setting,
-- even if it still knows the insets.
local INSET = "0.1"
local OPTIONS = {
    {
        option = "pinTarget",
        sets = {
            {
                { cvar = "nameplateTargetRadialPosition", value = "1", min = 1 },
            },
            {
                { cvar = "nameplateOtherTopInset",    value = INSET, min = 0 },
                { cvar = "nameplateOtherBottomInset", value = INSET, min = 0 },
                { cvar = "nameplateLargeTopInset",    value = INSET, min = 0 },
                { cvar = "nameplateLargeBottomInset", value = INSET, min = 0 },
            },
        },
    },
    {
        option = "friendlyPlates",
        sets = {
            {
                { cvar = "nameplateShowFriendlyNPCs", value = "1", min = 1 },
            },
        },
    },
}

-- Adds an option in the format above. `option` is the saved setting that turns
-- it on; `always = true` holds its CVars whenever it is on, not only during a
-- scan. `active` (optional) is a function that can hold the option back for
-- now; call ns.UpdatePinning when its answer changes. Register at file scope:
-- the login pass applies them.
function ns.RegisterCVarOption(def)
    OPTIONS[#OPTIONS + 1] = def
end

-- The rules wanted right now: those of every option that is on, while a scan
-- runs or when the option is an `always` one, unless its `active` says no.
-- Also returns a key naming them, to compare with what is in effect.
local function WantedRules()
    local rules, names = {}, {}
    for _, o in ipairs(OPTIONS) do
        if ns.db[o.option] and (o.always or ns.scanning)
            and (not o.active or o.active()) then
            for _, set in ipairs(o.sets) do
                if ReadCVar(set[1].cvar) ~= nil then
                    for _, r in ipairs(set) do
                        rules[#rules + 1] = r
                        names[#names + 1] = r.cvar
                    end
                    break
                end
            end
        end
    end
    table.sort(names)
    return rules, table.concat(names, ",")
end

local waiter = CreateFrame("Frame")

-- Sets one rule's CVar unless the value there already does the job, and backs
-- up what it replaced. `set` is the value as the client kept it.
local function Hold(rule, backup)
    local cur = ReadCVar(rule.cvar)
    if cur == nil or Satisfied(rule, cur) then return end
    local got = WriteCVar(rule.cvar, rule.value)
    if got ~= nil and not Same(got, cur) then
        backup[rule.cvar] = { old = cur, set = got }
    end
end

-- `held` names the CVars already wanted before this change. They are skipped:
-- if one no longer has our value, the player changed it. So is a CVar still in
-- the backup (its restore failed earlier): it is ours already, and its saved
-- original must not be replaced by our own value.
local function Apply(rules, key, held)
    local backup = ns.db.pinBackup or {}
    for _, r in ipairs(rules) do
        if not backup[r.cvar] and not held[r.cvar] then Hold(r, backup) end
    end
    ns.db.pinBackup = backup
    ns.db.pinKey = key
end

-- What was put back since login, until the settings have settled (see Settle):
-- CVar -> its backup entry. Nil afterwards.
local justRestored = {}

-- An entry is dropped once it is restored or no longer ours to restore. One
-- whose write fails stays in the backup, and so does the backup, so the next
-- UpdatePinning or login tries again. CVars named in `keep` are left as they
-- are, still backed up: the new set of rules wants them too, so turning one
-- option off mid-scan doesn't flip the other option's settings off and on.
local function Restore(keep)
    local backup = ns.db.pinBackup or {}
    for cvar, b in pairs(backup) do
        if not (keep and keep[cvar]) then
            -- Only undo our own change; a value the player set meanwhile stays.
            if not Same(ReadCVar(cvar), b.set) then
                backup[cvar] = nil
            elseif Same(WriteCVar(cvar, b.old), b.old) then
                backup[cvar] = nil
                if justRestored then justRestored[cvar] = b end
            end
        end
    end
    ns.db.pinBackup = next(backup) and backup or nil
    ns.db.pinKey = nil
end

-- Writing a CVar can fire events at once, and their handlers may call
-- UpdatePinning while a pass is still going through the backup. Such a call
-- only asks for another pass. After PLAYER_LOGOUT nothing may be set again.
local busy, again, loggingOut = false, false, false
local function Guarded(pass)
    if loggingOut then return end
    if busy then again = true; return end
    busy = true
    local ok, err = pcall(pass)
    busy = false
    if not ok then geterrorhandler()(err) end
    if again then
        again = false
        ns.UpdatePinning()
    end
end

local function UpdatePass()
    local rules, key = WantedRules()
    -- A backup without a key comes from 1.0.0, before keys; treat it as stale.
    local current = ns.db.pinKey or (ns.db.pinBackup and "?") or ""
    if key == current then return end
    if InCombatLockdown() then
        waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    local keep, held = {}, {}
    for _, r in ipairs(rules) do keep[r.cvar] = true end
    for cvar in current:gmatch("[^,]+") do held[cvar] = true end
    Restore(keep)
    if key ~= "" then Apply(rules, key, held) end
end

-- Brings the CVars in line with the scan state and the options. Called on
-- Start, Stop, option toggles, login and after combat. When what is wanted
-- changes, CVars the new rules no longer want are put back and the newly
-- wanted ones are applied, which keeps the bookkeeping to one backup.
function ns.UpdatePinning()
    Guarded(UpdatePass)
end

-- The server sends its copy of account-wide CVars around login, sometimes after
-- our login pass, and that overwrites what we set. (Found by OneForAll.) So for
-- a moment after login a value that isn't ours is the server's copy of the
-- player's setting, not a choice made just now: it becomes the backup, and our
-- value is set again. Later changes are the player's and are left alone.
-- The server's copy can also be our own value, when the restore at logout
-- failed. One we had just put back is then put back again.
local SETTLE_DELAY = 5
local lastSettle = false         -- the delay is over: this pass is the last one
local settleAfterCombat = false

local function SettlePass()
    local rules = WantedRules()
    local backup = ns.db.pinBackup or {}
    local wanted = {}
    if ns.db.pinKey then
        for _, r in ipairs(rules) do wanted[r.cvar] = true end
    end
    for cvar, b in pairs(justRestored or {}) do
        if not backup[cvar] and Same(ReadCVar(cvar), b.set)
            and (wanted[cvar] or not Same(WriteCVar(cvar, b.old), b.old)) then
            backup[cvar] = b  -- wanted again, or refused: keep the original
        end
    end
    if ns.db.pinKey then
        for _, r in ipairs(rules) do
            local b = backup[r.cvar]
            if not (b and Same(ReadCVar(r.cvar), b.set)) then Hold(r, backup) end
        end
    end
    ns.db.pinBackup = next(backup) and backup or nil
    if lastSettle then justRestored = nil end
end

local function Settle()
    if not ns.db then return end
    ns.UpdatePinning()
    if InCombatLockdown() then
        settleAfterCombat = true
        waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    settleAfterCombat = false
    Guarded(SettlePass)
end

-- PLAYER_LOGOUT (also fired by /reload) puts the player's values back before
-- the game saves its settings, so quitting mid-scan and then disabling the
-- addon can't leave them changed. The login pass retries a restore that failed
-- then (logging out in combat). A crash is not fully covered: saved variables
-- are only written at logout, so the backup is lost with it, and if the game
-- had already saved our values they then look like the player's own.
waiter:RegisterEvent("PLAYER_LOGIN")
waiter:RegisterEvent("PLAYER_LOGOUT")
waiter:RegisterEvent("VARIABLES_LOADED")
waiter:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGOUT" then
        loggingOut = true
        if ns.db.pinBackup or ns.db.pinKey then Restore() end
        return
    end
    if event == "PLAYER_REGEN_ENABLED" then
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        if settleAfterCombat then return Settle() end
    elseif event == "VARIABLES_LOADED" then
        return Settle()
    elseif event == "PLAYER_LOGIN" then
        C_Timer.After(SETTLE_DELAY, function()
            lastSettle = true
            Settle()
        end)
    end
    ns.UpdatePinning()
end)
