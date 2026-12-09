#!/usr/bin/env python3
"""
Load NPC Sonar into Lua 5.1 against a stubbed WoW API and run the suites.

harness.lua stubs the client; the addon files are the shipping ones, loaded in
.toc order. Each scenario leaves some files out, to check that a module can be
removed from the .toc.

    pip install lupa
    python tests/run.py
"""

import pathlib
import sys

try:
    from lupa.lua51 import LuaRuntime  # WoW runs Lua 5.1
except ImportError:
    sys.exit("tests need lupa: pip install lupa")

HERE = pathlib.Path(__file__).resolve().parent
ADDON = HERE.parent / "NpcSonar"

# scenario -> (suite, files left out of the .toc[, prelude run before the addon])
SCENARIOS = {
    "objects": ("suite_objects.lua", set()),
    "npc effects": ("suite_npc_effects.lua", set()),
    "colours": ("suite_colors.lua", set()),
    "login": ("suite_login.lua", set()),
    "window": ("suite_window.lua", set()),
    "rarescanner": ("suite_rarescanner.lua", set()),
    "rarescanner with quests": ("suite_rarescanner_quests.lua", set(), "prelude_quests.lua"),
    "upgrade from ripple Off": ("suite_upgrade.lua", set()),
    "without Objects.lua": ("suite_removed.lua", {"Objects.lua"}),
    "without Effects.lua": ("suite_removed.lua", {"Effects.lua"}),
    "without EffectStyles.lua": ("suite_removed.lua", {"EffectStyles.lua"}),
    "without Marker.lua": ("suite_removed.lua", {"Marker.lua"}),
    "without Sound.lua": ("suite_removed.lua", {"Sound.lua"}),
    "without RareScannerLink.lua": ("suite_removed.lua", {"RareScannerLink.lua"}),
}


def addon_files(skip):
    for line in (ADDON / "NpcSonar.toc").read_text(encoding="utf-8").splitlines():
        line = line.strip()
        # Libs are third-party and only used for the minimap button.
        if line and not line.startswith(("#", "Libs\\")) and line not in skip:
            yield line


def main():
    failed = 0
    for name, (suite, skip, *prelude) in SCENARIOS.items():
        print("#### " + name)
        lua = LuaRuntime(unpack_returned_tuples=True)
        run = lua.eval("function(src, name, ...) return assert(loadstring(src, '@' .. name))(...) end")
        run((HERE / "harness.lua").read_text(encoding="utf-8"), "harness.lua")
        lua.globals().HAS_OBJECTS = "Objects.lua" not in skip
        for f in prelude:
            run((HERE / f).read_text(encoding="utf-8"), f)
        ns = lua.table()
        for f in addon_files(skip):
            run((ADDON / f).read_text(encoding="utf-8"), f, "NpcSonar", ns)
        run((HERE / suite).read_text(encoding="utf-8"), suite, ns)
        failed += lua.eval("FAILED")
    print("%d FAILED" % failed if failed else "all passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
