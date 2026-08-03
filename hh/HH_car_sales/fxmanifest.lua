fx_version 'cerulean'
game 'gta5'

name 'HH Car Sales'
author 'Hallowed Hills / Ghost + ChatGPT'
description 'Vanilla FiveM/QBCore dealership NPC with HH economy-balanced pricing, owned vehicle spawning, and server-side custom vehicle blocking.'
version '1.0.3'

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
