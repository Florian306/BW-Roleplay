return {
    -- Requirements for manufacturing
    grapesNeededForMash = 10,       -- Amount of grapes needed to start stomping
    mashNeededForJuice = 1,         -- Amount of grape mash needed for pressing
    bottlesNeededForJuice = 1,      -- Amount of empty bottles needed for pressing

    juiceNeededForWine = 2,         -- Amount of grape juice needed to brew wine
    bottlesNeededForWine = 2,       -- Amount of empty bottles needed to brew wine

    juiceNeededForPremiumWine = 2,  -- Grape juice needed for premium wine
    goldGrapesNeeded = 1,           -- Golden grape needed for premium wine
    bottlesNeededForPremiumWine = 2,-- Empty bottles needed for premium wine

    -- Chances
    goldGrapeChance = 25,           -- % chance of getting a golden grape on successful harvest skillcheck

    -- Interactive stomp settings
    stompCountRequired = 12,        -- Number of spacebar presses required to stomp grapes
}