fx_version 'cerulean'
game 'gta5'
author 'https://haunteddreams.fun/hdrp/ (Dethkneel, ghost)'

description 'QB Rotating Salvage Yacht System'
version '1.0.0'

client_scripts {
    'client.lua'
}

server_scripts {
    'server.lua'
}

shared_scripts {
    'config.lua'
}

dependencies {
    'qb-core',
    'qb-inventory',
    'qb-target',
    'qb-menu'
}

lua54 'yes'
