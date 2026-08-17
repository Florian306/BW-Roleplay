return {
    locations = {
        main = {
            label = 'Trucker Depot',
            coords = vec3(153.0, -3211.68, 5.91),
            size = vec3(3.0, 3.0, 5.0),
            markerType = 2,
            markerRadius = 10.0,
            interactionsRadius = 5.0,
            rotation = 274.5,
            icon = 'fa-solid fa-truck',
            debug = false
        },
        vehicle = {
            label = 'Truck Parking',
            coords = vec3(132.91, -3203.84, 4.86),
            markerType = 2,
            markerRadius = 10.0,
            interactionsRadius = 5.0,
            rotation = 265.9,
            debug = false
        },
        forklift = {
            coords = vec4(140.92, -3190.61, 4.86, 179.03), -- Where forklift spawns
            palletSpawns = { -- Where pallets spawn to be picked up
                vec4(146.9, -3184.01, 4.86, 24.9),
                vec4(141.52, -3183.64, 4.86, 91.33),
                vec4(135.82, -3183.62, 4.86, 89.91)
            }
        },
        trailer = {
            coords = vec4(160.18, -3196.16, 4.99, 269.85), -- Where trailer spawns to be loaded
        },
        -- Delivery destinations (industrial/factory locations)
        stores = {
            {
                label = 'Maze Bank Arena (Lager)',
                coords = vec3(-365.47, -1467.26, 30.04),
                size = vec3(40.0, 40.0, 5.0),
                rotation = 90.0,
                debug = false
            },
            {
                label = 'Fleeca Bau GmbH (Baustelle Hafen)',
                coords = vec3(868.79, -2994.28, 5.9),
                size = vec3(40.0, 40.0, 5.0),
                rotation = 180.0,
                debug = false
            },
            {
                label = 'LSC Autoteile Lager (La Mesa)',
                coords = vec3(868.18, -2114.48, 29.55),
                size = vec3(40.0, 40.0, 5.0),
                rotation = 135.0,
                debug = false
            },
            {
                label = 'Gruppe 6 Sicherheitslager',
                coords = vec3(2506.24, -384.19, 93.16),
                size = vec3(40.0, 40.0, 5.0),
                rotation = 90.0,
                debug = false
            },
            {
                label = 'Zancudo Logistik-Depot',
                coords = vec3(-2445.43, 3267.34, 101.47),
                size = vec3(40.0, 40.0, 5.0),
                rotation = 45.0,
                debug = false
            },
            {
                label = 'Paleto Sägewerk',
                coords = vec3(-274.39, 6244.68, 31.65),
                size = vec3(40.0, 40.0, 5.0),
                rotation = 0.0,
                debug = false
            },
            {
                label = 'Merryweather Hafen-Terminal',
                coords = vec3(1241.47, -3000.45, 5.9),
                size = vec3(40.0, 40.0, 5.0),
                rotation = 270.0,
                debug = false
            },
            {
                label = 'Sandy Shores Raffinerie',
                coords = vec3(1729.38, 2520.93, 45.8),
                size = vec3(40.0, 40.0, 5.0),
                rotation = 180.0,
                debug = false
            },
            {
                label = 'Alamo Chemiewerk',
                coords = vec3(1135.0, 2135.0, 52.0),
                size = vec3(40.0, 40.0, 5.0),
                rotation = 90.0,
                debug = false
            },
            {
                label = 'Elysian Island Containerhafen',
                coords = vec3(425.95, -2970.39, 5.9),
                size = vec3(40.0, 40.0, 5.0),
                rotation = 270.0,
                debug = false
            },
            {
                label = 'Davis Industriepark',
                coords = vec3(180.41, -1960.15, 20.82),
                size = vec3(40.0, 40.0, 5.0),
                rotation = 0.0,
                debug = false
            },
            {
                label = 'Strawberry Brauerei',
                coords = vec3(-42.87, -1761.31, 28.93),
                size = vec3(40.0, 40.0, 5.0),
                rotation = 45.0,
                debug = false
            },
        },
        vehicles = {
            {
                model = 'phantom',
                label = 'Phantom (Level 1)',
                level = 1,
                price = 250
            },
            {
                model = 'hauler',
                label = 'Hauler (Level 3)',
                level = 3,
                price = 500
            },
            {
                model = 'packer',
                label = 'Packer (Level 5)',
                level = 5,
                price = 750
            }
        },
        contracts = {
            {
                id = 'standard_pallets',
                title = 'Standardfracht – Industriepaletten',
                description = 'Liefere Standardpaletten an eine Fabrik oder ein Industrielager in der Stadt.',
                cargoType = 'standard',
                trailerModel = 'trailers',
                category = 'industry',
                level = 1,
                multiplier = 1.0,
                xpReward = 150
            },
            {
                id = 'construction_steel',
                title = 'Baustahllieferung',
                description = 'Schwere Stahlträger für eine Baustelle. Hohe Nutzlast, niedriges Tempo empfohlen.',
                cargoType = 'heavy',
                trailerModel = 'trailerlogs',
                category = 'construction',
                level = 1,
                multiplier = 1.2,
                xpReward = 180
            },
            {
                id = 'fragile_machinery',
                title = 'Empfindliche Maschinen',
                description = 'Transportiere Präzisionsmaschinen für eine Fabrik. Schäden mindern die Bezahlung erheblich.',
                cargoType = 'fragile',
                trailerModel = 'trailers2',
                category = 'industry',
                level = 2,
                multiplier = 1.5,
                xpReward = 250
            },
            {
                id = 'chemical_barrels',
                title = 'Industriechemikalien',
                description = 'Fässer mit chemischen Verbindungen für ein Werk. Vorsicht bei Kollisionen.',
                cargoType = 'hazmat',
                trailerModel = 'tanker',
                category = 'chemical',
                level = 2,
                multiplier = 1.6,
                xpReward = 280
            },
            {
                id = 'reefer_pharma',
                title = 'Pharma-Kühlfracht (Eilt!)',
                description = 'Temperaturempfindliche Medikamente. Liefere innerhalb von 8 Minuten, sonst verfällt die Ware.',
                cargoType = 'refrigerated',
                trailerModel = 'trailers2',
                category = 'pharma',
                level = 3,
                multiplier = 2.0,
                xpReward = 350,
                timeLimit = 480
            },
            {
                id = 'military_supplies',
                title = 'Militärische Versorgungsgüter',
                description = 'Geheime Ausrüstung für einen Sicherheitskontraktnehmer. Absolute Pünktlichkeit gefordert.',
                cargoType = 'classified',
                trailerModel = 'trailers',
                category = 'military',
                level = 4,
                multiplier = 2.5,
                xpReward = 420
            },
            {
                id = 'fuel_tanker',
                title = 'Treibstofflieferung – Raffinerie',
                description = 'Fülle den Tanker und liefere Rohöl oder Kerosin an eine Raffinerie. Höchstes Gefahrenpotenzial.',
                cargoType = 'hazmat',
                trailerModel = 'tanker',
                category = 'chemical',
                level = 5,
                multiplier = 3.0,
                xpReward = 500
            },
            {
                id = 'oversized_cargo',
                title = 'Schwertransport – Industrieanlage',
                description = 'Überbreite Industrieanlage auf dem Tieflader. Erfordert erfahrenen Fahrer und maximale Vorsicht.',
                cargoType = 'oversized',
                trailerModel = 'trailerlogs',
                category = 'construction',
                level = 5,
                multiplier = 3.5,
                xpReward = 600
            }
        }
    }
}


