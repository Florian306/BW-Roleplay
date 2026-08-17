return {
    -- Harvest yields
    grapeAmount = { min = 8, max = 12 },
    grapeAmountFail = { min = 2, max = 4 }, -- yield if harvesting skillcheck fails
    
    -- Processing yields (Normal vs Perfect)
    juiceYield = {
        fail = { min = 1, max = 1 },       -- yield on skillcheck failure
        success = { min = 2, max = 3 }     -- yield on skillcheck success
    },
    
    wineYield = {
        fail = { min = 1, max = 2 },
        success = { min = 3, max = 5 }
    },

    premiumWineYield = {
        fail = { min = 1, max = 2 },
        success = { min = 3, max = 5 }
    },

    -- Cooldowns in seconds to prevent netevent spamming
    cooldowns = {
        pick = 3,
        stomp = 2,
        press = 2,
        bottle = 2
    }
}