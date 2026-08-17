fx_version 'cerulean'
game 'gta5'

author 'Antigravity'
description 'BW Roleplay - Advanced Wall Spray & Image System with Auto Decay'
version '1.0.0'

ui_page 'html/ui.html'

files {
    'html/ui.html',
    'html/ui.css',
    'html/ui.js'
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

dependencies {
    'ox_lib',
    'oxmysql'
}

client_exports {
    'useSprayCan',
    'usePoster',
    'useRemover'
}
