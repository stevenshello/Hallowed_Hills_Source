fx_version 'cerulean'
game 'gta5'

name 'HH Harness'
description 'Hallowed Hills persistent vehicle harness system for QBCore with qb-inventory or ox_inventory support.'
author 'Hallowed Hills'
version '2.0.0'

lua54 'yes'

shared_scripts {
    '@qb-core/shared/locale.lua',
    'locales/*.lua',
    'shared/*.lua'
}

client_scripts {
    'client/*.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/*.lua'
}

dependency 'qb-core'
dependency 'oxmysql'
