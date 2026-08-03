fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hd_airline'
author 'https://haunteddreams.fun/hdrp/ (Dethkneel, ghost)'
description 'Airline Tycoon: Cargo & Passenger flights with Pilot XP and plane tiers'
version '1.0.1'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

dependencies {
    'qb-core'
    -- 'qb-target' (optional)
}
