fx_version 'cerulean'

games { 'rdr3', 'gta5' }

lua54 'yes'

data_file 'DLC_ITYP_REQUEST' 'stream/gcom_decor_pack.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/murm_decor_pack.ytyp'

server_scripts {
    'server.lua'
}

escrow_ignore {
    'server.lua'
}

dependency '/assetpacks'
dependency '/assetpacks-redm'