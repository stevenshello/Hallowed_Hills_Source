fx_version 'cerulean'
game 'gta5'

name 'HH_auto_parts_delivery'
author 'Hallowed Hills / Ghost'
description 'HH Auto Parts Delivery Job - multi-depot QBCore delivery job with leveling, balanced pay, vehicle selector, and hireable drivers'
version '1.2.1'

lua54 'yes'

shared_scripts {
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
    'qb-menu',
    'oxmysql'
}
