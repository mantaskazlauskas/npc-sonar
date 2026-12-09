# Modules and Core registries

Core (`NpcSonar/Core.lua`) owns the saved variables (`NpcSonarDB`, as `ns.db`),
the scan and the nameplate overlays. Feature files plug into it without Core
listing them by name.

## Settings: `ns.RegisterSetting(key, default, allowed)`

A module declares its own saved settings at file scope. On `ADDON_LOADED`
Core fills each missing one from its default, and resets a saved value that
isn't in `allowed` (when given) — the same rule Core applies to its own
`DEFAULTS`. `allowed` is a list of values or a function that says whether a
value is allowed (`ns.IsHexColor` for picked colours). Settings live flat in
`NpcSonarDB` next to Core's.

## Colours: `ns.HexColor(hex)`, `ns.ToHex(r, g, b)`, `ns.IsHexColor(v)`

Colours the player picks are saved as `"RRGGBB"` text. `ns.HexColor` turns one
into the `{ r, g, b }` table effects take, the same table every time for the
same text: the ripple re-tints its rings only when the table changes.
`ns.PING_HEX` / `ns.PING_COLOR` is the sonar blue, the default.
`ns.Style.ColorSwatch(parent, text, get, set)` is the swatch that opens the
game's colour picker (both its Retail 10.2.5+ API and the older one); `get`
and `set` deal in hex. Picks are set live; Cancel sets the old colour.

Keys keep their old names when a setting moves between files (`pingSize`
moved from Core to Effects.lua), so saved values carry over.

## Migrations: `ns.RegisterMigration(fn)`

`fn(db)` gets the raw `NpcSonarDB` on `ADDON_LOADED`, before any setting is
filled or checked. Use it when a saved value stops being allowed but means
something to carry over: the check would otherwise reset it first. Effects.lua
turns the old `rippleMode = "off"` into `npcEffectOn = false` this way.

## Window tabs: `ns.RegisterTab(def)`

```lua
ns.RegisterTab({
    title = "Effects",
    build = function(page, width) ... return contentHeight end,
    refresh = function() ... end,
})
```

`UI.lua` builds the window on first open: its own **Scan** tab first, then
registered tabs in registration order (`.toc` order: Marker, Effects, Sound,
Objects). Scan is only about which NPCs to find and how to track and target
them; how a match is pointed out goes on the other tabs. Each gets a page under the tab bar,
`width` wide; `build` lays it out and returns its height, which the window
uses for its own height while that tab is shown. The window is pinned by its
top-left corner (saved as `NpcSonarDB.point`), so switching tabs grows or
shrinks it downward and the tab bar stays where it is. `refresh` runs from
`ns.Refresh()` (after any setting change). Start/Stop stay under every tab.
With no registered tabs, the tab bar is left out.

## Scan-tab options: `ns.RegisterScanOption(def)`

`{ key, text, tooltip?, available?, onChange? }`: an on/off toggle for a saved
true/false setting (register it with `ns.RegisterSetting`), listed under the
Scan tab's own toggles. `available` is asked when the window is built; false
leaves the toggle out, for an option that needs another addon
(RareScannerLink.lua).

## Watched names: `ns.Watch(name, seconds, replace)`

Asks the scan to mark NPCs named `name` (exact match, case ignored) for
`seconds`, without announcing them: for finds another addon has already
announced. They are kept apart from the player's rows: a Start keeps them, and
they go on Stop, on expiry, or when the NPC is seen dead (whatever "Stop
looking for an NPC once it dies" says). With no scan running, one is started
without the rows, and without ending a paused automatic quest scan.
`replace` forgets the other watched names first; `ns.Unwatch()` forgets all.
The badge macro includes them, and Quests.lua asks `ns.NothingLeft()` before
stopping a scan whose quests are done. Used by RareScannerLink.lua ([rarescanner.md](rarescanner.md)).

## Commands and debug: `ns.RegisterCommand(name, fn)`, `ns.RegisterDebug(fn)`

`fn(rest)` runs for `/npcsonar <name> <rest>`. Registered words are checked
before anything else, so they can't be the first word of a scanned name.
`RegisterDebug` adds lines to `/npcsonar debug`. Core's older commands are
still an if-chain in `Core.lua`; new ones should register.

## Game settings: `ns.RegisterCVarOption(def)`

`Pin.lua` is the only file that writes CVars. It saves the player's values
(`NpcSonarDB.pinBackup`), puts them back, and waits out combat.

```lua
ns.RegisterCVarOption({
    option = "markObjects",  -- the saved setting that turns it on
    always = true,           -- hold while the setting is on; without it, only during a scan
    sets = { { { cvar = "SoftTargetInteract", value = "3", min = 3 }, ... } },
})
```

The first set whose first CVar exists is used. A CVar already between `min` and
`max` (either may be left out) is left alone. An optional `active` function can
hold the option back for now. Call `ns.UpdatePinning()` after changing the
setting or what `active` answers. Read CVars with `ns.ReadCVar`.

The server sends its copy of account-wide CVars around login and can overwrite
ours, so `Pin.lua` sets them again on `VARIABLES_LOADED` and 5 s after login.

## Effects: `ns.RegisterEffectStyle(def)`

`{ id, label, new = function(owner) ... end }`. `new` returns an object with
`:PlayAround(size, color)` and `:Stop()`. The Effects tab (NPCs) and the
Objects tab offer whatever is registered. Play one with
`ns.PlayEffect(holder, id, size, color)`, which falls back to the first effect
when `id` is gone. Animate with `ns.NewDriver(owner, anim)`, which calls
`anim:Update(elapsed)` and stops it on its first error.

## Stubs

Where Core calls into a module, Core defines a do-nothing default first and
the module replaces it (Core loads first in the `.toc`). Removing the module
leaves the stub. Example: `ns.NewPlateEffect` returns nil without Effects.lua,
and plates get their marker with no effect.

Some tabs only hold controls for Core's settings: Marker.lua (the nameplate
marker's switch, default marker, size and height) and Sound.lua (the default
sound). Removing one leaves the settings at their saved values with no control
in the window. The Effects preview still draws the marker from Core's settings.

## Shared widgets

`Style.lua` is the widget kit (`S.Button`, `S.Toggle`, `S.Stepper`,
`S.Tooltip`, ...). It knows nothing about features; build tabs from it
rather than copying widget code.
