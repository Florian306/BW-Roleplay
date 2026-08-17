fx_version 'cerulean'
game 'gta5'

name 'server_dashboard'
description 'Web Dashboard for Server Stats, Market Prices, Character Infos & Vehicles'
author 'Antigravity'
version '1.0.0'

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

files {
    'html/index.html',
    'html/style.css',
    'html/script.js'
}

-- FiveM Built-in HTTP Web Server Handler
http_files {
    'html/index.html',
    'html/style.css',
    'html/script.js'
}
