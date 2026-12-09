# Plan: what else to highlight

Status: proposal, 8 December 2026. Nothing below is built or decided. When an
item is built, move its details to the matching topic page and drop it here.

Update, 9 December 2026: the minimap radar was removed in 1.9.0; long-range
rares are left to RareScanner ([rarescanner.md](rarescanner.md)). Items below
that build on the radar (5, the radar-beacon note under 4, and question 4)
no longer apply as written.

## Recommendation

Effects on scanned NPCs (1) are built: see
[nameplate-effects.md](nameplate-effects.md). Build these next, in this order:

2. **Your target.** An effect on whatever you have targeted.
3. **Rares.** Mark any rare nearby without typing its name.
4. **Waypoint beacon.** An effect in the world where your waypoint or tracked
   quest is, even from far away.

The first two reuse nameplates we already draw on. The beacon is the only
idea that draws in the world beyond nameplate range, but needs a test in game
first.

## What limits us

An addon can only draw on something the client already gives it a frame for:

| Anchor | Covers | Limit |
| --- | --- | --- |
| Nameplates | NPCs | about 40-60 yd, and only if that kind of plate is on |
| Soft-interact plate | objects, possibly corpses and friendly NPCs | one at a time, close by, not in combat ([world-objects.md](world-objects.md)) |
| Navigation frame | the waypoint or tracked quest | one at a time |
| Minimap vignettes | rares, treasures | map position only: an arrow, not a mark in the world |
| Game settings | what the game draws itself | on or off, in the game's own style |

In Midnight instances, names and other identity details are hidden from addons.
Ideas that need no name (target, rares) have the best chance of working there.

## Ideas

Effort: S is about a session, M a few, L more. "Sure" is how sure we are that
the client allows it.

| # | Highlight | Use | Effort | Sure |
| --- | --- | --- | --- | --- |
| 2 | Your target | High | S | High |
| 3 | Rares nearby | High | S | High |
| 4 | Waypoint beacon | High | M | Medium |
| 5 | Any rare or treasure on the radar | Medium | S | Retail high, others unknown |
| 6 | Height per object | Medium | S | High |
| 7 | Lootable corpses | Medium | M | Medium |
| 8 | Quest givers and service NPCs | Medium | M | Low |
| 9 | The game's own highlights | Medium | S | High |
| 10 | Wild battle pets | Low | S | Medium |

### 2. Your target
Helps in packs and crowded fights. Uses the plate of `target`, with no name
needed, so it should work in combat. Friendly targets need friendly plates on.
The same module could cover the focus target.

### 3. Rares nearby
`UnitClassification` returns `rare`, `rareelite` or `worldboss` for a plate.
Runs without a scan. Alert once per NPC, with the existing sound and cooldown.
Where the NPC's GUID is hidden (Midnight instances), mark it without an alert:
we couldn't tell it was already announced, and it would alert over and over.
Silver for rare, gold for rare elite, red for world boss.

### 4. Waypoint beacon
`C_Navigation.GetFrame()` returns the frame the client moves to the tracked
place on screen, or nil. Anchor an effect such as the light beam to it. Hide it
when `C_Navigation.WasClampedToScreen()` says the place is off screen.

Rares the radar finds would not get a beacon as things are: `Sightings.lua` sets
their waypoint without tracking it, so as not to take tracking from a quest.
The **Waypoint** button does track. See Decisions needed.

### 5. Any rare or treasure on the radar
The radar follows only names you typed. Add "any rare" and "any treasure",
using the vignette's `type` (`Enum.VignetteType.Treasure`) and icon name.
Skip dead ones. Needs an ignore list, or the same one keeps alerting.

### 6. Height per object
One height doesn't fit both books and ore. Remember it per object, keyed by the
ID in the object's GUID (the name differs per language). The Height control
changes the object in front of you, and the current setting stays the default.

In the same change: an option to hide the game's magnifying glass
(`SoftTargetIconInteract` = 0). It also hides that icon on NPCs.

### 7. Lootable corpses
Uses the soft-interact plate, as objects do, and `CanLootUnit(guid)` to skip
empty corpses. One corpse at a time. Needs the shared gate described below.

### 8. Quest givers and service NPCs
Quest givers, turn-ins, flight masters, vendors and trainers. No API says what
an NPC offers before you talk to it, but the cursor over it may, as it does for
objects. Needs friendly plates on, which clutters towns, so off in cities by default.

### 9. The game's own highlights
Switches that `Pin.lua` sets and puts back:

- `findYourselfAnywhere`: highlights your own character.
- `occludedSilhouettePlayer`: shows your outline behind walls.

Loot sparkles (`outlineModeShowLootEffectWhenDisabled`) are left out: they are on
by default, and show only when the game's Outline Mode is off.

### 10. Wild battle pets
`UnitIsWildBattlePet` on plates. Only for clients with pet battles.

## Groundwork

Needed once there is more than one automatic highlight. Build it with item 2.

- **A highlight registry in Core.** Each highlight is its own module and
  registers an id, a label, a priority and a function that says whether a unit
  matches and in which colour. Core never lists them by name.
- **One effect per plate.** The highest priority wins. Proposed order: scan
  match, rare, target, quest, the rest. This replaces `ns.IsPlateRippling`.
- **Effect, colour and size per highlight**, on one shared Highlights tab. A tab
  for each would overflow the window.
- **A shared soft-interact gate.** `Objects.lua` owns it now. Corpses and
  objects must not both switch `SoftTargetNameplateInteract`.

New highlights start off, so an update never adds clutter by itself.

## Order of work

| Step | Contents | Done when |
| --- | --- | --- |
| A | Check 1.7.0 in game: all effects, height, other clients | problems fixed or listed |
| B | Registry, your target (2) | it works together with a scan match on one plate |
| C | Rares nearby (3), radar for any rare (5) | a rare alerts once, then stays quiet |
| D | Waypoint beacon (4) | it follows a waypoint on Retail and Forever |
| E | Height per object (6), game highlights (9) | settings come back when turned off |
| F | Corpses (7), service NPCs (8), pets (10) | only if players ask |

Each step can be released alone, with tests that include removing its module.

## Check in game first

- **Beacon:** does `/dump C_Navigation.GetFrame()` return a frame with a waypoint
  set, and may an addon anchor or parent to it? The export calls it a
  `ScriptRegion`, so parenting may fail. Try Retail and Forever.
- **Vignettes:** does Forever send any? `/dump C_VignetteInfo.GetVignettes()` near
  a rare or a treasure.
- **Service NPCs:** does `SetUnitCursorTexture` give different cursors for a
  vendor, a flight master and a quest giver?
- **Corpses:** does a corpse get a plate with `SoftTargetNameplateInteract` on?
- **Instances:** do the target effect and the rare mark work in a Midnight
  dungeon?

## Left out

- **Every ore vein or chest in the area.** Addons can't list objects. Showing
  remembered spots is what GatherMate does.
- **Enemy casts and threat.** Partly hidden from addons in Midnight, and
  nameplate and boss addons already cover them.
- **Enemy players.** Outside what this addon is for.

## Decisions needed

1. Is NPC Sonar still a finder, or a general highlighter? Items 2 and 9 aren't
   about finding things. If it stays a finder, start with 1, 3 and 4.
2. One look for everything, or an effect per highlight? The plan assumes one each.
3. Should rares alert with sound, or only be marked? The plan assumes sound.
4. May a rare the radar finds take tracking from your quest, so it gets a beacon?
   The plan assumes no, which keeps today's behaviour.

## Sources

API names and restrictions: wow-api-docs `12.1.0.69814` (Retail) and
`1.60.1.70938-forever`. There is no export for Mists, Anniversary, Titan or Era,
so check those clients before building. Game settings: `CVars.lua` in
Ketho/BlizzardInterfaceResources, `live` branch (Retail); not checked per client.
