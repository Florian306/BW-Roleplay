-- ============================================================================
-- UniCore Banking - Main Configuration
-- Organized & Cleaned
-- ============================================================================

print("[Banking DEBUG] Loading config/config.lua...")

Config = {}

-- ============================================================================
-- [1] CORE SETTINGS
-- ============================================================================
Config.Locale = 'de' -- Language: 'de' or 'en'
Config.Debug = false -- Debug mode
Config.OffDutyPaycheckMultiplier = 0.5 -- Multiplier for off-duty paychecks (50%)
Config.Currency = '€' -- Currency symbol
Config.Notify = 'ox_lib' -- Notification system: 'ox_lib', 'esx', 'custom'
Config.CustomNotifyScript =
'okokNotify' -- Only used if Config.Notify = 'custom'. Name of your notification script (e.g., 'okokNotify', 'mythic_notify', 'pNotify')

-- ============================================================================
-- [2] ACCOUNT SETTINGS
-- ============================================================================
Config.Accounts = {
    -- Maximum accounts per player type
    MaxAccounts = {
        personal = 1, -- Do NOT change! synced with ESX Bank Account
        business = 3, -- Max 3 business accounts
        savings = 2   -- Max 2 savings accounts
    },

    -- Maximum balance per account type (0 = no limit)
    MaxBalance = {
        personal = 0,        -- No cap (synced with ESX)
        business = 50000000, -- 50 Mio. cap on business accounts
        savings  = 10000000  -- 10 Mio. cap on savings accounts
    },

    -- Account Creation Fees
    CreationFees = {
        personal = 0,     -- Free
        business = 10000, -- 10k to create business account
        savings = 1000    -- 1k to create savings account
    },

    -- Minimum initial deposit required
    MinimumDeposit = {
        personal = 0,
        business = 5000, -- Need 5k to start business account
        savings = 1000   -- Need 1k to start savings account
    },

    -- Transaction Limits & Fees
    TransferFee = 0,      -- 0 = no fee, 0.01 = 1% fee
    MinTransfer = 1,      -- Minimum transfer amount
    MaxTransfer = 1000000 -- Maximum transfer amount
}

-- ============================================================================
-- [3] SAVINGS & INTEREST (Festgeld)
-- ============================================================================
Config.Savings = {
    Enabled = true,

    -- Passive Interest (Giro/Savings)
    InterestRate = 0.001,    -- 0.1% per interval
    InterestInterval = 3600, -- Every 1 hour (in seconds)
    MinDeposit = 1000,       -- Minimum balance to earn interest

    -- Fixed Deposit System (Festgeld)
    FixedDeposit = {
        enabled = true,
        terms = {
            { days = 7,  rate = 0.05 }, -- 5% for 7 days (Safe option)
            { days = 14, rate = 0.12 }, -- 12% for 14 days (Good yield)
            { days = 30, rate = 0.25 }  -- 25% for 30 days (High yield)
        }
    }
}

-- ============================================================================
-- [4] BUSINESS ACCOUNTS & SOCIETY (Fraktionskonten)
-- ============================================================================
Config.Business = {
    Enabled = true,
    UseAddonAccount = true, -- Nutze das ESX addon_account System (society_*)

    -- Legt fest, welcher ESX Rang-Name (grade_name) als Master/Boss gilt und Rechte vergeben darf
    BossGradeFormat = 'boss',

    -- ========================================================================
    -- [Legacy] Benutzerdefinierte Firmenkonten (ohne ESX Job)
    -- ========================================================================
    EnableCustomBusiness = false, -- Auf false gesetzt, da wir AddonAccounts nutzen
    CreationFee = 10000
}

-- ============================================================================
-- [5] CARD SYSTEM
-- ============================================================================
Config.Cards = {
    -- Card Tiers
    Types = {
        standard = {
            label = 'Standard Card',
            dailyLimit = 5000,
            withdrawLimit = 1000,
            fee = 0,
            color = '#1F2937',
            ConstructionTime = 2 -- Minutes
        },
        gold = {
            label = 'Gold Card',
            dailyLimit = 25000,
            withdrawLimit = 5000,
            fee = 500,
            color = '#F59E0B',
            ConstructionTime = 5 -- Minutes
        },
        platinum = {
            label = 'Platinum Card',
            dailyLimit = 100000,
            withdrawLimit = 25000,
            fee = 2500,
            color = '#8B5CF6',
            ConstructionTime = 10 -- Minutes
        }
    },

    -- Security & Expiry
    PINLength = 4,       -- 4-digit PIN
    MaxPINAttempts = 3,  -- Attempts before block
    BlockDuration = 300, -- 5 minutes block
    ExpiryYears = 3,     -- Validity period

    -- Card Creation Animation
    ShowCreationAnimation = true, -- Show animated process/pending status when creating a card

    -- Physical Card Access (ox_inventory items)
    -- When someone has a physical card + PIN, they access the CARD OWNER's account at ATMs
    PhysicalCardAccess = {
        enabled = true,             -- Enable physical card authentication
        atmOnly = true,             -- Only works at ATMs (not at banks)
        requirePhysicalCard = true, -- Require physical card in inventory
        notifyOwnerOnUse = true,    -- Notify card owner when someone else uses their card
    },
}

-- ============================================================================
-- [6] LOAN SYSTEM & CREDIT SCORE
-- ============================================================================
Config.Loans = {
    Enabled = true,
    EmergencyLoans = true, -- Enable "Notfallkredit"
    AutoPay = true,        -- Enable automatic rate deduction

    -- STRICT Limits (Anti-Abuse)
    DailyLimit = 1,     -- Max 1 loan application per 24h
    WeeklyLimit = 2,    -- Max 2 active loans per week
    MaxActiveLoans = 3, -- Max 3 loans total

    -- Credit Score Thresholds
    MinimumScore = 450,  -- No loans below this score
    StartingScore = 400, -- New players start here (must build trust)

    -- Credit Score Calculation Rules
    ScoreWeights = {
        -- Bonuses
        completedLoanBonus = 25, -- per loan
        maxCompletedBonus = 250, -- cap
        noMissedPaymentsBonus = 50,
        longHistoryBonus = 30,   -- >5 loans

        -- Wealth Tiers (Bonuses)
        wealth1m = 200,
        wealth500k = 150,
        wealth250k = 100,
        wealth100k = 60,
        wealth50k = 35,
        wealth25k = 20,
        wealth10k = 10,

        -- Job Trust Bonuses
        jobBonuses = {
            ['police'] = 50,
            ['ambulance'] = 50,
            ['mechanic'] = 35,
            ['doj'] = 60
        },

        -- Penalties
        unemploymentPenalty = 30,
        activeLoanPenalty = 40,
        defaultPenalty = 150,
        missedPaymentPenalty = 30,
        recentApplicationPenalty = 20,
        debtOverWealthPenalty = 200,
        spamPenalty = 200,
        lowWealthPenalty = 50
    },

    -- Loan Calculations
    AmountPerScorePoint = 1250, -- (Score - 450) * 1250 = Max Loan
    MinLoanAmount = 1000,
    MaxLoanAmount = 500000,

    -- Offers (Tiers)
    OfferPercentages = {
        micro = { percent = 0.10, rateModifier = 0.05, label = 'Micro Loan' },
        personal = { percent = 0.30, rateModifier = 0.00, label = 'Personal Loan' },
        business = { percent = 0.60, rateModifier = -0.02, label = 'Business Loan' },
        enterprise = { percent = 1.00, rateModifier = -0.05, label = 'Enterprise Loan' }
    },

    -- Interest Rates (Dynamic based on Score)
    InterestRates = {
        maxRate = 0.15, -- Worst rate (15%)
        minRate = 0.04, -- Best rate (4%)
        scoreRange = 400
    },

    -- Emergency Loan Settings
    EmergencyLoan = {
        Enabled = true,
        MinAmount = 500,
        MaxAmount = 2500,
        InterestRate = 0.25,
        Term = 7,
        CooldownDays = 7,
        MinimumScore = 400,
        CountsTowardDailyLimit = false
    },

    -- Approval Time (Minutes)
    ApprovalTime = {
        baseMinutes = 30,     -- Minimum wait time
        perThousand = 0.5,    -- +0.5 min per 1000€
        scoreFactor = true,   -- Lower score = longer wait
        scoreReference = 700, -- Score needed for standard time
        minMinutes = 5,       -- Absolute minimum
        maxMinutes = 120      -- Absolute maximum (2 hours)
    },

    -- General Settings
    Terms = { short = 7, medium = 30, long = 90 }, -- Days
    PaymentInterval = 'weekly',
    LateFee = 0.10,
    MaxMissedPayments = 3
}

-- ============================================================================
-- [7] INVESTMENT SYSTEM (Stocks & Crypto)
-- ============================================================================
Config.Investments = {
    Enabled = true,

    -- Stocks
    Stocks = {
        enabled = true,
        updateInterval = 300, -- 5 Minutes
        volatility = 0.05,    -- Stability
        buyFee = 0.01,
        sellFee = 0.01,
        minInvestment = 100,
        maxInvestment = 1000000,

        companies = {
            { symbol = 'TECH', name = 'TechCorp Industries', basePrice = 100, volatility = 0.08 },
            { symbol = 'AUTO', name = 'Auto Industries',     basePrice = 250, volatility = 0.06 },
            { symbol = 'FOOD', name = 'FoodChain Corp',      basePrice = 50,  volatility = 0.04 },
            { symbol = 'ENRG', name = 'Energy Solutions',    basePrice = 150, volatility = 0.07 },
            { symbol = 'BANK', name = 'Banking Group',       basePrice = 200, volatility = 0.03 }
        }
    },

    -- Crypto
    Crypto = {
        enabled = true,
        updateInterval = 120, -- 2 Minutes
        volatility = 0.15,    -- High Volatility
        buyFee = 0.02,
        sellFee = 0.02,
        minInvestment = 50,
        maxInvestment = 500000,

        currencies = {
            { symbol = 'BTC',  name = 'Bitcoin',  basePrice = 50000, volatility = 0.20 },
            { symbol = 'ETH',  name = 'Ethereum', basePrice = 3000,  volatility = 0.18 },
            { symbol = 'DOGE', name = 'Dogecoin', basePrice = 0.25,  volatility = 0.30 }
        }
    }
}

-- Dividends
Config.Dividends = {
    enabled = true,
    interval = 360,     -- 6 Hours
    percentage = 0.001, -- 0.1% ROI
    minShares = 10
}

-- Market News / Events
Config.MarketNews = {
    enabled = true,
    updateInterval = 10,
    newsDuration = 8,
    events = {
        { headline = "Wirtschaftsboom erwartet: Investoren optimistisch!", type = 'general', impactMin = 0.02, impactMax = 0.05 },
        { headline = "Markt-Korrektur: Analysten warnen vor Preissturz.", type = 'general', impactMin = -0.05, impactMax = -0.02 },
        { headline = "Regierung kündigt strengere Krypto-Regulierung an.", type = 'crypto', impactMin = -0.15, impactMax = -0.05 },
        { headline = "Großbank akzeptiert Bitcoin als Zahlungsmittel.", type = 'crypto', symbol = 'BTC', impactMin = 0.10, impactMax = 0.20 },
        { headline = "Meme-Coin Hype: Dogecoin geht viral auf Lifeinvader.", type = 'crypto', symbol = 'DOGE', impactMin = 0.15, impactMax = 0.30 },
        { headline = "TechCorp stellt revolutionäres KI-Produkt vor.", type = 'stock', symbol = 'TECH', impactMin = 0.05, impactMax = 0.15 },
        { headline = "🚨 GLOBALER MARKTEINBRUCH! Analysten warnen vor Rezession. 🚨", type = 'crash', symbol = nil, impactMin = -0.80, impactMax = -0.60 }
    }
}

-- ============================================================================
-- [8] SECURITY & ADMIN
-- ============================================================================
Config.Security = {
    TransactionLimits = {
        hourly = 50000,
        daily = 250000
    },

    SuspiciousActivity = {
        enabled = true,
        threshold = 100000,
        autoBlock = false
    },

    RateLimit = {
        enabled = true, maxRequests = 10, timeWindow = 60
    },

    AdminLog = {
        enabled = true, webhook = '', logTransactionsOver = 50000
    }
}

Config.Commands = {
    InitMarket = { name = 'initmarket', description = 'Initialize market data', adminOnly = true },
    ForceNews = { name = 'forcenews', description = 'Trigger market news', adminOnly = true },
    TriggerCrash = { name = 'triggercrash', description = 'Trigger market crash', adminOnly = true },
    BankServer = { name = 'bankserver', description = 'Control server status', adminOnly = true }
}

-- ============================================================================
-- [9] UI & INTERACTION
-- ============================================================================
Config.UI = {
    Theme = 'dark',
    Sounds = true,
    Animations = true,
    Colors = {
        primary = '#6C5DD3',
        secondary = '#00D9FF',
        success = '#10B981',
        danger = '#EF4444',
        warning = '#F59E0B',
        info = '#3B82F6'
    },
    MaxHistoryEntries = 50
}

Config.Interaction = {
    Distance = 2.5,
    OpenKey = 'E',
    ShowBlips = true,
    BlipSprite = 108,
    BlipColor = 2,
    BlipScale = 0.8
}

-- ============================================================================
-- [10] ATM TYCOON
-- ============================================================================
Config.ATMTycoon = {
    Enabled = true,

    -- Limits & Pricing
    MaxATMsPerPlayer = 3,       -- How many ATMs a player can own simultaneously.
    ATMPricePreplaced = 250000, -- Price to buy a pre-placed ATM (e.g., at Fleeca)
    HardwareKitPrice = 150000,  -- Price of the 'atm_hardware_kit' item (used in shops)

    -- Technical & Security
    MaxCapacityBase = 100000, -- Base cash capacity of a new ATM
    AllowedProps = {          -- Which props can be bought as "preplaced" or placed via kit
        'prop_atm_01',
        'prop_atm_02',
        'prop_atm_03',
        'prop_fleeca_atm'
    },

    -- Network Sync & Performance
    DrawDistance = 15.0 -- Distance for 3D text / UI targeting
}
