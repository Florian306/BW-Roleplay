-- ============================================================================
-- UniCore Banking - Locations Configuration
-- ============================================================================

print("[Banking DEBUG] Loading config/locations.lua...")

Config.Locations = {}

-- ============================================================================
-- BANKS (Full Service)
-- ============================================================================

Config.Locations.Banks = {
    {
        name = 'Pacific Standard Bank',
        coords = vector3(241.73, 227.65, 106.29),
        heading = 160.0,
        blip = {
            enabled = true,
            sprite = 108,
            color = 2,
            scale = 0.8,
            label = 'Pacific Standard Bank'
        }
    },
    {
        name = 'Fleeca Bank (Legion Square)',
        coords = vector3(149.46, -1040.53, 29.37),
        heading = 340.0,
        blip = {
            enabled = true,
            sprite = 108,
            color = 2,
            scale = 0.7,
            label = 'Fleeca Bank'
        }
    },
    {
        name = 'Fleeca Bank (Hawick Ave)',
        coords = vector3(-1212.98, -330.84, 37.79),
        heading = 27.0,
        blip = {
            enabled = true,
            sprite = 108,
            color = 2,
            scale = 0.7,
            label = 'Fleeca Bank'
        }
    },
    {
        name = 'Fleeca Bank (Del Perro)',
        coords = vector3(-2962.71, 482.93, 15.70),
        heading = 87.0,
        blip = {
            enabled = true,
            sprite = 108,
            color = 2,
            scale = 0.7,
            label = 'Fleeca Bank'
        }
    },
    {
        name = 'Fleeca Bank (Great Ocean Hwy)',
        coords = vector3(-112.22, 6469.91, 31.63),
        heading = 135.0,
        blip = {
            enabled = true,
            sprite = 108,
            color = 2,
            scale = 0.7,
            label = 'Fleeca Bank'
        }
    },
    {
        name = 'Fleeca Bank (Route 68)',
        coords = vector3(1175.07, 2706.64, 38.09),
        heading = 180.0,
        blip = {
            enabled = true,
            sprite = 108,
            color = 2,
            scale = 0.7,
            label = 'Fleeca Bank'
        }
    }
}

-- ============================================================================
-- ATMs (Deposit/Withdraw Only)
-- ============================================================================

Config.Locations.ATMs = {
    -- Los Santos
    { coords = vector3(89.75, 2.35, 68.31),       heading = 160.0 },
    { coords = vector3(-282.28, -224.33, 36.06),  heading = 250.0 },
    { coords = vector3(-256.22, -716.01, 33.53),  heading = 70.0 },
    { coords = vector3(-203.81, -861.37, 30.27),  heading = 340.0 },
    { coords = vector3(118.60, -883.60, 31.12),   heading = 70.0 },
    { coords = vector3(-846.30, -341.28, 38.68),  heading = 120.0 },
    { coords = vector3(-721.13, -415.56, 34.98),  heading = 180.0 },
    { coords = vector3(-526.64, -1222.97, 18.45), heading = 340.0 },
    { coords = vector3(-1315.73, -834.89, 16.96), heading = 305.0 },
    { coords = vector3(-1109.73, -1690.81, 4.37), heading = 215.0 },
    { coords = vector3(-660.71, -854.48, 24.48),  heading = 0.0 },
    { coords = vector3(-594.61, -1161.24, 22.32), heading = 270.0 },
    { coords = vector3(-1570.20, -547.37, 34.96), heading = 215.0 },
    { coords = vector3(-1415.48, -211.84, 46.50), heading = 140.0 },
    { coords = vector3(-1430.12, -211.15, 46.50), heading = 140.0 },
    { coords = vector3(33.18, -1348.23, 29.50),   heading = 0.0 },
    { coords = vector3(129.22, -1292.18, 29.27),  heading = 210.0 },
    { coords = vector3(287.82, -1282.32, 29.64),  heading = 270.0 },
    { coords = vector3(289.01, -1256.78, 29.44),  heading = 270.0 },
    { coords = vector3(296.14, -894.14, 29.23),   heading = 340.0 },
    { coords = vector3(295.74, -896.09, 29.22),   heading = 340.0 },
    { coords = vector3(1138.23, -468.94, 66.73),  heading = 75.0 },
    { coords = vector3(1077.78, -776.54, 58.24),  heading = 180.0 },
    { coords = vector3(527.26, -160.76, 57.09),   heading = 0.0 },
    { coords = vector3(-165.16, 232.70, 94.92),   heading = 90.0 },
    { coords = vector3(-165.16, 234.77, 94.92),   heading = 90.0 },

    -- Sandy Shores
    { coords = vector3(1701.21, 6426.56, 32.76),  heading = 245.0 },
    { coords = vector3(1735.29, 6410.52, 35.04),  heading = 245.0 },
    { coords = vector3(1822.64, 3682.85, 34.28),  heading = 30.0 },

    -- Paleto Bay
    { coords = vector3(-386.73, 6046.08, 31.50),  heading = 45.0 },
    { coords = vector3(-283.00, 6226.09, 31.50),  heading = 315.0 },

    -- Grapeseed
    { coords = vector3(1686.75, 4815.81, 42.01),  heading = 90.0 },

    -- Harmony
    { coords = vector3(1171.54, 2702.55, 38.18),  heading = 0.0 },

    -- Grand Senora Desert
    { coords = vector3(2558.68, 350.99, 108.62),  heading = 0.0 },
    { coords = vector3(2558.05, 389.47, 108.62),  heading = 180.0 }
}

-- ============================================================================
-- ATM MODELS (Auto-detect)
-- ============================================================================

Config.Locations.ATMModels = {
    `prop_atm_01`,
    `prop_atm_02`,
    `prop_atm_03`,
    `prop_fleeca_atm`
}
