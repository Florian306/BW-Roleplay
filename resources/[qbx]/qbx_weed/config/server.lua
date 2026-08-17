---@type WeedServerConfig
return {
    randomGrowAmount = { -- Random amount of progress to give on interval when growing a plant with its health above 50
        min = 10,
        max = 20
    },
    randomHarvestAmount = { -- The random amount of weed to give for a harvest
        min = 12,
        max = 16
    },
    plantFoodCheckInterval = 45, -- How much seconds it takes for the plant food to be checked.
    plantGrowInterval = 30, -- How much seconds it takes for the plant to grow.
    outsidePlantsRefreshInterval = 25, -- The amount of seconds it takes to refresh outside plants. Default 25 seconds
}
