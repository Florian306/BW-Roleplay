Config = {}

-- 1. Spawn on the East Beach cove near the burning wreckage
Config.Spawn = {
    coords = vector4(4985.2, -5265.4, 2.0, 45.0)
}

-- Injured Comrade NPC Elias sitting by the fire
Config.EliasComrade = {
    enabled = true,
    model = 'g_m_y_mexgang_01',
    coords = vector4(4987.1, -5263.2, 2.1, 80.0)
}

-- 2. Shipwreck & Supply Crate Location (~110m further northwest at a cartel outpost)
Config.SupplyCrate = {
    coords = vector3(4905.8, -5220.1, 2.5),
    prop = 'prop_box_wood02a'
}

-- Hostile Cartel Guards stationed along the path between checkpoints
Config.CartelGuards = {
    enabled = true,
    model = 'g_m_y_mexgang_01',
    weapon = 'WEAPON_PISTOL',
    locations = {
        vector4(4945.0, -5240.0, 2.2, 310.0), -- Outpost Guard 1 (between beach & crate)
        vector4(4895.0, -5210.0, 3.0, 140.0), -- Outpost Guard 2 (guarding supply crate)
        vector4(4850.0, -5170.0, 2.5, 200.0)  -- Outpost Guard 3 (overlooking boat dock)
    }
}

-- 3. Escape Boat (~140m further west at the hidden dock cove)
Config.EscapeBoat = {
    enabled = true,
    model = 'dinghy',
    coords = vector4(4815.5, -5150.2, -1.2, 240.0),
    fuel = 50.0
}

-- 4. Cartel Pursuit Boat stationed on deep open water off the coast
Config.PursuitBoat = {
    enabled = true,
    model = 'dinghy',
    coords = vector4(4740.0, -5120.0, 0.0, 110.0)
}

-- CHAPTER 2: UNTERGETAUCHT IN LOS SANTOS (ILLEGAL IMMIGRANT QUEST)
Config.Chapter2 = {
    Mateo = {
        model = 'ig_paper',
        coords = vector4(-1602.5, -1044.8, 2.5, 320.0)
    },
    NicoForger = {
        model = 'g_m_y_famdnf_01',
        coords = vector4(-223.5, -1328.2, 30.8, 140.0)
    }
}
