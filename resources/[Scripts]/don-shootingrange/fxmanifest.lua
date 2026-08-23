fx_version 'cerulean'
game 'gta5'

author 'DonHulieo'
description 'Don\'s Shooting Range with Weapons Training and High Scores for FiveM'
version '1.2.5'
url 'https://dons-developments.tebex.io/'

shared_script '@duff/shared/import.lua'

server_scripts {'@oxmysql/lib/MySQL.lua', 'server/main.lua'}

client_script 'client/main.lua'

files {'locales/*.lua', 'shared/*.lua', 'images/*.png', 'client/menus.lua'}

escrow_ignore '**.lua'

dependencies {'/onesync', 'oxmysql', 'duff', 'iblips'}

lua54 'yes'

dependency '/assetpacks'