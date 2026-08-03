fx_version 'cerulean'
game 'gta5'

name 'HH_koth'
description 'Hallowed Hills King of the Hill (KOTH) warpoints event'
version '1.0.0'

lua54 'yes'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/config.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

client_scripts {
    'client/main.lua'
}

dependencies {
    'oxmysql',
    'ox_lib',
    'qb-core',
    'qb-target',
    'HH_gangs_cartel'
}
