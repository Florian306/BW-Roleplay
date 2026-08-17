Config = {}

Config.Locations = {
    ['airport'] = {
        pedCoords = vec4(-1034.12, -2733.32, 19.17, 340.78), -- Example LSIA coords
        spawnCoords = vec4(-1032.35, -2730.98, 19.08, 237.11),
        pedModel = 'a_m_y_business_02',
        label = 'Autoverleih Flughafen',
        icon = 'fa-solid fa-car'
    },
    ['hospital'] = {
        pedCoords = vec4(296.5, -590.2, 42.2, 70.0), -- Example Pillbox coords
        spawnCoords = vec4(290.0, -595.0, 43.0, 70.0),
        pedModel = 'a_m_y_business_03',
        label = 'Autoverleih Krankenhaus',
        icon = 'fa-solid fa-car'
    }
}

Config.Vehicles = {
    { model = 'faggio', label = 'Roller (Faggio)', price = 50, deposit = 100 },
    { model = 'blista', label = 'Kompaktwagen (Blista)', price = 150, deposit = 300 },
    { model = 'panto', label = 'Kleinwagen (Panto)', price = 100, deposit = 200 }
}
