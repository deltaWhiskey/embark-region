# embark-region
WARNING! This is an early prototype, and is buggy. You probably shouldn't try to use this version. :)

DFHack Lua script that names the world region under your cursor on the embark screen, including regions too small for legends mode to list.

Tested with Dwarf Fortress v53.15

# install
Requires that DFHack be installed

Place embark-region.lua in hack/scripts

Launch Dwarf Fortress with DFHack

The readout enables itself. Go to the embark site selection screen and it appears in the upper left.

If Dwarf Fortress was already running when you added the file, run this in the DFHack console once:

> :lua require('plugins.overlay').rescan()

# usage
Move the mouse over the world map. The readout names the region under the pointer, its size, how much of its vegetation is dead, whether corpses reanimate there, and any evil weather that falls on it.

For example:

> The Forests of Brutalizing  (45,112)
>
> size 1, 100% dead, reanimating
>
> evil cloud, evil smoke

Type "embark-region" in the DFHack console to print the same once, without the overlay.

Turn the readout off and on with:

> overlay disable embark-region.region

> overlay enable embark-region.region

# why
Dwarf Fortress generates subregions as small as a single world tile. Legends mode does not list them, so a region can hold evil weather, dead vegetation and reanimating corpses without appearing anywhere you can browse. They are still on the map, and you can still embark on them.
