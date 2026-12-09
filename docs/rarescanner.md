# RareScanner link (`RareScannerLink.lua`)

NPC Sonar finds NPCs by nameplate, so within roughly 40–60 yd. Until 1.9.0 it
also had a minimap radar (`Radar.lua`): minimap vignettes matching a wanted
name were announced from far away, with an arrow, a model, the level and an
automatic waypoint. That overlapped with RareScanner, which does long-range
rare finding far more thoroughly, so the radar was removed (December 2026) and
NPC Sonar takes RareScanner's finds instead.

## What it does

When RareScanner announces a rare, treasure or event, its name is handed to
the scan with `ns.Watch(name, 15 min)` ([modules.md](modules.md)). Once the
NPC (or object) has a nameplate, it gets the marker and effect like any match.

- **No second alert.** RareScanner has already alerted. The find is still
  recorded as a sighting and added to the badge macro.
- **Starts a scan** if none is running, without the player's NPC rows (the
  same mode the automatic quest scan uses). If the player had paused the
  automatic quest scan with Stop, it stays paused: such a scan looks for the
  watched names and quests picked by hand, not the automatic ones.
- A name that is also one of the player's rows is announced as usual; when it
  dies it stops being watched, and the row follows "Stop looking for an NPC
  once it dies".
- Turning the option off forgets the names it added at once.
- **A name goes** after 15 minutes, when the NPC is seen dead, when RareScanner
  announces something in another zone (`GetRealZoneText` differs from the last
  find's), or when the player presses Stop.
- **Option:** "Mark rares RareScanner finds" on the Scan tab (`rareScanner`, on
  by default), shown only when the hook is in place.

These choices were the user's (December 2026): mark without alerting, and
drop names on death, after 15 minutes or on moving zones, so the scan doesn't
collect stale rares.

## How it hooks RareScanner

RareScanner has no API for other addons. A find that shows its alert button
goes through `RARESCANNER_BUTTON:ShowButton()` (a global frame named by
`RSConstants.RS_BUTTON_NAME`), called after it has set `button.name`,
`button.entityID` and `button.mapID` (`Core/Service/RSButtonHandler.lua`).
`hooksecurefunc(RARESCANNER_BUTTON, "ShowButton", fn)` runs after it. It
doesn't replace the method, so the secure button's click (`/targetexact`) isn't
tainted.

Checked in the installed copies: Retail 12.1.7.2, Forever 1.60.1.19,
Classic Era 1.15.9, Anniversary 2.5.6 and the Classic beta all have the same
global name and method. RareScanner loads after NPC Sonar (name order), so the
hook is tried at file scope, then on RareScanner's `ADDON_LOADED`, then at
`PLAYER_LOGIN`.

### Finds the hook doesn't see

- **RareScanner's button turned off** (its "display button" option): it still
  alerts in chat, but never calls `ShowButton`, so nothing reaches NPC Sonar.
- **Locked navigation:** with navigation arrows and "lock navigation" on, a
  find while the button is already up only joins its queue. NPC Sonar gets it
  when the player steps to it.
- **Combat:** the button can't be shown in combat, so RareScanner waits for
  combat to end; the find reaches NPC Sonar then.
- `ShowButton` also runs when the player steps through the queue with the
  arrows (an old find gets a fresh 15 minutes) and for `/rarescanner test`
  (its test NPC's name is watched; nothing matches it).

`DisplayMessages(entityID, name)`, which writes RareScanner's chat line, runs
for every find and in combat, but it was left alone: Forever's RareScanner
also calls it for "Wanted" bounty popups that aren't nearby finds, and for
pre-events it passes a formatted text ("… (pre-event)") rather than a name.

If a RareScanner update renames the button or the method, the hook quietly
isn't made, the option disappears from the window, and `/npcsonar debug` says
"RareScanner not loaded".

## Removed with the radar

The `radar`, `waypoint`, `radarPoint` and `npcInfo` saved settings (cleared by
a migration in Core), `Media/radar_arrow.tga` and `assets/make_arrow.py`.
Sightings stay: nameplate finds still record where each name was last seen,
and the Waypoint, Share and Log buttons work from those. Old sightings may
still carry the radar's `precise` flag, which nothing reads any more.
