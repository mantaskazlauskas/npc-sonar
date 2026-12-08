# NPC Sonar

Type an NPC's name and press **Start scan**. When that NPC comes close enough
to show up, the addon puts an icon over its nameplate (skull by default) and
alerts you. It's meant for quests where the mob you need patrols.

**Download:** [NPC Sonar on CurseForge](https://www.curseforge.com/wow/addons/npc-sonar)

![NPC Sonar finding an NPC in game](assets/demo.gif)

[![NPC Sonar demo video](https://img.youtube.com/vi/ztPH3dtXoxQ/hqdefault.jpg)](https://www.youtube.com/watch?v=ztPH3dtXoxQ)

*Click the image to watch the full demo on YouTube.*

## Usage

- `/npcsonar` (or the shortcut `/npcd`) opens or closes the window.
- **Minimap button:** left-click opens the window, and right-click starts or stops the scan. If no name is set yet, right-click opens the window instead. Hover to see what it's scanning for. Drag it around the minimap edge to move it. Minimap button collectors, such as Enhance QoL's button sink, pick it up too.
- **Addons button by the minimap:** where the game has Blizzard's addon compartment, NPC Sonar is also listed there, with the same clicks.
- `/npcsonar <name>` starts scanning for that name. Separate several names with commas.
- `/npcsonar stop` and `/npcsonar start` stop and resume.
- `/npcsonar minimap` hides or shows the minimap button.
- `/npcsonar badge` hides or shows the sonar badge (also a setting in the window).
- `/npcsonar quests off|zone|all` sets the automatic quest scan (also in the window).
- **NPC rows:** each NPC has its own row. **+ Add NPC** adds one (up to 8) and
  **x** removes it. **Target** puts your current target's name in the first
  empty row.
- **Marker and sound per NPC:** each row has a marker button and a sound
  button that open a small menu. **Default** follows the **Default marker**
  tiles and **Default sound** below. NPCs with their own marker get ping rings
  and a radar arrow in that marker's colour. A marker can also be typed after a
  name, as in chat: `Grimtooth {skull}` (also `{rt1}`–`{rt8}`), which is how
  `/npcsonar Grimtooth {skull}, Shade of Ashar` sets them. Changing a marker or
  sound applies to a running scan at once; changed names need **Restart scan**.
- **Saved lists:** the `< name >` row at the top loads saved lists, NPC rows
  with their markers and sounds. **Save** keeps the current rows under a name
  and **Del** deletes the list shown (after asking). Also
  `/npcsonar save|load|delete <list>` and `/npcsonar lists`. Loading over
  unsaved names prints them to chat first.
- **Partial name match** matches any NPC whose name contains the text, so `ashar` finds "Shade of Ashar".
- **Keep target's nameplate on screen:** while scanning, holds your target's
  plate at the screen edge when it's off screen (Retail:
  `nameplateTargetRadialPosition`; Classic: the `nameplate*Inset` CVars, which
  hold every plate, not just the target's). Your
  values are restored when the scan stops, at logout, and at next login.
- **Stop looking for an NPC once it dies:** a found NPC seen dead drops its name
  from the running scan; the scan stops when no names are left.
- **Skip NPCs tagged by other players:** a match tagged by someone outside
  your group (no credit for you) gets no alert and a greyed marker, and the
  badge targets an untagged match instead, or nothing. Out of combat only;
  in combat the badge targets by name and may pick a tagged one.
- When a match is found, you get a chat line, an on-screen raid-warning
  message, a sound, and a taskbar flash if the game isn't focused.
- **Radar (Track rares on the minimap with an arrow):** matching minimap
  vignettes (rares, special NPCs) are announced from far away, and a draggable
  arrow points at the nearest one with its distance, a small turning model of
  the NPC and its level (known once you've seen that NPC up close; `??` until
  then, and on Retail scaled rares show your level). With **Set a map waypoint
  on rares it finds**, a waypoint is dropped on it too, unless you have placed
  your own. Inside instances there are no positions, so it can only alert,
  with no arrow or waypoint. Classic clients without minimap vignettes get
  nothing from it.
- **Sightings:** where and when each name was last seen is kept between
  sessions. **Waypoint**, **Share** (group chat, or guild when solo) and
  **Log** act on them; also `/npcsonar waypoint|share|log`.
- **Default sound** picks the sound for NPCs whose sound is Default. Use the arrows to step through the game's alert sounds (each one plays as you pick it), click the name to hear it again, or choose **None**. Only sounds your client has are listed.
- **Effects tab** (next to **Scan** at the top of the window) sets up the effect on matching NPCs and the marker, with a live preview:
  - **Effect on NPCs**: the sonar ripple (default), or any of the other effects [world objects](#world-objects) can have, such as the sniper scope or the target lock. Those sit on the NPC, below its nameplate; **Effect height** moves them up or down, since the game floats nameplates higher above some NPCs than others.
  - **Ripple around** (sonar ripple only): **Health bar** (rings spread out from the nameplate's health bar; this works with Blizzard's nameplates and with EllesmereUI, Plater, ElvUI and Kui nameplates; plates where no health bar is found, such as name-only friendly plates, get rings around the marker instead), **Marker** (rings behind the marker icon) or **Off**.
  - **Effect size** (50%–250%), **Speed** (50%–200%), **Rings** in flight at once (1–4), **Brightness** (30%–100%) and **Line thickness** of the health-bar rings (1–4 px).
  - **Colour effect by the NPC's own marker**: names with their own `{tag}` get the effect in that marker's colour; off, every effect is sonar blue.
  - **Marker size** (50%–200%) and **Marker height**, which moves the marker down (to −20 px) or up (to +60 px) from its default spot just above the nameplate, for example to clear buffs and debuffs shown there.
  - **Reset effect to defaults** puts the effect settings back. Marked plates pick up every change within a moment.

- **Objects tab**: **Mark interactables (off: none are marked)** puts an effect on ore,
  herbs, chests, quest objects and other things you can click (on by default; also `/npcsonar objects on|off`). See [World objects](#world-objects).

## Marking

Addons aren't allowed to place raid markers on their own. Calling
`SetRaidTarget` from addon code triggers the "blocked from an action only
available to the Blizzard UI" popup. So marking works in two parts:

1. **Nameplate icon (automatic, only you see it).** Every living match gets
   the chosen icon drawn above its nameplate.
2. **The sonar badge (one click, everyone sees the marker).** A small sonar
   badge is on screen (hide it with *Show the sonar badge* in the window;
   its keybind keeps working). While idle it sits still and slightly dimmed;
   while scanning its sweep turns; when a match is in range the sweep stops,
   an orange contact appears and the border turns green. The corner shows
   the marker a click will place.
   - **Left-click** while idle starts the scan (or opens the window if no
     name is set). While scanning it targets the NPC and puts a real raid
     marker on it. On clients that have the ping system (retail), it also
     pings it: **attack** on enemies, **assist** on friendly NPCs and
     **warning** on anything else. You can bind this to a key: click
     **Badge key** in the window and press the key (right-click it to clear).
     For a controller or mouse button, use *Key Bindings → NPC Sonar*.
   - **Right-click** opens or closes the window.
   - **Right-drag** moves the badge.

   The click runs this macro: `/cleartarget`, `/targetexact <name>` for each
   name (`/target` with partial matching), then `/tm [exists,nodead] <icon>`,
   and, where pings exist, `/ping [@target,harm,nodead] attack;
   [@target,help,nodead] assist; [@target,exists,nodead] warning`. When names
   carry their own markers, each name is cleared, targeted and marked in turn,
   and a last pass leaves you targeting the first-listed name that's around.

   With *Skip NPCs tagged by other players* on, a name whose NPC has a
   nameplate is targeted by that plate instead (`/target
   [@nameplate7,exists,nodead]`), picked from the untagged matches, and left
   out when every match is tagged. Macro conditionals can't check tagging and
   plate units shuffle, so this happens only out of combat: the macro goes
   back to names just before combat starts.

The badge is a secure button, so the game won't let it change during combat.
If you start or stop a scan, or edit the name or marker mid-fight, it updates
its macro when combat ends. Its colours and sweep still change in combat.

## How it finds NPCs

Addons can't look up a unit by name, so the scan checks every unit token that
can point at an NPC: target, mouseover, focus and `nameplate1`–`nameplate40`.
It checks every 0.3 s and also whenever a nameplate appears. This means:

- An NPC is found only once it's within nameplate range (about 40–60 yd) or you
  mouse over it. It doesn't search the whole zone. The exception is NPCs with
  a minimap vignette (rares and the like), which the radar sees much further out.
- **Enemy nameplates must be on** (press V). Friendly NPC nameplates are a
  separate, per-character setting (`nameplateShowFriendlyNPCs`) that is off
  by default; **Show friendly NPC nameplates while scanning** turns it on for
  the scan and restores yours afterwards, the same way as the screen-edge
  option.
- Dead NPCs are skipped.
- Inside instances, Midnight hides NPC names from addons (they come back as
  secret values). There's no way for an addon to compare them, so the
  automatic icon and alert can't work there. The window says so when it sees
  hidden names. **Clicking the sonar badge still works**, because its macro runs in the
  game's own secure code, which can still read names.
- `/npcsonar debug` prints what the addon can see: client version, whether you're in
  an instance, whether pings exist, and the name, nameplate and match result
  for your target, mouseover and any matching nameplates. For a targeted NPC
  it also prints the quest lines the game attaches to it (see below).

## Quest NPCs

Open a quest in the quest log and click **Scan for NPCs** to scan for the
NPCs that quest still needs, without typing any names. Click it again
(**Stop NPC scan**) to stop. `/npcsonar quest <questID>` does the same, and
`/npcsonar quest clear` stops every quest.

No API lists a quest's NPCs, but the game knows which units belong to the
quests in your log (that is what puts quest lines in a unit's tooltip).
The scan reads those tooltip lines (`C_TooltipInfo.GetUnit`) and marks a unit
when it carries the quest's title line and at least one of its objectives
under it is still open. So:

- The quest must be in your quest log. A quest stops being scanned for once
  its objectives are done, or when it leaves the log.
- The quest is announced once per scan, for the first NPC found; the rest are
  marked without alerts.
- The sonar badge targets by name, so it learns the names of the quest's NPCs
  as the scan finds them. Until one has been seen, a click only marks your
  current target.
- The radar doesn't apply: minimap icons don't say which quest they belong to.
- Clients without `C_TooltipInfo` (older Classic) don't get the button.

### Automatic quest scan

*Scan for quest NPCs automatically* in the window (or `/npcsonar quests
off|zone|all`) scans for the NPCs of every quest in your log, or only the
quests the game places on your current map, without clicking each one.

- The set follows your quest log and zone: new quests join, finished or
  abandoned ones leave.
- It keeps a scan running while there are such quests, starting it by itself
  (quests only; your NPC rows join when you start a scan yourself). **Stop**
  pauses it until you start a scan again.
- These quests are quiet: a chat line when one's NPC is first found, no raid
  warning or sound. Click **Scan for NPCs** on one (it reads
  **Auto-scanning**) to pick it and get the full alert.
- The badge holds up to 8 learned names. Picked quests' names push out
  automatic ones when it is full.

## World objects

An effect marks the object the game's Interact key would use. No scan is needed.
It is on by default; turn it off with **Mark interactables** on the Objects tab,
and no objects are marked this way.

- The game points out one object at a time, and only near you, so this doesn't
  show every ore vein in the area.
- **Effect** picks one of ten: sonar ripple, bouncing arrow, falling chevrons,
  sniper scope, target lock, radar sweep, light beam, sparkles, pulsing glow or
  orbiting lights. The tab shows a live preview. The arrow, chevrons, scope and
  target lock are the easiest to see on snow and sand.
- Quest objects are yellow, ore orange, herbs green, chests and other loot
  purple, and anything else sonar blue. **Colour by kind of object** off
  makes them all blue.
- **Height** moves the effect up or down. The game floats its marker higher
  above some objects (books, for example) than others, so stand next to one and
  step until it fits.
- **Size** is on the Objects tab. Speed and brightness are shared with the
  Effects tab.
- While on, it changes the game's soft-targeting settings: the Interact key
  works, and picks things up to 30 yd away in any direction, where the object
  allows it. Yours are put back when you turn it off and at logout.
- It pauses in combat, and doesn't work while a controller is connected.
- Don't use it together with OneForAll's "Sparkle on herbs & ore": both change
  the same game setting, so turn one of them off.
- Wrong colour or no effect? Stand next to the object and include
  `/npcsonar debug` in the report.

## Install

Install NPC Sonar from
[CurseForge](https://www.curseforge.com/wow/addons/npc-sonar), or download `NpcSonar-v<version>.zip` from
this repo's GitHub Releases and unzip it into the `Interface/AddOns` folder of
your game version, for example
`World of Warcraft/_retail_/Interface/AddOns` (Classic clients use
`_classic_`, `_classic_era_`, `_anniversary_` and so on). You should end up
with `Interface/AddOns/NpcSonar`.

Working on the addon itself? See [DEVELOPMENT.md](DEVELOPMENT.md).

## AI disclosure

This addon was developed with AI assistance. Co-authored with Claude Opus 5.5.
