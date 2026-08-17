fx_version 'cerulean'
game 'gta5'

description 'BW Roleplay - Autoverleih'
version '1.0.0'

shared_script '@ox_lib/init.lua'
shared_script '@qbx_core/modules/lib.lua'
shared_script 'config.lua'

client_scripts {
    'client/main.lua'
}

server_scripts {
    'server/main.lua'
}

ui_page 'ui/index.html'

files {
    'ui/index.html',
    'ui/style.css',
    'ui/script.js'
}

lua54 'yes'
