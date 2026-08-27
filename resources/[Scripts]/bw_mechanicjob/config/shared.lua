return {
    maxStatusValues = {
        engine = 1000.0,
        body = 1000.0,
        radiator = 100.0,
        axle = 100.0,
        brakes = 100.0,
        clutch = 100.0,
        fuel = 100.0,
        oil = 100.0,
        -- New parts
        transmission = 100.0,
        suspension = 100.0,
        battery = 100.0,
        alternator = 100.0,
        sparkplugs = 100.0,
        exhaust = 100.0,
        steering = 100.0,
        electronics = 100.0,
        fuelpump = 100.0,
        turbo = 100.0,
        drivebelt = 100.0,
        airfilter = 100.0,
        oilfilter = 100.0,
        waterpump = 100.0,
    },
    partWearRates = {
        engine = 0.1,      -- wears very slowly
        body = 0.2,        -- wears very slowly
        radiator = 1.0,
        axle = 0.5,
        brakes = 2.0,      -- wears faster
        clutch = 1.5,
        fuel = 0.5,        -- fuel tank durability
        oil = 3.0,         -- oil wears fastest
        transmission = 0.4,
        suspension = 1.0,
        battery = 0.8,
        alternator = 0.6,
        sparkplugs = 2.5,  -- wears fast
        exhaust = 0.4,
        steering = 0.8,
        electronics = 0.7,
        fuelpump = 0.5,
        turbo = 1.2,
        drivebelt = 2.0,   -- wears fast
        airfilter = 1.5,
        oilfilter = 1.5,
        waterpump = 0.9,
    },
    repairCost = {
        body = 'plastic',
        radiator = 'plastic',
        axle = 'steel',
        brakes = 'iron',
        clutch = 'aluminum',
        fuel = 'plastic',
        oil = 'plastic',
    },
    repairCostAmount = {
        engine = { item = 'car_engineblock', costs = 1 },
        body = { item = 'car_body', costs = 1 },
        radiator = { item = 'car_radiator', costs = 1 },
        axle = { item = 'car_axle', costs = 1 },
        brakes = { item = 'car_brakes', costs = 1 },
        clutch = { item = 'car_clutch', costs = 1 },
        fuel = { item = 'car_fueltank', costs = 1 },
        oil = { item = 'motor_oil', costs = 1 },
        -- New items
        transmission = { item = 'car_transmission', costs = 1 },
        suspension = { item = 'car_suspension', costs = 1 },
        battery = { item = 'car_battery', costs = 1 },
        alternator = { item = 'car_alternator', costs = 1 },
        sparkplugs = { item = 'car_sparkplugs', costs = 1 },
        exhaust = { item = 'car_exhaust', costs = 1 },
        steering = { item = 'car_steering', costs = 1 },
        electronics = { item = 'car_electronics', costs = 1 },
        fuelpump = { item = 'car_fuelpump', costs = 1 },
        turbo = { item = 'car_turbo', costs = 1 },
        drivebelt = { item = 'car_drivebelt', costs = 1 },
        airfilter = { item = 'car_airfilter', costs = 1 },
        oilfilter = { item = 'oil_filter', costs = 1 },
        waterpump = { item = 'car_waterpump', costs = 1 },
    },
    plates = {
        {
            coords = vec4(-340.95, -128.24, 39, 160.0),
            boxData = {
                heading = 340,
                length = 5,
                width = 2.5,
                debugPoly = false
            },
            AttachedVehicle = nil,
        },
        {
            coords = vec4(-327.91, -144.34, 38.86, 70.34),
            boxData = {
                heading = 249,
                length = 6.5,
                width = 5,
                debugPoly = false
            },
            AttachedVehicle = nil,
        },
    },
    locations = {
        exit = vec3(-339.04, -135.53, 39.00),
        duty = vec3(-323.30, -128.79, 39.02),
        stash = vec3(-319.19, -131.90, 37.98),
        vehicle = vec4(-370.51, -107.88, 38.35, 72.56),
        oilNPC = vec4(571.64, -3110.6, 5.07, 290.34),
        oilDump = vec3(-341.16, -1537.95, 26.72),
        oilCentrifuge = vec3(-345.35, -130.78, 38.01),
    }
}