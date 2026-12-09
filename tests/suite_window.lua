-- UI.lua: the window stays pinned by its top-left corner, so a taller or
-- shorter tab grows or shrinks it downward.
local ns = ...
NpcSonarDB = { point = { "CENTER", "CENTER", 0, 0 } }   -- saved by an older version
Fire("ADDON_LOADED", "NpcSonar")
Fire("PLAYER_LOGIN")
check("opens before the client has laid it out", Try(ns.ToggleWindow))
check("and keeps its old point until it can be read", ns.db.point[1] == "CENTER")
ns.ToggleWindow()                                       -- close
NpcSonarFrame.left, NpcSonarFrame.top = 100, 500
ns.ToggleWindow()                                       -- open again, laid out
local pt = ns.db.point
check("an old point becomes its top-left corner",
    pt[1] == "TOPLEFT" and pt[2] == "BOTTOMLEFT" and pt[3] == 100 and pt[4] == 500)
check("and the window is anchored there", NpcSonarFrame.pointY.TOPLEFT == 500)
ns.ToggleWindow()
NpcSonarFrame.top = 560                                 -- pushed up by the screen clamp
ns.ToggleWindow()
check("a later show doesn't save a clamp push", ns.db.point[4] == 500)
