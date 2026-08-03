fx_version 'cerulean'
game 'gta5'

author 'QB-Core Community'
description 'Multiplayer Builder Job for QB-Core'
version '1.0.0'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client/main.lua',
    'client/tasks.lua'
}

server_scripts {
    'server/main.lua'
}

dependencies {
    'qb-core',
    'qb-target',
    'qb-inventory'
}

lua54 'yes'
