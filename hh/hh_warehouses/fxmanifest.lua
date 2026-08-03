fx_version 'cerulean'
lua54 'yes'
game 'gta5'

name 'hh_warehouses'
description 'Hallowed Hills player-owned warehouse storage system'
author 'Hallowed Hills / rebuilt from am-advancedStorages GPL-3.0'
version '2.0.0-hh'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/config.lua',
    'shared/locales.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

dependencies {
    'qb-core',
    'qb-inventory',
    'ox_lib',
    'ox_target',
    'oxmysql'
}

exports {
    'IsPlayerInside',
    'isPlayerInside',
    'OpenWarehouseMenu'
}
