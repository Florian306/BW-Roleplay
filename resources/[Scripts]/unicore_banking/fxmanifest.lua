-- ============================================================================
-- UniCore Banking System
-- ============================================================================

fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'UniCore Development'
description 'Banking System with Advanced Features'
version '1.1.1'

-- ============================================================================
-- ESCROW SETTINGS
-- ============================================================================
escrow_ignore {
    'config/*.lua',
    'locales/*.lua',
    'shared/init.lua',
    'nui/locales/*.json'
}

-- ============================================================================
-- DEPENDENCIES
-- ============================================================================
dependencies {
    'oxmysql',
    'oxmysql',
    'ox_lib',
    'ox_target',
}

-- ============================================================================
-- SHARED
-- ============================================================================
shared_scripts {
    '@ox_lib/init.lua',
    'shared/bridge.lua',
    'shared/init.lua',
    'locales/*.lua',
    'config/config.lua',
    'config/bank_server.lua',
    'config/locations.lua',
    'config/lockers.lua',
    'config/atm_tycoon.lua'
}

-- ============================================================================
-- SERVER
-- ============================================================================
server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/accounts.lua',
    'server/transactions.lua',
    'server/cards.lua',
    'server/card_physical.lua',
    'server/card_account_access.lua',
    'server/loans.lua',
    'server/business.lua',
    'server/investments.lua',
    'server/security.lua',
    'server/bank_server.lua',
    'server/callbacks.lua',
    'server/hooks.lua',
    'server/main.lua',
    'server/lockers.lua',
    'server/salary_detection.lua', -- Salary detection without core modifications
    'server/atm_manager.lua',
    'server/atm_events.lua'
}

-- ============================================================================
-- CLIENT
-- ============================================================================
client_scripts {
    'client/main.lua',
    'client/interactions.lua',
    'client/prop_emotes.lua',
    'client/lockers.lua',
    'client/bank_server.lua',
    'client/card_callbacks.lua',
    'client/card_physical.lua',
    'client/atms.lua',
    'client/nui.lua'
}

-- ============================================================================
-- UI (NUI)
-- ============================================================================
ui_page 'nui/index.html'

files {
    'nui/index.html',
    'nui/css/*.css',
    'nui/js/*.js',
    'nui/assets/**/*',
    'nui/locales/*.json'
}
