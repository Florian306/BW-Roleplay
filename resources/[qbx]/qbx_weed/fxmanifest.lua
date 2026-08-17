fx_version 'cerulean'
game 'gta5'

description 'qbx_weed'
repository 'https://github.com/Qbox-project/qbx_weed'
version '1.0.0'

ox_lib 'locale'

shared_scripts {
    '@ox_lib/init.lua',
    '@qbx_core/modules/lib.lua',
}

client_script 'client/main.lua'

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

ui_page 'nui/index_v5.html'

files {
    'config/client.lua',
    'config/shared.lua',
    'locales/*.json',
    'nui/index_v5.html',
    'nui/style.css',
    'nui/script.js',
    'nui/plant.png',
    'nui/leaf.png'
}

lua54 'yes'
use_experimental_fxv2_oal 'yes'
