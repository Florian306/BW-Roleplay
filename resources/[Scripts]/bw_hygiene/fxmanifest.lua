fx_version 'cerulean'
game 'gta5'

author 'Antigravity'
description 'bw_hygiene - Hygiene and Dental System'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    'server/main.lua'
}

dependencies {
    'qbx_core',
    'ox_inventory',
    'ox_target',
    'ox_lib'
}
