---@type WeedSharedConfig
return {
    plantsSpawnType = 'both', -- Determine where plants are allowed to spawn
    botanistLocation = vec4(1185.0, 3110.0, 39.5, 90.0), -- Location of the Botanist NPC (Züchter)
    plants = {
        og_kush = {
            label = 'OGKush',
            item = 'weed_ogkush',
            stages = {
                'bkr_prop_weed_01_small_01c',
                'bkr_prop_weed_01_small_01b',
                'bkr_prop_weed_01_small_01a',
                'bkr_prop_weed_med_01b',
                'bkr_prop_weed_lrg_01a',
                'bkr_prop_weed_lrg_01b',
                'bkr_prop_weed_lrg_01b'
            }
        },
        amnesia = {
            label = 'Amnesia',
            item = 'weed_amnesia',
            stages = {
                'bkr_prop_weed_01_small_01c',
                'bkr_prop_weed_01_small_01b',
                'bkr_prop_weed_01_small_01a',
                'bkr_prop_weed_med_01b',
                'bkr_prop_weed_lrg_01a',
                'bkr_prop_weed_lrg_01b',
                'bkr_prop_weed_lrg_01b'
            }
        },
        skunk = {
            label = 'Skunk',
            item = 'weed_skunk',
            stages = {
                'bkr_prop_weed_01_small_01c',
                'bkr_prop_weed_01_small_01b',
                'bkr_prop_weed_01_small_01a',
                'bkr_prop_weed_med_01b',
                'bkr_prop_weed_lrg_01a',
                'bkr_prop_weed_lrg_01b',
                'bkr_prop_weed_lrg_01b'
            }
        },
        ak47 = {
            label = 'AK47',
            item = 'weed_ak47',
            stages = {
                'bkr_prop_weed_01_small_01c',
                'bkr_prop_weed_01_small_01b',
                'bkr_prop_weed_01_small_01a',
                'bkr_prop_weed_med_01b',
                'bkr_prop_weed_lrg_01a',
                'bkr_prop_weed_lrg_01b',
                'bkr_prop_weed_lrg_01b'
            }
        },
        purple_haze = {
            label = 'Purple Haze',
            item = 'weed_purplehaze',
            stages = {
                'bkr_prop_weed_01_small_01c',
                'bkr_prop_weed_01_small_01b',
                'bkr_prop_weed_01_small_01a',
                'bkr_prop_weed_med_01b',
                'bkr_prop_weed_lrg_01a',
                'bkr_prop_weed_lrg_01b',
                'bkr_prop_weed_lrg_01b'
            }
        },
        white_widow = {
            label = 'White Widow',
            item = 'weed_whitewidow',
            stages = {
                'bkr_prop_weed_01_small_01c',
                'bkr_prop_weed_01_small_01b',
                'bkr_prop_weed_01_small_01a',
                'bkr_prop_weed_med_01b',
                'bkr_prop_weed_lrg_01a',
                'bkr_prop_weed_lrg_01b',
                'bkr_prop_weed_lrg_01b'
            }
        }
    },
    stageProps = {
        'bkr_prop_weed_01_small_01c',
        'bkr_prop_weed_01_small_01b',
        'bkr_prop_weed_01_small_01a',
        'bkr_prop_weed_med_01b',
        'bkr_prop_weed_lrg_01a',
        'bkr_prop_weed_lrg_01b',
        'bkr_prop_weed_lrg_01b'
    },
    useCustomNui = true, -- Set to true to use the custom NUI plant inspection menu, or false to use fallback ox_lib menu
    items = {
        nutrition = 'weed_nutrition',
        emptyBag = 'empty_weed_bag'
    }
}
