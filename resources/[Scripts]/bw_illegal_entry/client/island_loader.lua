--[[
-- Cayo Perico Permanent Loader (Disabled for testing)
local cayoIpls = {
    "h4_islandairstrip",
    "h4_islandairstrip_props",
    "h4_islandx_mansion",
    "h4_islandx_mansion_props",
    "h4_islandx_props",
    "h4_islandxdock",
    "h4_islandxdock_props",
    "h4_islandxdock_water_hatch",
    "h4_islandx_terrains",
    "h4_islandx_barriers",
    "h4_islandx_sea_mines",
    "h4_islandx",
    "h4_islandx_disc_ground",
    "h4_islandx_fair",
    "h4_islandx_terrain_01",
    "h4_islandx_terrain_02",
    "h4_islandx_terrain_03",
    "h4_islandx_terrain_04",
    "h4_islandx_terrain_05",
    "h4_islandx_terrain_06",
    "h4_ne_barracks",
    "h4_nw_barracks",
    "h4_se_barracks",
    "h4_sw_barracks",
    "h4_islandx_placement_01_08_mansion",
    "h4_islandx_placement_02_08_mansion",
    "h4_islandx_placement_03_08_mansion",
    "h4_islandx_placement_04_08_mansion",
    "h4_islandx_placement_05_08_mansion",
    "h4_islandx_placement_06_08_mansion",
    "h4_islandx_placement_07_08_mansion",
    "h4_islandx_placement_08_08_mansion",
    "h4_islandx_mansion_guard_fence",
    "h4_islandx_mansion_lockup_01",
    "h4_islandx_mansion_lockup_02",
    "h4_islandx_mansion_lockup_03",
    "h4_islandx_mansion_office",
    "h4_islandx_mansion_vault",
    "h4_mph4_airstrip_interior_01_lod",
    "h4_mph4_terrain_01_long_0",
    "h4_mph4_terrain_03_nc_lod",
    "h4_mph4_terrain_05_nc_lod",
    "h4_mph4_terrain_06_nc_lod",
    "h4_islandairstrip_hangar_props",
    "h4_islandairstrip_doorsclosed",
    "h4_islandairstrip_doorsopen"
}

CreateThread(function()
    SetAiGlobalPathNodesType(1)
    SetScenarioGroupEnabled('Heist_Island_Peds', true)

    -- Request all Cayo IPLs persistently
    for i = 1, #cayoIpls do
        RequestIpl(cayoIpls[i])
    end

    local cayoCenter = vec3(4840.0, -5170.0, 2.0)
    local isNearCayo = false

    while true do
        local pCoords = GetEntityCoords(PlayerPedId())
        local distance = #(pCoords - cayoCenter)
        local near = (distance < 3000.0)

        if near ~= isNearCayo then
            isNearCayo = near
            SetIslandHopperEnabled("HeistIsland", isNearCayo)
            SetToggleMinimapHeistIsland(isNearCayo)
        end

        -- Ensure IPLs stay requested in GTA 5 streaming memory
        for i = 1, #cayoIpls do
            if not IsIplActive(cayoIpls[i]) then
                RequestIpl(cayoIpls[i])
            end
        end

        Wait(3000)
    end
end)
--]]
