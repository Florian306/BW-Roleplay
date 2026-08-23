fx_version 'cerulean'
game 'gta5'

author 'Antigravity'
description 'Realistic Repair Kits with max engine limits'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
}

client_scripts {
    'client.lua'
}

server_scripts {
    'server.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'html/engine.jpg',
    'html/wheel.jpg',
    'html/tire.jpg'
}
