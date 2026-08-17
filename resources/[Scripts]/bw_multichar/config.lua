Config = {}

Config.UseOxLib = false -- Set to true to use the default ox_lib context menu instead of the HTML NUI

Config.Locations = {
    {
        pedCoords = vec4(969.25, 72.61, 116.18, 276.55),
        camCoords = vec4(972.2, 72.9, 116.68, 97.27),
    },
    {
        pedCoords = vec4(1104.49, 195.9, -49.44, 44.22),
        camCoords = vec4(1102.29, 198.14, -48.86, 225.07),
    },
    {
        pedCoords = vec4(-2163.87, 1134.51, -24.37, 310.05),
        camCoords = vec4(-2161.7, 1136.4, -23.77, 131.52),
    },
}

-- Default spawn if qbx_spawn is not used
Config.DefaultSpawn = vec4(-1035.71, -2731.87, 13.76, 0.0)

Config.ProfanityWords = {
    ['bad word'] = true
}

Config.LimitNationalities = true
Config.DateFormat = 'YYYY-MM-DD'
Config.DateMin = '1900-01-01'
Config.DateMax = '2006-12-31'
