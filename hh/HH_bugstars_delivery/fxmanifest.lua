fx_version 'cerulean'
game 'gta5'

name 'HH Bugstars Warehouse Delivery'
author 'Hallowed Hills / Ghost'
description 'Standalone Bugstars warehouse delivery job with levels, payouts, and hireable drivers.'
version '1.0.0'

lua54 'yes'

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

dependencies {
    'qb-core'
}

optional_dependencies {
    'qb-target',
    'qb-menu',
    'oxmysql'
}
