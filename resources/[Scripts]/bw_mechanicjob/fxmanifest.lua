client_scripts { "client/test_wheel.lua" }
fx_version 'cerulean'
game 'gta5'

name 'bw_mechanicjob'
description 'BW Roleplay Mechanic Job'
repository 'https://github.com/Qbox-project/qbx_mechanicjob'
version '1.0.0'

ox_lib 'locale'

export 'tuev_bericht'

shared_scripts {
    '@ox_lib/init.lua',
    '@qbx_core/modules/lib.lua'
}

client_scripts {
    '@qbx_core/modules/playerdata.lua',
    'client/damage-effects.lua',
    'client/drivingdistance.lua',
    'client/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

files {
    'locales/*.json',
    'config/client.lua',
    'config/shared.lua',
    'web/index.html',
    'web/style.css',
    'web/script.js',
    'web/assets/*.png'
}

ui_page 'web/index.html'

provide 'qb-mechanicjob'
lua54 'yes'
use_experimental_fxv2_oal 'yes'