fx_version 'cerulean'
game 'gta5'

name 'HH Vehicle Lightbar'
author 'Everett + HH'
description 'Lightbar Script Version 9.1 integrated into HH resource'
version '9.1.0'

files {
    'data/vehicles.meta',
    'data/carcols.meta',
    'data/carvariations.meta'
}

data_file 'VEHICLE_METADATA_FILE' 'data/vehicles.meta'
data_file 'CARCOLS_FILE' 'data/carcols.meta'
data_file 'VEHICLE_VARIATION_FILE' 'data/carvariations.meta'

client_scripts {
    'NativeUI/NativeUI.lua',
    'NativeUI/MenuPool.lua',
    'NativeUI/UIMenu.lua',
    'NativeUI/Utils.lua',
    'NativeUI/elements/*.lua',
    'NativeUI/items/*.lua',
    'NativeUI/panels/*.lua',
    'NativeUI/windows/*.lua',
    'lightbarScript/client.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'lightbarScript/server.lua'
}
