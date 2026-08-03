fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'Hallowed Hills'
description 'HH Fuel - QBCore fuel economy with player-owned stations and tanker deliveries'
version '1.0.4'

ui_page 'html/index.html'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
    'html/images/*',
    'html/fonts/*'
}

provide 'LegacyFuel'

data_file 'DLC_ITYP_REQUEST' 'stream/prop_electric_01.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/prop_eletricpistol.ytyp'
