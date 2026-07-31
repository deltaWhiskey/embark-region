-- Names the world region under the embark cursor.
--@ module=true
--[====[
embark-region
=============

Tags: embark | inspection | interface

Shows which world region the mouse is over on the embark site selection
screen, along with the region's size, how much of its vegetation is dead,
whether corpses reanimate there, and any evil weather that falls on it.

Regions only one or two tiles across do not appear in legends mode, but
they exist on the map and can be embarked on. This makes them findable.

The readout is an overlay widget and enables itself when first loaded.

Usage
-----

    embark-region

Prints the region under the mouse once, to the console, without using the
overlay.

Examples
--------

embark-region
    Report the region currently under the mouse.

overlay disable embark-region.region
    Turn off the on-screen readout.

overlay enable embark-region.region
    Turn the on-screen readout back on.
]====]

local overlay = require('plugins.overlay')

-- name an evil weather material the same way the evil-weather script does.
-- generated weather names itself with STATE_NAME_ADJ, and a state with no
-- adjective of its own keeps the space where one would go.
local function weather_name(material)
    local name = material.material.state_name.Gas

    if string.find(material.id, 'EVIL_RAIN', 1, true) then
        name = material.material.state_name.Liquid
    end

    if name == '' then
        for _, state in pairs(material.material.state_name) do
            if state ~= '' then
                name = state
                break
            end
        end
    end

    return string.match(name, '^%s*(.-)%s*$')
end

-- map each world tile to the position of the region occupying it, taken from
-- the regions' own coordinate lists
local function build_tile_map()
    local tiles = {}

    for position, region in pairs(df.global.world.world_data.regions) do
        local coords = region.region_coords

        for i = 0, #coords.x - 1 do
            local x = coords.x[i]

            if tiles[x] == nil then
                tiles[x] = {}
            end

            tiles[x][coords.y[i]] = position
        end
    end

    return tiles
end

-- map region positions to a description of the evil weather occurring there
local function build_weather_map()
    local by_material = {}

    for _, interaction in pairs(df.global.world.raws.interactions.all) do
        for i = 0, #interaction.targets - 1 do
            local target = interaction.targets[i]

            -- only material targets carry mat_type and mat_index, and
            -- mat_index identifies a material only alongside its mat_type
            if df.interaction_target_materialst:is_instance(target)
                    and target.mat_type == 0 then

                local id = target.mat_index

                if by_material[id] == nil then
                    by_material[id] = {}
                end

                table.insert(by_material[id], interaction.id)
            end
        end
    end

    local by_interaction = {}

    for id, material in pairs(df.global.world.raws.inorganics.all) do
        local kind

        if string.find(material.id, 'EVIL_RAIN', 1, true) then
            kind = 'evil rain'
        elseif string.find(material.id, 'EVIL_CLOUD', 1, true) then
            kind = 'evil cloud'
        end

        if kind and by_material[id] then
            for _, interaction_id in pairs(by_material[id]) do
                by_interaction[interaction_id] = kind .. ', ' .. weather_name(material)
            end
        end
    end

    local weather = {}

    for _, instance in pairs(df.global.world.interaction_instances.all) do
        local description = by_interaction[instance.interaction_id]

        if description then
            weather[instance.source_context.region_index] = description
        end
    end

    return weather
end

-- both maps are built once per world and reused on every frame
local cache = {}

local function get_cache()
    local regions = df.global.world.world_data.regions

    if cache.count ~= #regions then
        cache.count = #regions
        cache.tiles = build_tile_map()
        cache.weather = build_weather_map()
    end

    return cache
end

local function lookup(x, y)
    local data = get_cache()
    local column = data.tiles[x]
    local position = column and column[y]

    if position == nil then
        return nil
    end

    local region = df.global.world.world_data.regions[position]
    local detail = string.format('size %d', region.size)

    if region.dead_percentage ~= 0 then
        detail = detail .. string.format(', %d%% dead', region.dead_percentage)
    end

    if region.reanimating then
        detail = detail .. ', reanimating'
    end

    return {
        name = dfhack.translation.translateName(region.name, true),
        detail = detail,
        weather = data.weather[position],
    }
end

local function get_embark_screen()
    local screen = dfhack.gui.getDFViewscreen(true)

    if df.viewscreen_choose_start_sitest:is_instance(screen) then
        return screen
    end

    return nil
end

-- neighbor_hover_ax/ay holds the world tile under the mouse. The other
-- position fields on this screen track the selected embark site or the view
-- centre, and do not follow the pointer.
local function hovered_tile(screen)
    return screen.neighbor_hover_ax, screen.neighbor_hover_ay
end

EmbarkRegionOverlay = defclass(EmbarkRegionOverlay, overlay.OverlayWidget)
EmbarkRegionOverlay.ATTRS{
    desc = 'Names the world region under the embark cursor.',
    default_pos = {x = 2, y = 2},
    default_enabled = true,
    viewscreens = 'choose_start_site',
    frame = {w = 60, h = 3},
}

function EmbarkRegionOverlay:onRenderBody(dc)
    local screen = get_embark_screen()

    if screen == nil then
        return
    end

    local x, y = hovered_tile(screen)
    local found = lookup(x, y)

    if found == nil then
        return
    end

    dc:seek(0, 0):string(string.format('%s  (%d,%d)', found.name, x, y), COLOR_WHITE)
    dc:seek(0, 1):string(found.detail, COLOR_GREY)

    if found.weather then
        dc:seek(0, 2):string(found.weather, COLOR_LIGHTMAGENTA)
    end
end

OVERLAY_WIDGETS = {
    region = EmbarkRegionOverlay,
}

if dfhack_flags.module then
    return
end

local screen = get_embark_screen()

if screen == nil then
    qerror('must be run from the embark site selection screen')
end

local x, y = hovered_tile(screen)
local found = lookup(x, y)

if found == nil then
    print(string.format('(%d,%d) no region under the cursor', x, y))
else
    print(string.format('(%d,%d) %s -- %s', x, y, found.name, found.detail))

    if found.weather then
        print('  ' .. found.weather)
    end
end
