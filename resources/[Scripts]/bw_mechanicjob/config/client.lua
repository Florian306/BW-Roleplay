return {
    useTarget = false,
    debugPoly = false,
    targets = {},
    partLabels = {
        engine = locale('labels.engine'),
        body = locale('labels.body'),
        radiator = locale('labels.radiator'),
        axle = locale('labels.axle'),
        brakes = locale('labels.brakes'),
        clutch = locale('labels.clutch'),
        fuel = locale('labels.fuel'),
        oil = 'Motoröl',
        -- New parts
        transmission = 'Getriebe',
        suspension = 'Federung',
        battery = 'Batterie',
        alternator = 'Lichtmaschine',
        sparkplugs = 'Zündkerzen',
        exhaust = 'Auspuff',
        steering = 'Lenkung',
        electronics = 'Elektronik',
        fuelpump = 'Kraftstoffpumpe',
        turbo = 'Turbolader',
        drivebelt = 'Keilriemen',
        airfilter = 'Luftfilter',
        oilfilter = 'Ölfilter',
        waterpump = 'Wasserpumpe',
    },
    vehicles = {
        flatbed = 'Flatbed',
        towtruck = 'Towtruck',
        minivan = 'Minivan (Rental Car)',
        blista = 'Blista',
    },
    minimalMetersForDamage = {
        {
            min = 2000,
            max = 5000,
            multiplier = {
                min = 1,
                max = 8,
            }
        },
        {
            min = 5000,
            max = 10000,
            multiplier = {
                min = 8,
                max = 16,
            }
        },
        {
            min = 10000,
            max = 15000,
            multiplier = {
                min = 16,
                max = 24,
            }
        },
    },
    damageableParts = {
        'radiator',
        'axle',
        'brakes',
        'clutch',
        'fuel',
        'oil',
        -- New parts
        'transmission',
        'suspension',
        'battery',
        'alternator',
        'sparkplugs',
        'exhaust',
        'steering',
        'electronics',
        'fuelpump',
        'turbo',
        'drivebelt',
        'airfilter',
        'waterpump',
    }
}