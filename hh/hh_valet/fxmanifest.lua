fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'Hallowed Hills'
description 'Request owned vehicles by valet to nearest street'
version '1.0.0'

dependencies {
    'qb-core',
    'qb-garages',
    'qb-menu',
    'oxmysql'
}

shared_script 'config.lua'

client_scripts {
    'client/main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}
