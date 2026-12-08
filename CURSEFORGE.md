# NPC Sonar

**Stop hunting for that one patrolling quest mob.** Type its name, or pick a quest from your quest log, and start a scan. NPC Sonar keeps sweeping the area around you and alerts you the moment your target comes into view. It also marks it, so you can spot it in a crowd.

## See it in action

<iframe src="https://www.youtube.com/embed/ztPH3dtXoxQ" width="560" height="314" allowfullscreen="allowfullscreen"></iframe>

## What it does

- **Finds a quest's NPCs for you.** Open a quest in your quest log and click **Scan for NPCs**. No names to type: NPC Sonar marks the NPCs that quest still needs, drops the ones you're done with as objectives complete, and stops when the quest is finished. Hover the badge to see which NPCs it's tracking. Or let it scan for every quest in your log, or just the ones in your current zone, on its own.
- **Finds NPCs by name.** Enter a name, and click **+ Add NPC** for each extra one (up to 8). Turn on partial matching and `ashar` will find "Shade of Ashar". Or target the NPC once and click **Target** to add its name.
- **Marks them on your screen.** Every matching NPC gets your chosen raid icon (skull, cross, moon and so on) floating over its nameplate, with sonar rings pinging out from its health bar. Only you see it, and it updates live as mobs come and go. The Effects tab, with a live preview, lets you swap the rings for another effect on the NPC itself, such as a sniper scope, target lock or light beam. It also lets you put the rings around the health bar or the marker (or turn them off), change their size, speed, count, brightness and thickness, and resize the marker or move it up or down, so it clears buffs and debuffs shown above the nameplate.
- **Points out things you can use.** NPC Sonar also marks ore, herbs, chests, quest objects and other clickable things as you get close, coloured by kind. On the Objects tab, pick from ten effects with a live preview: sonar ripple, bouncing arrow, falling chevrons, sniper scope, target lock, radar sweep, light beam, sparkles, pulsing glow or orbiting lights. The game points out one object at a time. On by default. It changes what the Interact key picks (things further away and beside you); turn off **Mark interactables** on the Objects tab to stop marking them and get your settings back. Doesn't work with a controller connected. If you use OneForAll's "Sparkle on herbs & ore", turn one of the two off.
- **A marker and sound per NPC.** Every NPC row has its own marker and alert sound button, so the skull rare and the star rare look and sound different, with matching ring colours and raid markers. Leave them on Default to use the shared choice.
- **Spots rares from far away.** Rares and other special NPCs show on your minimap long before they get a nameplate. When one matches, you're alerted, an arrow on screen points at it with the distance and a small model of the NPC with its name and level, and a map waypoint is dropped on it. Made for Retail; on Classic it works only where the game shows such icons on the minimap.
- **Alerts you.** When a match appears, you get a chat message, an on-screen raid-warning message, a sound and a flashing taskbar icon if the game is in the background, once per NPC per scan. Pick the sound from the game's own alert sounds, or turn it off.
- **Targets and marks in one click.** A small sonar badge sits on your screen (you can hide it in the settings). Click it to start scanning; its sweep turns while it searches. When your NPC is in range, the sweep stops, an orange contact lights up and the border turns green. Click it to target the NPC and place a real raid marker that your group can see. On clients with the ping system (Retail), it also pings it: attack on enemies, assist on friendly NPCs. You can bind it to a key or controller button.
- **Skips mobs tagged by other players.** A match someone outside your group has already tagged gives you no alert and a greyed-out marker, and the badge targets an untagged one instead (out of combat). Turn it off in the settings.
- **Keeps your target in view.** While scanning, your target's nameplate stays at the edge of the screen when it's behind you or off to the side (on Classic clients, all nameplates do). Your own nameplate settings are put back when the scan stops.
- **Knows when you're done.** Once a found NPC dies, its name is dropped from the scan, and the scan stops when every name is done. Turn this off to keep finding more mobs with the same name. Corpses never trigger alerts.
- **Saved lists.** Save a set of NPCs with their markers and sounds ("Daily rares", "Profession trainers") and load it again with one click.
- **Remembers sightings.** NPC Sonar keeps where and when each name was last seen. Put a waypoint on the latest one, share it with your group or guild, or print the log.

The screen-edge, friendly-nameplate, radar, waypoint and stop-when-dead behaviours are all options in the window, on by default.

## How to use

1. Type `/npcsonar` to open the window.
2. Enter the NPC's name (and **+ Add NPC** for more), pick markers and sounds if you like, and press **Start scan**. If you change the names later, press **Restart scan** to search for the new ones.
   For a quest, open it in your quest log and click **Scan for NPCs** instead.
3. Keep moving. When the badge turns green, click it, or press your keybind.

## Example: marking a quest's NPCs

Say a quest asks you to speak with three villagers somewhere in a busy town, and you don't know what they look like.

1. Open the quest in your quest log and click **Scan for NPCs**. On Retail it's on the quest's details page, next to the Back button; on Classic, at the top right of the quest log.
2. Walk through the town. Each villager the quest still needs gets your marker over their nameplate, with sonar rings pinging out from its health bar. The first one found sends an alert, and chat says which NPC it's tracking.
3. Speak with a villager and their marker goes away, because that part of the quest is done. The ones you still need stay marked.
4. Want a real raid marker your group can see? Click the badge (or press your keybind) to target one of the villagers it has found and mark it.
5. Once the quest's objectives are done, NPC Sonar stops scanning for it, and stops the scan if there's nothing else to look for.

Kill quests work the same way: the mobs you still need are marked, and the markers go away once you've killed enough.

Don't want to click each quest? Set **Scan for quest NPCs automatically** in the window to *Quests in this zone* or *All quests in the log*. NPC Sonar then marks the NPCs of all those quests as you go, with one chat line per quest when it first finds one. Quests you click **Scan for NPCs** on still get the full alert.

## Commands

| Command | What it does |
|---|---|
| `/npcsonar` (or `/npcd`) | Open or close the window |
| `/npcsonar <name>` | Start scanning for a name right away |
| `/npcsonar stop` / `/npcsonar start` | Stop or resume the scan |
| `/npcsonar quest <questID>` | Start or stop scanning for a quest's NPCs |
| `/npcsonar quest clear` | Stop scanning for every quest you picked |
| `/npcsonar quests off` / `zone` / `all` | Scan for quest NPCs automatically: off, quests in this zone, or every quest in your log |
| `/npcsonar objects on` / `off` | Mark ore, herbs, chests and other objects |
| `/npcsonar minimap` | Hide or show the minimap button |
| `/npcsonar badge` | Hide or show the sonar badge |
| `/npcsonar save <list>` / `load <list>` / `delete <list>` | Save, load or delete a list of names |
| `/npcsonar lists` | Print your saved lists |
| `/npcsonar log` | Print where each name was last seen |
| `/npcsonar waypoint` | Put a map waypoint on the latest sighting |
| `/npcsonar share` | Post the latest sighting to your group, or guild if solo |
| `/npcsonar debug` | Print what the addon can see, for bug reports |

**Badge controls:** left-click targets and marks. Right-click opens the window. Right-drag moves the badge. Don't want it on screen? Untick *Show the sonar badge* in the window; its keybind keeps working.
**Minimap button:** left-click opens the window, and right-click starts or stops the scan. Drag it around the minimap edge to move it. It works with minimap button collectors, and it's also listed in Blizzard's addons button where the game has one.
**Keybinding:** click **Badge key** in the window and press a key; it then works like clicking the badge. Right-click it to clear the key. It's also under *Key Bindings → NPC Sonar*.

## Good to know

- **Range:** NPC Sonar finds NPCs once they're within nameplate range (roughly 40–60 yards) or under your mouse. Rares and other NPCs with a minimap icon are found from much further away. It doesn't search the whole zone.
- **Quests:** the quest must be in your quest log, since that's how the game knows which NPCs belong to it. The badge learns each quest NPC's name once it has been seen, so the scan has to find one before a click can target it. Needs a client with the modern tooltip system (Retail and newer Classic clients).
- **Waypoints:** a waypoint you placed yourself is never replaced automatically.
- **Nameplates:** turn on **enemy nameplates** (press V). Friendly NPC nameplates are off by default in WoW, so NPC Sonar turns them on while it scans (an option in the window) and puts your setting back afterwards.
- **Raid groups:** placing a raid marker needs raid leader or assist. In a party or solo, anyone can mark.
- **Instances (Midnight):** Blizzard hides NPC names from addons inside instances, so automatic detection can't work there. While scanning, clicking the badge still finds and marks the NPC.
- **No automatic raid markers:** Blizzard only allows raid markers and pings from a click or keypress, so NPC Sonar marks automatically on your screen and leaves the real marker to your click.
- **The click clears your target first:** if the NPC isn't nearby, clicking the badge just leaves you with no target.
- **Combat:** Blizzard locks the badge during combat. If you start a scan or change the name or marker mid-fight, the badge updates when combat ends.

## Supported versions

Retail and the Classic clients, from Classic Era through Mists of Pandaria Classic.

## Feedback

Bug reports and ideas are welcome. If something isn't being found, please include the output of `/npcsonar debug`, typed while the NPC is targeted.

## AI disclosure

I used AI (Claude Opus 5.5 through Claude Code) throughout the normal development process:

- **Code:** most of the code was written with AI assistance.
- **Code review:** the AI reviewed changes for bugs before I committed them.
- **Documentation:** the README, this page and the commit messages were written with AI and edited by me.
- **Ideas and design:** the idea and all the features are mine. I decided what the addon does and how it should behave.
- **Testing:** I tested everything myself, in game.
- **Art:** the sonar badge, the addon logo, the ripple animation, the object effects and a couple of small icons were made with AI help. They're drawn by small Python scripts from simple shapes like circles and lines. No AI image generator was used, and no one else's art is included.
- **Audio:** none. The addon doesn't ship any sound files and only uses the game's built-in sounds.
