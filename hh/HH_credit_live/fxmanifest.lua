fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'HH Credit System'
description 'Credit cards, financing, score tracking, and repossession workflow for QBCore'
author 'Hallowed Hills'
version '1.0.0'

shared_scripts {
    'config.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

client_scripts {
    'client/main.lua'
}

dependencies {
    'qb-core',
    'qb-menu',
    'qb-input'
}
