fx_version 'bodacious'

games { 'rdr3', 'gta5' }

lua54 'yes'

data_file 'DLC_ITYP_REQUEST' 'stream/kawaiispace_gaming.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/kawaiispace_stations.ytyp'

server_scripts {
    'server.lua'
}

escrow_ignore {
    'server.lua'
}

dependency '/assetpacks'
dependency '/assetpacks-redm'