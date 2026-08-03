fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'HH_pawnrobbery'
author 'Ghost + GPT'
description 'Gang-owned pawn shop + house robbery loop with premium selling and society funds integration.'
version '1.0.0'

shared_scripts {
    'config.lua',
    'locales/en.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

dependencies {
    'qb-core',
    'qb-menu',
    'qb-target',
    'progressbar'
}
