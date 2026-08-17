-- ============================================================================
-- UniCore Banking - Bank Server Configuration
-- ============================================================================

Config.BankServer = {
    -- ========================================================================
    -- [1] SYSTEM SETTINGS
    -- ========================================================================
    Enabled      = true,
    Debug        = false, -- Enable for testing (prints debug info to console)

    -- ========================================================================
    -- [2] RANDOM EVENTS (Automatic Downtimes)
    -- ========================================================================
    RandomEvents = {
        Enabled = true,

        Maintenance = {
            enabled     = true,
            probability = 0.3, -- 30% chance when interval reached

            -- Timing
            minInterval = 120, -- Min. 2 hours between events (minutes)
            maxInterval = 360, -- Max. 6 hours
            minDuration = 5,   -- Min. 5 minutes downtime
            maxDuration = 20   -- Max. 20 minutes
        },

        PowerOutage = {
            enabled     = true,
            probability = 0.2, -- 20% chance

            -- Timing
            minInterval = 180, -- Min. 3 hours
            maxInterval = 480, -- Max. 8 hours
            minDuration = 3,   -- Min. 3 minutes
            maxDuration = 15   -- Max. 15 minutes
        },

        Ddos = {
            enabled     = true,
            probability = 0.15, -- 15% chance

            -- Timing
            minInterval = 240, -- Min. 4 hours
            maxInterval = 600, -- Max. 10 hours
            minDuration = 2,   -- Min. 2 minutes
            maxDuration = 10   -- Max. 10 minutes
        }
    },

    -- ========================================================================
    -- [3] HACKING SYSTEM (Pacific Standard Bank)
    -- ========================================================================
    Hacking      = {
        enabled               = true,

        -- Location & Prerequisites
        -- --------------------------------------------------------------------
        requiredLocation      = vector3(264.8198, 219.8464, 101.6833), -- Server Room
        locationRadius        = 10.0,
        requiredItem          = false,                            -- 'laptop_hacker' (ox_inventory item)
        consumeItem           = false,                            -- Lose item on use?

        -- Hacking Stages (Mini-Games)
        -- --------------------------------------------------------------------
        -- Supported Minigame Providers:
        --
        -- 1. MGC (Minigames Collection)
        --    Repo: https://github.com/playingintraffic/mgc
        --    Games: anagram, bit_flip, button_mash, chip_hack, circuit_trace,
        --           code_drop, frequency_jam, hangman, key_drop, packet_snatch,
        --           pattern_lock, pincode, pulse_sync, safe_crack, signal_wave,
        --           skill_bar, skill_circle, tile_shift, whack_flash, wire_cut
        --
        -- 2. PS-UI (Project Sloth)
        --    Repo: https://github.com/Project-Sloth/ps-ui
        --    Games: circle, maze, varhack, thermite, scrambler, numeric, wordviz
        --
        -- 3. OX_LIB
        --    Repo: https://github.com/overextended/ox_lib
        --    Games: skillCheck (easy, medium, hard)
        -- --------------------------------------------------------------------
        Stages                = {
            [1] = {
                label    = 'accessing_network',
                enabled  = true,
                provider = 'mgc',
                game     = 'chip_hack',
                settings = {
                    chips        = 7,     -- Number of chips to find
                    timer        = 60000, -- 60 seconds
                    loading_time = 5000
                }
            },

            -- [DISABLED] Stage 2: Firewall Breach
            [2] = {
                label    = 'firewall_breach',
                enabled  = false,
                provider = 'mgc',
                game     = 'anagram',
                settings = {
                    difficulty   = 3,
                    timer        = 30000,
                    loading_time = 3000
                }
            },

            -- [DISABLED] Stage 3: Mainframe Access
            [3] = {
                label    = 'accessing_kernel',
                enabled  = false,
                provider = 'mgc',
                game     = 'circuit_trace',
                settings = {
                    difficulty = 1,
                    timer      = 20000
                }
            },

            -- [OPTIONAL] Stage 4: PS-UI Example (Circle)
            [4] = {
                label    = 'bypass_security',
                enabled  = false, -- Set to true to enable
                provider = 'ps-ui',
                game     = 'circle',
                settings = {
                    numberOfCircles = 3,
                    ms = 15
                }
            },

            -- [OPTIONAL] Stage 5: OX_LIB Example (SkillCheck)
            [5] = {
                label    = 'final_override',
                enabled  = false, -- Set to true to enable
                provider = 'ox_lib',
                game     = 'skillCheck',
                settings = {
                    difficulty = 'medium', -- easy, medium, hard
                    inputs = { 'w', 'a', 's', 'd' }
                }
            }
        },

        -- Cooldowns & Downtime
        -- --------------------------------------------------------------------
        cooldownMinutes       = 120,   -- Cooldown after successful hack (2h)
        transferDuration      = 60000, -- Data transfer progress bar (1 min)

        minDowntime           = 30,    -- Post-hack downtime (min minutes)
        maxDowntime           = 120,   -- Post-hack downtime (max minutes)
        requiresManualRestore = true,  -- Police must repair actively?

        -- Rewards
        -- --------------------------------------------------------------------
        reward                = {
            enabled = true,
            type    = 'black_money', -- or 'money'
            min     = 50000,
            max     = 150000
        },

        -- Police Interaction
        -- --------------------------------------------------------------------
        policeAlert           = true,
        policeAlertDelay      = 0,   -- Seconds before alert triggers
        minPoliceOnline       = 0,   -- Required cops online
        policeJob             = 'police', -- Job required to fix/receive alerts

        -- Dispatch Blip ("10-90")
        policeBlip            = {
            sprite = 161, -- Circuit/Money icon
            color  = 1,   -- Red
            scale  = 2.0,
            alpha  = 250,
            time   = 60, -- Duration (sec)
            flash  = true
        },

        -- Job Restrictions
        blacklistedJobs       = {
            ['police']     = true, -- Can police hack?
            ['ambulance']  = true,
            ['government'] = true
        }
    },

    -- ========================================================================
    -- [4] SYSTEM RESTORE (Police Interaction)
    -- ========================================================================
    Restore      = {
        minigameGame = 'circuit_trace', -- Options: 'circuit_trace', 'skill_bar', 'pathfind'
        minigameData = {
            timer = 20000               -- Time to solve puzzle
        },
        duration = 5000                 -- Restoration progress bar
    },

    -- ========================================================================
    -- [5] STATUS CONFIGURATIONS (UI & Tickers)
    -- ========================================================================
    Reasons      = {
        hack = {
            label       = 'Security Incident',
            icon        = '🚨',
            color       = '#EF4444',
            ticker      = '🚨 SECURITY INCIDENT - Bank servers compromised',
            autoRestore = false
        },
        maintenance = {
            label       = 'Maintenance',
            icon        = '⚙️',
            color       = '#F59E0B',
            ticker      = '⚙️ MAINTENANCE - Power duration: {duration} min.',
            autoRestore = true
        },
        power_outage = {
            label       = 'Power Outage',
            icon        = '⚡',
            color       = '#EF4444',
            ticker      = '⚡ POWER OUTAGE - Emergency generators activating',
            autoRestore = true
        },
        ddos = {
            label       = 'DDoS Attack',
            icon        = '💥',
            color       = '#DC2626',
            ticker      = '💥 DDOS ATTACK - Firewall mitigating threats',
            autoRestore = true
        },
        seized = {
            label       = 'Government Seizure',
            icon        = '🚔',
            color       = '#DC2626',
            ticker      = '🚔 GOVERNMENT SEIZURE - Servers confiscated by authorities',
            autoRestore = false
        }
    }
}
