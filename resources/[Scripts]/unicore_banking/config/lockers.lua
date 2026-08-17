Config = Config or {}

Config.Lockers = {
    -- Enable or disable the entire locker system
    enabled = true,

    -- Cost to rent a locker (money removed from bank account)
    price = 5000, 
    
    -- Rent duration in days (7 days = 1 week)
    duration = 7,

    -- Maximum number of lockers a player can own (0 = unlimited)
    limit = 1,

    -- Inventory System to use
    -- 'ox' = Use ox_inventory (Stashes) - Recommended
    -- 'esx' = Use ESX default menu + JSON database storage
    inventorySystem = 'ox',

    -- Settings for ox_inventory Stashes
    oxSettings = {
        slots = 50,
        weight = 100000, -- 100kg
    },

    -- Settings for ESX JSON inventory
    esxSettings = {
        limit = 50, -- Max items allowed in list
    },

    -- Locations where player can interact with lockers
    -- 'coords': Interaction point
    -- 'radius': Interaction radius
    -- 'branch': Which set of lockers this accesses (visual mostly)
    locations = {
        {
            coords = vec3(253.30, 222.84, 106.28), -- Example: Pacific Standard Vault
            radius = 2.0,
            branch = 'Pacific Standard',
            --prop = 'v_ilev_gangsafedoor' -- Optional: prop to target if using ox_target
        },
        {
            coords = vec3(-1209.65, -335.79, 37.79), -- Example: Fleeca Bank
            radius = 1.5,
            branch = 'Fleeca Bank',
        }
    },

    -- Raiding Settings (Police/Robbery)
    raiding = {
        enabled = true,
        
        -- Police Job (for alerts)
        policeJob = 'police',
        
        -- Notify owner when their locker is raided
        notifyOwner = true,
        
        -- Jobs that can raid lockers natively (Police)
        jobs = {
            ['police'] = 0, -- Job name = min grade
            ['sheriff'] = 0,
        },

        -- Items that allow raiding (Drill etc.)
        items = {
            'thermal_drill',
            'lockpick'
        },

        -- Time it takes to raid in seconds
        duration = 30
    }
}
