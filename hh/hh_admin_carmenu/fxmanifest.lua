fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hh_admin_carmenu'
author 'Hallowed Hills'
description 'Admin-only custom vehicle purchase menu'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_scripts {
    'client.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}

dependencies {
    'qb-core',
    'ox_lib',
    'qb-vehiclekeys'
}
