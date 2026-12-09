# Marking world objects

`Objects.lua` puts an effect, the sonar ripple by default, on ore, herbs, chests, quest objects and
other things you can click.

## How it finds them

Addons can't list nearby objects, read their positions or draw at a place in
the world. The way in is the client's **soft-interact target**, the thing the
Interact key would use. With `SoftTargetIconGameObject` on, the client gives
an object in that role a nameplate, while `SoftTargetNameplateInteract` is on,
and a frame parented to the plate follows the object.

OneForAll's herb and ore sparkle (`UI/NodeGlow.lua`) works the same way on
Forever. The plate setting, the ring position, the cursor file IDs, the server
overwrite and the controller rule below come from comparing with it.

So normally **one object at a time** ripples, picked by the client. The module
looks at `softinteract` and then all 40 plate units anyway, and ripples on every game object that has
an interact cursor or is `softinteract`. Objects whose plate only shows a
widget have neither and are skipped.

Updates come from nameplate events, `PLAYER_SOFT_INTERACT_CHANGED` and a 0.3 s
ticker, which run only while the feature is on.

## Game settings held while it is on

Through `ns.RegisterCVarOption` with `always = true` ([modules.md](modules.md)).
Names, defaults and descriptions are from Ketho/BlizzardInterfaceResources
(`CVars.lua`), the same on Retail, Mists, Anniversary, Era and Forever except
the `SoftTargetInteract` default and `SoftTargetInteractOnlyInRange`, which only
Retail and Forever have.

| CVar | Default | Set to | Why |
| --- | --- | --- | --- |
| `SoftTargetInteract` | 0 or 1 | 3 | on for keyboard and gamepad |
| `SoftTargetIconGameObject` | 0 | 1 | include objects that can't be targeted |
| `SoftTargetLowPriorityIcons` | 0 | 1 | include objects that already sparkle (quest, loot) |
| `SoftTargetInteractArc` | 0 | 2 | any direction, not only straight ahead |
| `SoftTargetInteractRange` | 10 | 30 | yards; also capped by each object's own interact range |
| `SoftTargetInteractOnlyInRange` | 0 | 0 | also before you can reach it |
| `SoftTargetNameplateInteract` | 0 | 1, at times | creates the nameplate; see below |

`SoftTargetNameplateInteract` covers every interact target, so left on it would
put plates on friendly NPCs and corpses too. It is on only while the target is
an object, and off in combat, where it couldn't be taken back. So an object
normally doesn't ripple in combat.

`nameplateGameObjectMaxDistance` is left alone: its default of 30 yd covers the
interact range.

With a **controller** connected none of these are held. The game then runs its
own interact target, and addon-changed settings made its gamepad bar raise
"action blocked" errors for OneForAll's users.

Don't run this together with OneForAll's "Sparkle on herbs & ore" (off by
default there); one of the two has to be off. Both switch
`SoftTargetNameplateInteract` on and off.

## Kinds

No API gives an object's kind. `SetUnitCursorTexture` sets the cursor the
client would show over it, and the kind is read from that texture's atlas or
file name (`CURSORS`), or its file ID (`CURSOR_FILES`). `C_QuestLog.UnitIsRelatedToActiveQuest` is asked first,
so a quest herb counts as a quest object. Anything else is `other`.
`/npcsonar debug` prints what came back; add missing cursors to those two tables.

The kinds are `quest`, `herb`, `ore`, `loot` and `other` (`KINDS` in
Objects.lua). Each has its own on/off, effect and colour, edited on the Objects
tab one kind at a time; size and height are shared.

## Effects

NPCs can have the same effects, chosen separately
([nameplate-effects.md](nameplate-effects.md)).

`Objects.lua` plays whichever registered effect (`ns.RegisterEffectStyle`,
[modules.md](modules.md)) the player chose. If a saved one no longer exists,
the first registered one is used.

| id | Effect | File |
| --- | --- | --- |
| `ripple` | Sonar ripple | Effects.lua |
| `arrow` | Bouncing arrow | EffectStyles.lua, as all below |
| `chevrons` | Falling chevrons | |
| `scope` | Sniper scope that swings in and locks on | |
| `brackets` | Target-lock corners snapping shut | |
| `radar` | Radar sweep | |
| `beam` | Light beam | |
| `sparkles` | Sparkles | |
| `halo` | Pulsing glow | |
| `orbit` | Orbiting lights | |

Speed and brightness are shared with the ripple (Effects tab). Textures are
white and tinted in code; `assets/make_effects.py` makes them. The arrow,
chevrons, scope and corners have a dark outline and are drawn normally. The
others are added as light, which shows poorly on snow and sand.

## Settings

| Key | Values | Default |
| --- | --- | --- |
| `markObjects` | true/false | true |
| `objectScale` | 0.5-3 (of 24 px) | 1.5 |
| `objectOffset` | -200 to 60 px, up is positive | 0 |
| `object<Kind>On` | true/false | true |
| `object<Kind>Effect` | an effect id | `"ripple"` |
| `object<Kind>Color` | `"RRGGBB"` | quest `FFD933`, herb `59F259`, ore `FF8C33`, loot `CC73FF`, other `40B3F2` |

`<Kind>` is `Quest`, `Herb`, `Ore`, `Loot` or `Other` (`objectOreEffect`).
Flat keys, so Core fills and checks them like any other setting.

Until 1.9.0 there were `objectEffect` (one effect for every kind) and
`objectColors` (false: everything sonar blue). A migration copies the effect
to every kind and, with colours off, sets every kind to sonar blue, unless the
kind already has a value of its own; then it removes both keys.

1.7.0 called the first one `objects`, off by default. Core saves defaults, so
everyone who ran 1.7.0 has `objects = false`, chosen or not. Hence the new name;
the old key is no longer read.

## Height

The effect is drawn 45 px below the plate's centre, plus `objectOffset`. The
client floats the plate above the object by an amount that depends on the
object: on a book on a table (Forever) the default sits well above the book.
Addons can't read that distance or the object's size, so the player sets it,
and one value can't fit every object. It is in screen px, so the fit also
changes with camera distance.

Blizzard's interact icon (the magnifying glass) is part of the plate. We
neither move nor resize it.

## Decisions

- On by default (8 December 2026; it was off in 1.7.0). While off, the effect
  chosen on the Objects tab is never seen in the world, and nothing else can show
  it: without the CVars above there is no plate. The cost is accepted: everyone
  who updates gets the changed Interact key, also those who had turned it off.
- It keeps a switch, for players who want their Interact key as it was or use
  OneForAll's sparkle. Its label says what off means.
- Independent of the scan, and of the NPC effect switch (Effects tab), which is about NPCs.
- Per-kind on/off, effect and colour (December 2026, at players' request: they
  want herbs and ore to look different, and some want only some kinds). This
  replaces the earlier rule "no filter by kind". The kind is still a best
  guess, so every kind stays on by default, and a misread object lands under
  Other, which is on too, rather than going unmarked.
  A kind switched off also keeps `SoftTargetNameplateInteract` closed when it
  is the interact target, or the client would show its own bare plate there.
- When a scan's ripple plays on an object's plate (its name was typed, or a
  tracked quest needs it), the object ripple gives way (`ns.IsPlateRippling`).
- The badge doesn't light up for objects, since they can't be targeted, and
  object names found for quests stay out of its macro. A typed name is always
  in the macro: whether it names an NPC or an object isn't known beforehand.

## Known limit: crashes

The player's values are backed up in saved variables, which the game writes
only at logout or `/reload`. If the game crashes after saving our CVar values,
the backup is gone and they count as the player's own from then on. Whether
the client saves these CVars before a clean exit hasn't been checked. Since the
feature is on by default, this can affect most players.

## Not yet checked in game

On Forever the ripple and the target lock show on objects (8 December 2026), so
the CVars above are enough there. Still to confirm: the same on the other clients, the cursor
names per kind, how far away objects are picked up (OneForAll says about 15 yd),
and whether nameplate addons leave the plate visible.
