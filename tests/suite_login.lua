-- Pin.lua around login and logout: the player's own values must survive.
-- Starts with a backup left by a logout whose restore was refused, and the
-- objects option off, so the login pass has to put the value back.
local ns = ...
NpcSonarDB = { markObjects = false, pinBackup = { SoftTargetInteract = { old = "0", set = "3" } } }
cvars.SoftTargetInteract = "3"
Fire("ADDON_LOADED", "NpcSonar")
Fire("VARIABLES_LOADED")
Fire("PLAYER_LOGIN")
check("a leftover change is put back at login", cvars.SoftTargetInteract == "0")
cvars.SoftTargetInteract = "3"   -- the server's copy, saved while ours was set
combat = true
RunLater()
combat = false
Fire("PLAYER_REGEN_ENABLED")
check("and again when the server sends it back, after combat", cvars.SoftTargetInteract == "0")

cvars.SoftTargetInteractRange = "10.000000"
clamp = { SoftTargetInteractRange = 20 }
SlashCmdList.NPCSONAR("objects on")
Fire("VARIABLES_LOADED")
check("a clamped value is kept", cvars.SoftTargetInteractRange == "20")
SlashCmdList.NPCSONAR("objects off")
check("and the original comes back", tonumber(cvars.SoftTargetInteractRange) == 10)

SlashCmdList.NPCSONAR("objects on")
refuse = true
Fire("PLAYER_LOGOUT")
check("a refused restore at logout keeps the backup",
    cvars.SoftTargetInteract == "3" and ns.db.pinBackup.SoftTargetInteract.old == "0")
