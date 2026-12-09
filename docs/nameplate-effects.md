# Nameplate marker and effects on NPCs

Every matching NPC's nameplate gets an overlay (Core.lua, `ShowOverlay`): the
raid-marker icon above the plate and, from Effects.lua, the sonar ripple or
another effect the player chose. Each has its own switch, so a player picks
marker, effect or both (or neither: the alert and badge still work). The
overlay is a child of the plate, so it moves, scales and hides with it. With the
marker off it stays shown with its icon hidden, since the effect is its child.

## Settings (Marker and Effects tabs)

| Key | Values | Default | Owner |
| --- | --- | --- | --- |
| `npcMarker` | true/false | true | Core.lua (Marker tab, Marker.lua) |
| `npcEffectOn` | true/false | true | Effects.lua |
| `npcEffect` | an effect id | `"ripple"` | Effects.lua |
| `npcEffectOffset` | −200–100 px, up is positive; not for the ripple | 0 | Effects.lua |
| `rippleMode` | `"bar"`, `"marker"` | `"bar"` | Effects.lua |
| `pingSize` | 0.5–2.5 | 1 | Effects.lua (name kept from when Core owned it) |
| `rippleSpeed` | 0.5–2 | 1 | Effects.lua |
| `rippleRings` | 1–4 | 2 | Effects.lua |
| `rippleThickness` | 1–4 px | 2 | Effects.lua |
| `rippleAlpha` | 0.3–1 | 0.9 | Effects.lua |
| `rippleMarkerColor` | true/false | true | Effects.lua |
| `npcColor` | `"RRGGBB"` | `"40B3F2"` (sonar blue) | Effects.lua |
| `icon` | 1–8 (default marker) | 8 (skull) | Core.lua (Marker tab) |
| `markerScale` | 0.5–2 | 1 | Core.lua (Marker tab) |
| `markerOffset` | −20–60 px | 0 | Core.lua (Marker tab) |

`pingSize`, `rippleSpeed`, `rippleAlpha` and `rippleMarkerColor` apply to every
effect, despite their names; they are older than the choice. `rippleMode`,
`rippleRings` and `rippleThickness` are the ripple's only.

The tab shows a live preview running the same code as the plates.
Plates pick up a change on the next scan tick (0.3 s). **Reset effect to
defaults** resets the Effects.lua keys only, and not the effect switch. With the effect off, the controls
that only concern NPCs grey out; speed, brightness and rings stay, as world
objects use them.

## Other effects

`npcEffect` can be any registered effect (the list is in
[world-objects.md](world-objects.md)). `PlateEffect` in Effects.lua switches
between the ripple and the others; Core only sees `:PlayOnPlate` and `:Stop`.
An id that no longer exists falls back to the ripple.

They are 36 px × `pingSize`, centred 70 px below the plate's centre plus
`npcEffectOffset`, so on the NPC itself. Tall effects (beam, arrow) and large sizes
still reach the plate, so all are drawn at frame level 0, behind the health bar
and the marker. The level is set on every play, because the ripple's lift (below)
raises the overlay and its children. The client floats the plate above the head, so the distance to the
NPC's middle depends on its size and the camera, and addons can't measure it.
One height can't fit every NPC. The 70 px and the
layering haven't been checked in game.

## Where the ripple goes

- **Health bar** (default): rectangles start on the outline of the plate's
  health bar (Blizzard's or a nameplate addon's; see "Finding the bar")
  and spread outward. The bar is where the eye already is, and a
  wide, flat bar doesn't sit well inside a round ring.
- **Marker**: round rings (`Media/ping_ring.tga`) behind the marker icon.
- A plate where no health bar is found falls back to the marker rings:
  name-only friendly plates, and nameplate addons whose bar isn't under one
  of the keys below.

Finding the bar (`HealthBarOf` in Effects.lua), first match wins:

1. Blizzard's `plate.UnitFrame.healthBar`, its alias for
   `UnitFrame.HealthBarsContainer.healthBar` on Retail, Classic and Classic
   Era (Gethe/wow-ui-source, `Blizzard_NamePlateUnitFrame.lua`,
   `NamePlateUnitFrameMixin:OnLoad`).
2. Nameplate addons hide Blizzard's frame and attach their own as a child of
   the plate, so each child of the plate is tried under `healthBar` (Plater's
   `unitFrame`), `health` (EllesmereUINameplates, checked in its
   `EUI_Nameplates_PlatePool.lua`), `Health` (ElvUI/oUF) and `HealthBar`
   (KuiNameplates). Only Ellesmere has been checked against its source; the
   others are by their known layouts.

A bar only counts when it is a StatusBar that is shown and not faded out:
addons and name-only modes often fade Blizzard's bar out with alpha 0
instead of hiding it. "Faded out" means a readable `GetAlpha()` of 0 on the
bar or a parent up to (not including) the plate. Not `GetEffectiveAlpha()`:
Ellesmere sets its plate's alpha with `SetAlphaFromBoolean` during casts,
which makes every effective alpha on the plate secret, Blizzard's faded bar
included. Failing open on that picked the invisible Blizzard bar mid-cast and
restarted the ripple on every cast. A secret answer anywhere counts as shown.
Each candidate is checked in its own `pcall`, so one forbidden or odd frame
doesn't hide the ones after it.

## How it's animated

One OnUpdate per ripple (a hidden-able driver frame, child of the overlay)
moves every ring, instead of Animation groups:

- A Scale animation scales by a factor. On a wide, flat bar that moves the
  left and right edges much farther than the top and bottom, and thickens
  the lines. The driver instead re-anchors each rectangle `d` px outside the
  bar on every side.
- Ring count and speed are settings; the driver reads them every frame, so
  a change needs no rebuild or restaggering of timers.

Timing at 100% speed: each ring lives 1.2 s of every 1.6 s, eased out, and
ring *i* of *n* starts (i−1)/n of a period after the first. Opacity falls
linearly from `rippleAlpha`. Health-bar rings spread `10 px × pingSize`;
marker rings grow from 0.6× to 2.4× of `marker size × pingSize`.

Health-bar rings are lifted to the bar's frame level + 1: the overlay sits
low in the plate, and the bar (nested a few frames deep) would otherwise
cover a ring at its brightest, while it still lies on the bar's outline.
The marker overlay goes to + 2, so a wide ripple passing over the marker
doesn't brighten its icon (ADD blending).
Rectangle edges don't overlap at the corners, since ADD blending would
make the corners brighter.

`Ripple:PlayAround(size, color)` draws the round rings at a size of its own,
whatever `rippleMode` says. World objects use it
([world-objects.md](world-objects.md)); speed, ring count and brightness are
shared.

## Restrictions (Midnight instances)

Checked against the 12.1 API export and how EllesmereUI and MRT behave in
instances. Enemy plates aren't forbidden, and anchoring to their health bar
works, but:

- `GetObjectType`, `IsVisible`, `GetAlpha`, `GetParent` and `GetFrameLevel`
  on nameplate frames may return secrets (`GetEffectiveAlpha` may even raise,
  so it isn't used). The bar check fails open: an unreadable answer keeps the
  bar, and only a readable "no" rejects it. A secret frame level skips the
  ring lift.
- Never measure anything anchored into the plate (`GetWidth`, `GetPoint`,
  ...): that raises "Can't measure restricted regions". The marker rings take
  their size from the settings (`OVERLAY_SIZE × markerScale`), not from the
  marker frame.
- The marker, the ring edges and the marker rings are placed with two
  anchors, never anchor plus size: single-point + size regions in the
  plate's subtree are seen drawing displaced (EllesmereUI's finding).
- `Stop` (which every change of bar goes through) calls `ClearAllPoints` on
  every rect ring. Update moves a ring one anchor at a time, so a ring still
  holding the last bar would span both bars for a moment. EllesmereUI pools
  its plates, so that bar may sit on another nameplate by then, and the
  client refuses with "SetPoint would result in anchor family connection".
  The refusal is reported, not raised, so the pcall below never catches it,
  and it repeated every frame (seen 407× in 1.6.0).
- Playing state is a Lua flag, not read back from frames, and the OnUpdate
  runs under `pcall`, stopping the ripple on its first error (reported once).

## Decisions

- The ripple stays the default, so an update doesn't change what players see.
- NPCs and world objects each have their own effect, height and size. Speed and
  brightness are shared.
- Marker and effect are two switches, not one three-way choice (December 2026,
  after a player asked to turn the ripple off). Each lives on its own tab with
  the settings it switches, and each belongs to the file that draws it, so the
  marker switch still works without Effects.lua. Both off is allowed: some
  players only want the sound and the badge.
- Before 1.9.0 "no effect" was the ripple with **Ripple around: Off**. Effects.lua
  migrates a saved `rippleMode = "off"` to `npcEffectOn = false` (when the effect
  is the ripple, or an id that is gone and so fell back to it; Off never applied
  to the others) and the mode back to `"bar"`,
  through `ns.RegisterMigration`.
- An NPC tagged by others gets no effect, so with the marker off it shows
  nothing. Accepted: it gives no credit, and a faded marker is still a marker.

- Untagged names get the effect in the picked colour (`npcColor`, sonar blue
  by default); names with their own `{tag}` use that marker's colour, so
  several matches stay apart. `rippleMarkerColor` off puts every effect in the
  picked colour. `ns.ColorFor` returns the marker's colour or nil; Effects.lua
  decides. Any colour is allowed (a colour picker, not a list): players asked
  to pick what they want.
- Tapped matches (tagged by someone outside your group) get a faded, grey
  marker and no ripple.
