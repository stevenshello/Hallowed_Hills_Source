fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'HH_trucker_tycoon'
author 'Hallowed Hills / Ghost + ChatGPT'
description 'Hallowed Hills Trucker Tycoon - leveling, multi-stop routes, return truck to HQ, drivers, road spawns, manual waypoints'
version '1.2.0-multistop-return-hq'

shared_scripts {
    'shared/config.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    'server/main.lua'
}

dependencies {
    'qb-core',
    'qb-menu'
}
