-- ============================================================================
-- UniCore Banking - ATM Tycoon & Banking Tycoon Configuration
-- ============================================================================

print("[Banking DEBUG] Loading config/atm_tycoon.lua...")

Config.ATMTycoon = {
    Enabled = true,

    -- Limits & Pricing
    MaxATMsPerPlayer = 3,       -- How many ATMs a player can own simultaneously.
    ATMPricePreplaced = 250000, -- Price to buy a pre-placed ATM (e.g., at Fleeca)
    HardwareKitPrice = 150000,  -- Price of the 'atm_hardware_kit' item (used in shops)

    -- Cash Cassette System (Geldkassetten) - 3 Größen
    -- Preis = Wert (kein Aufschlag). Gewinn = Abhebegebühr der Nutzer!
    CassetteTypes = {
        {
            itemName = 'atm_cassette_s',  -- ESX Item-Name
            label    = 'Kassette Klein',
            value    = 5000,              -- Füllt 5.000€ in den ATM
            price    = 5000,              -- Kostet 5.000€
        },
        {
            itemName = 'atm_cassette_m',
            label    = 'Kassette Mittel',
            value    = 20000,
            price    = 20000,
        },
        {
            itemName = 'atm_cassette_l',
            label    = 'Kassette Groß',
            value    = 50000,
            price    = 50000,
        },
    },
    MaxCassettesPerBuy = 10, -- Max. Kassetten auf einmal kaufen
    MaxCash = 500000,        -- Maximaler Bargeldbestand des ATMs

    -- Cassette Shop Locations (ox_target sphere zones)
    -- Tip: Any coordinates inside a store work. Use /coords in-game to find spots.
    CassetteShops = {
        {
            label = 'Ammu-Nation Tresor-Versorgung',
            coords = vector3(22.5, -1105.6, 29.8), -- Ammu-Nation LS
            heading = 0.0,
            radius = 1.2,
            blip = {
                sprite = 402, -- ATM icon
                color = 2,    -- Green
                scale = 0.7,
                label = 'Geldkassetten Shop'
            }
        },
        {
            label = 'Sicherheitsdienst Depot',
            coords = vector3(-52.6, -1753.0, 29.4), -- near LS Airport
            heading = 0.0,
            radius = 1.2,
            blip = {
                sprite = 402,
                color = 2,
                scale = 0.7,
                label = 'Geldkassetten Shop'
            }
        },
    },

    -- Technical & Security
    MaxCapacityBase = 100000, -- Base cash capacity of a new ATM
    AllowedProps = {          -- Which props can be bought as "preplaced" or placed via kit
        'prop_atm_01',
        'prop_atm_02',
        'prop_atm_03',
        'prop_fleeca_atm'
    },

    -- Network Sync & Performance
    DrawDistance = 15.0 -- Distance for 3D text / UI targeting
}
