fx_version 'cerulean'
game 'gta5'

name 'hh_smoke_expansion'
description 'Smoking expansion: brick-to-wax, bong, dab rig, pipe, THC tiers'
version '1.0.0'

lua54 'yes'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

server_scripts {
    'server/main.lua'
}

client_scripts {
    'client/main.lua'
}

dependencies {
    'qb-core'
}
