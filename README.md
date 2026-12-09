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
  on the Marker tab and the **Default sound** on the Sound tab. NPCs with their own marker get effects
  in that marker's colour. A marker can also be typed after a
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
- **Mark rares RareScanner finds** (shown when [RareScanner](https://www.curseforge.com/wow/addons/rarescanner)
  is loaded; on by default): when RareScanner announces a rare, treasure or
  event, NPC Sonar looks for it too and marks it once its nameplate is in
  range, without a second alert. If no scan is running it starts one, without
  your NPC rows. The name goes after 15 minutes, when the NPC dies, when
  RareScanner announces something in another zone, or when you press Stop.
  Spotting rares from far away is left to RareScanner; NPC Sonar's own minimap
  radar was removed in 1.9.0.
- **Sightings:** where and when each name was last seen is kept between
  sessions. **Waypoint**, **Share** (group chat, or guild when solo) and
  **Log** act on them; also `/npcsonar waypoint|share|log`.
The window has five tabs. **Scan** (everything above) is about which NPCs to
find and how to track and target them. The others set up how a match is
pointed out:

- **Marker tab**:
  - **Show a marker over matching NPCs** (on by default). Turn it off and turn the effect on for an effect without the marker; keep both on for both. An NPC tagged by other players gets no effect, so with the marker off it shows nothing.
  - **Default marker**: the eight tiles pick the marker for NPCs whose marker is Default. The badge puts this marker on the NPC too, whether or not it shows over the nameplate.
  - **Marker size** (50%–200%) and **Marker height**, which moves the marker down (to −20 px) or up (to +60 px) from its default spot just above the nameplate, for example to clear buffs and debuffs shown there.
- **Effects tab** sets up the effect on matching NPCs, with a live preview:
  - **Show an effect on matching NPCs** (on by default). Off, they get the marker only.
  - **Effect on NPCs**: the sonar ripple (default), or any of the other effects [world objects](#world-objects) can have, such as the sniper scope or the target lock. Those sit on the NPC, below its nameplate; **Effect height** moves them up or down, since the game floats nameplates higher above some NPCs than others.
  - **Ripple around** (sonar ripple only): **Health bar** (rings spread out from the nameplate's health bar; this works with Blizzard's nameplates and with EllesmereUI, Plater, ElvUI and Kui nameplates; plates where no health bar is found, such as name-only friendly plates, get rings around the marker instead) or **Marker** (rings behind the marker icon, or where it would be when the marker is off).
  - **Effect size** (50%–250%), **Speed** (50%–200%), **Rings** in flight at once (1–4), **Brightness** (30%–100%) and **Line thickness** of the health-bar rings (1–4 px).
  - **Effect colour**: click the swatch to pick any colour in the game's colour picker (sonar blue by default). Changes show at once, and Cancel in the picker puts the old colour back.
  - **Colour effect by the NPC's own marker**: names with their own `{tag}` get the effect in that marker's colour; off, every effect is in the colour above.
  - **Reset effect to defaults** puts the effect settings back. Marked plates pick up every change within a moment.

- **Sound tab**: **Default sound** picks the sound for NPCs whose sound is Default. Use the arrows to step through the game's alert sounds (each one plays as you pick it), click the name to hear it again, or choose **None**. Only sounds your client has are listed.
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
  mouse over it. It doesn't search the whole zone. For rares from further out,
  use RareScanner: NPC Sonar picks up what it announces (see above).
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
- Each kind of object has its own settings: **Quest** objects, **Herbs**,
  **Ore**, **Loot** (chests and the like) and **Other** (anything the game's
  cursor doesn't place). Pick a kind with the buttons under **Settings for**,
  then set:
  - **Mark …**: on or off for that kind (all on by default).
  - **Effect**: one of ten: sonar ripple, bouncing arrow, falling chevrons,
    sniper scope, target lock, radar sweep, light beam, sparkles, pulsing glow
    or orbiting lights. The arrow, chevrons, scope and target lock are the
    easiest to see on snow and sand.
  - **Colour**: click the swatch to pick any colour. By default quest objects
    are yellow, herbs green, ore orange, loot purple and other objects sonar
    blue.
  - **Reset this kind** puts that kind back to on, the sonar ripple and its
    default colour.
  The live preview shows the chosen kind.
- **Height** moves the effect up or down. The game floats its marker higher
  above some objects (books, for example) than others, so stand next to one and
  step until it fits.
- **Size** and **Height** apply to all kinds. Speed and brightness are shared
  with the Effects tab.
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
