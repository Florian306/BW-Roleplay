fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'Antigravity'
description 'Eigenständiges Steuer- und Versicherungssystem mit NUI und NPC-Interaktion'
version '1.0.0'

ui_page 'ui/index.html'

files {
    'ui/index.html',
    'ui/style.css',
    'ui/script.js'
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_scripts {
    'client.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}
