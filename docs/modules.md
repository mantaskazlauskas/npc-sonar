# Modules and Core registries

Core (`NpcSonar/Core.lua`) owns the saved variables (`NpcSonarDB`, as `ns.db`),
the scan and the nameplate overlays. Feature files plug into it without Core
listing them by name.

## Settings: `ns.RegisterSetting(key, default, allowed)`

A module declares its own saved settings at file scope. On `ADDON_LOADED`
Core fills each missing one from its default, and resets a saved value that
isn't in `allowed` (when given) — the same rule Core applies to its own
`DEFAULTS`. Settings live flat in `NpcSonarDB` next to Core's.

Keys keep their old names when a setting moves between files (`pingSize`
moved from Core to Effects.lua), so saved values carry over.

## Window tabs: `ns.RegisterTab(def)`

```lua
ns.RegisterTab({
    title = "Effects",
    build = function(page, width) ... return contentHeight end,
    refresh = function() ... end,
})
```

`UI.lua` builds the window on first open: its own **Scan** tab first, then
registered tabs in registration order. Each gets a page under the tab bar,
`width` wide; `build` lays it out and returns its height, which the window
uses for its own height while that tab is shown. `refresh` runs from
`ns.Refresh()` (after any setting change). Start/Stop stay under every tab.
With no registered tabs, the tab bar is left out.

## Stubs

Where Core calls into a module, Core defines a do-nothing default first and
the module replaces it (Core loads first in the `.toc`). Removing the module
leaves the stub. Example: `ns.NewRipple` returns nil without Effects.lua, and
plates get their marker with no ripple.

Known gap: the marker size and height are Core's settings, but their controls
are on the Effects tab, so without Effects.lua they keep their saved values
with nothing in the window to change them. Accepted: they belong next to the
ripple settings, and the preview needs them.

## Shared widgets

`Style.lua` is the widget kit (`S.Button`, `S.Toggle`, `S.Stepper`,
`S.Tooltip`, ...). It knows nothing about features; build tabs from it
rather than copying widget code.
