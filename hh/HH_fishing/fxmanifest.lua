fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'HH_fishing'
author 'Hallowed Hills'
description 'Hallowed Hills fishing system with trader buy/sell menu, ox progress, and reliable server-side catch rewards'
version '1.0.1'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    'server/main.lua'
}

dependencies {
    'qb-core',
    'qb-menu',
    'qb-target',
    'ox_lib'
}
