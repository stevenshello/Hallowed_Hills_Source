fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'HH_carboosting'
description 'Hallowed Hills car boosting contracts'
version '1.0.0'

shared_scripts {
    'shared/config.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

client_scripts {
    'client/main.lua',
    'client/racing.lua'
}

dependencies {
    'qb-core',
    'qb-menu',
    'oxmysql'
}
