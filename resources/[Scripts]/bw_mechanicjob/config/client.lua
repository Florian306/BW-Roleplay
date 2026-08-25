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
            min = 8000,
            max = 12000,
            multiplier = {
                min = 1,
                max = 8,
            }
        },
        {
            min = 12000,
            max = 16000,
            multiplier = {
                min = 8,
                max = 16,
            }
        },
        {
            min = 12000,
            max = 16000,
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