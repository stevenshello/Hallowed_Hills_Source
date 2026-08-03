fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'HH_hunting'
author 'Hallowed Hills / GHOST'
description 'Hallowed Hills hunting system - QBCore, qb-target fallback, ox_inventory compatible, server-side payouts'
version '1.0.0'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client/main.lua',
    'client/menus.lua',
    'client/campfire.lua'
}

server_scripts {
    'server/main.lua'
}

files {
    '_icons/*.png'
}

dependency 'qb-core'
